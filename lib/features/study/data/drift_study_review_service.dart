import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../cards/data/card_mapper.dart';
import '../../cards/domain/card_repository.dart';
import '../../reviews/domain/review_log.dart';
import '../../reviews/domain/review_repository.dart';
import '../domain/fsrs_engine.dart';
import '../domain/fsrs_exception.dart';
import '../domain/review_rating.dart';
import '../domain/scheduling_result.dart';
import '../domain/study_review_service.dart';

/// Transactional Drift implementation of [StudyReviewService].
///
/// Guarantees that updating a card's scheduling state and appending its
/// [ReviewLog] succeed or roll back together in a single SQLite transaction.
class DriftStudyReviewService implements StudyReviewService {
  DriftStudyReviewService({
    required AppDatabase database,
    required this._cardRepository,
    required this._reviewRepository,
    required this._engine,
  }) : _db = database;

  final AppDatabase _db;
  final CardRepository _cardRepository;
  final ReviewRepository _reviewRepository;
  final FsrsEngine _engine;

  @override
  Future<ReviewSubmissionResult> submitReview({
    required int cardId,
    required ReviewRating rating,
    DateTime? reviewedAt,
    int? reviewDurationMs,
    int? currentStep,
  }) async {
    try {
      return await _db.transaction(() async {
        // 1. Load current card scheduling state inside the transaction.
        final cardRow = await _db.cardsDao.getCardById(cardId);
        if (cardRow == null) {
          throw FsrsSchedulingException(
            'Cannot submit review: card #$cardId was not found.',
            code: FsrsErrorCode.cardNotFound,
          );
        }
        final currentCard = cardRow.toDomain();

        // 2. Load most recent review timestamp so FSRS calculates real
        // elapsed days and retrievability.
        final history = await _db.reviewLogsDao.getReviewHistoryByCard(cardId);
        final lastReviewAt = history.isNotEmpty
            ? history.first.reviewedAt
            : null;

        // 3. Compute the new FSRS scheduling outcome.
        final scheduleResult = _engine.reviewCard(
          currentCard,
          rating,
          reviewDateTime: reviewedAt,
          lastReview: lastReviewAt,
          currentStep: currentStep,
          reviewDurationMs: reviewDurationMs,
        );

        final updated = scheduleResult.updatedCard;

        // 4. Persist updated card scheduling metadata.
        final updatedRows = await _db.cardsDao.updateCardRow(
          cardId,
          CardsCompanion(
            deckId: Value(updated.deckId),
            question: Value(updated.question),
            answer: Value(updated.answer),
            updatedAt: Value(updated.updatedAt),
            dueDate: Value(updated.dueDate),
            stability: Value(updated.stability),
            difficulty: Value(updated.difficulty),
            reps: Value(updated.reps),
            lapses: Value(updated.lapses),
            state: Value(updated.state.value),
          ),
        );
        if (updatedRows == 0) {
          throw FsrsSchedulingException(
            'Failed to update card #$cardId during review transaction.',
            code: FsrsErrorCode.persistenceFailure,
          );
        }

        // 5. Append review history entry in the same transaction.
        final logId = await _db.reviewLogsDao.insertReviewLog(
          ReviewLogsCompanion.insert(
            cardId: cardId,
            rating: rating.value,
            reviewedAt: Value(scheduleResult.reviewedAt),
            elapsedDays: Value(scheduleResult.elapsedDays),
            scheduledDays: Value(scheduleResult.scheduledDays),
          ),
        );

        // Reload the card so callers receive exact SQLite-persisted values.
        final persistedCardRow = await _db.cardsDao.getCardById(cardId);
        if (persistedCardRow == null) {
          throw FsrsSchedulingException(
            'Updated card #$cardId could not be reloaded.',
            code: FsrsErrorCode.persistenceFailure,
          );
        }

        final persistedCard = persistedCardRow.toDomain();
        final persistedLog = ReviewLog(
          id: logId,
          cardId: cardId,
          rating: rating.value,
          reviewedAt: persistedCard.updatedAt,
          elapsedDays: scheduleResult.elapsedDays,
          scheduledDays: scheduleResult.scheduledDays,
        );

        final finalScheduleResult = FsrsScheduleResult(
          updatedCard: persistedCard,
          rating: scheduleResult.rating,
          reviewedAt: persistedCard.updatedAt,
          elapsedDays: scheduleResult.elapsedDays,
          scheduledDays: scheduleResult.scheduledDays,
          scheduledInterval: scheduleResult.scheduledInterval,
          retrievabilityBefore: scheduleResult.retrievabilityBefore,
          retrievabilityAfter: scheduleResult.retrievabilityAfter,
          nextStep: scheduleResult.nextStep,
        );

        return ReviewSubmissionResult(
          scheduleResult: finalScheduleResult,
          reviewLog: persistedLog,
        );
      });
    } on FsrsSchedulingException {
      rethrow;
    } catch (error, stackTrace) {
      throw FsrsSchedulingException(
        'Failed to persist review for card #$cardId.',
        code: FsrsErrorCode.persistenceFailure,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<Map<ReviewRating, FsrsScheduleResult>> previewRatings({
    required int cardId,
    DateTime? reviewedAt,
    int? currentStep,
  }) async {
    final card = await _cardRepository.getCardById(cardId);
    if (card == null) {
      throw FsrsSchedulingException(
        'Cannot preview ratings: card #$cardId was not found.',
        code: FsrsErrorCode.cardNotFound,
      );
    }

    final history = await _reviewRepository.getReviewHistoryByCard(cardId);
    final lastReviewAt = history.isNotEmpty ? history.first.reviewedAt : null;

    return _engine.previewAllRatings(
      card,
      reviewDateTime: reviewedAt,
      lastReview: lastReviewAt,
      currentStep: currentStep,
    );
  }
}
