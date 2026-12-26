import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/review_logs_dao.dart';
import '../../../core/database/database_exception.dart';
import '../domain/review_log.dart';
import '../domain/review_repository.dart';
import 'review_mapper.dart';

/// Drift SQLite implementation of [ReviewRepository].
class DriftReviewRepository implements ReviewRepository {
  DriftReviewRepository(this._dao);

  final ReviewLogsDao _dao;

  @override
  Future<ReviewLog> saveReviewLog({
    required int cardId,
    required int rating,
    DateTime? reviewedAt,
    int elapsedDays = 0,
    int scheduledDays = 0,
  }) {
    if (rating < 1 || rating > 4) {
      throw DatabaseOperationException(
        'Review rating must be between 1 and 4 (got $rating).',
      );
    }
    if (elapsedDays < 0 || scheduledDays < 0) {
      throw const DatabaseOperationException(
        'Elapsed and scheduled days must be non-negative.',
      );
    }

    return runDatabaseOperation('Failed to save review log.', () async {
      final timestamp = reviewedAt ?? DateTime.now();
      final id = await _dao.insertReviewLog(
        ReviewLogsCompanion.insert(
          cardId: cardId,
          rating: rating,
          reviewedAt: Value(timestamp),
          elapsedDays: Value(elapsedDays),
          scheduledDays: Value(scheduledDays),
        ),
      );
      return ReviewLog(
        id: id,
        cardId: cardId,
        rating: rating,
        reviewedAt: timestamp,
        elapsedDays: elapsedDays,
        scheduledDays: scheduledDays,
      );
    });
  }

  @override
  Future<List<ReviewLog>> getReviewHistoryByCard(int cardId) {
    return runDatabaseOperation(
      'Failed to load review history for card #$cardId.',
      () async {
        final rows = await _dao.getReviewHistoryByCard(cardId);
        return rows.map((row) => row.toDomain()).toList(growable: false);
      },
    );
  }

  @override
  Stream<List<ReviewLog>> watchReviewHistoryByCard(int cardId) {
    return _dao
        .watchReviewHistoryByCard(cardId)
        .map((rows) => rows.map((row) => row.toDomain()).toList(growable: false));
  }

  @override
  Future<int> getTotalReviewCount() {
    return runDatabaseOperation(
      'Failed to compute total review count.',
      _dao.getTotalReviewCount,
    );
  }

  @override
  Stream<int> watchTotalReviewCount() {
    return _dao.watchTotalReviewCount();
  }
}
