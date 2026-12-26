import 'dart:math' as math;

import 'package:fsrs/fsrs.dart' as fsrs;

import '../../cards/domain/card_state.dart';
import '../../cards/domain/study_card.dart';
import 'fsrs_card_converter.dart';
import 'fsrs_config.dart';
import 'fsrs_exception.dart';
import 'review_rating.dart';
import 'scheduling_result.dart';

/// Stateless wrapper around the real `fsrs: 2.0.1` [fsrs.Scheduler].
///
/// Handles:
/// - UTC conversion & date validation required by `fsrs`.
/// - Conversion between [StudyCard] and [fsrs.Card].
/// - Calculating next due date, stability, difficulty, retrievability, reps,
///   lapses, card state, and scheduled interval for all four ratings.
class FsrsEngine {
  FsrsEngine({
    required this.config,
    fsrs.Scheduler? scheduler,
  }) : scheduler = scheduler ?? config.createScheduler();

  /// Active scheduler configuration.
  final FsrsConfig config;

  /// Underlying `fsrs` package scheduler instance.
  final fsrs.Scheduler scheduler;

  /// Schedules a brand-new card for the first time using [rating].
  FsrsScheduleResult scheduleNewCard(
    StudyCard card,
    ReviewRating rating, {
    DateTime? reviewDateTime,
  }) {
    if (card.state != CardState.newCard || card.reps != 0) {
      throw FsrsSchedulingException(
        'Card #${card.id} is not a new card (state=${card.state.name}, reps=${card.reps}).',
        code: FsrsErrorCode.invalidState,
      );
    }

    return reviewCard(
      card,
      rating,
      reviewDateTime: reviewDateTime,
      lastReview: null,
      currentStep: 0,
    );
  }

  /// Reviews a new or existing [card] with [rating] at [reviewDateTime].
  ///
  /// [reviewDateTime] is converted to UTC (required by `fsrs: 2.0.1`).
  /// When [lastReview] is provided, it must not be later than [reviewDateTime].
  FsrsScheduleResult reviewCard(
    StudyCard card,
    ReviewRating rating, {
    DateTime? reviewDateTime,
    DateTime? lastReview,
    int? currentStep,
    int? reviewDurationMs,
  }) {
    final reviewTimeUtc = (reviewDateTime ?? DateTime.now()).toUtc();
    final lastReviewUtc = lastReview?.toUtc();

    if (lastReviewUtc != null && reviewTimeUtc.isBefore(lastReviewUtc)) {
      throw FsrsSchedulingException(
        'Review timestamp ($reviewTimeUtc) cannot be earlier than '
        'previous review timestamp ($lastReviewUtc) for card #${card.id}.',
        code: FsrsErrorCode.invalidDate,
      );
    }

    final fsrsCard = FsrsCardConverter.toFsrsCard(
      card,
      lastReview: lastReviewUtc,
      currentStep: currentStep,
      learningSteps: config.learningSteps,
      relearningSteps: config.relearningSteps,
    );

    final retrievabilityBefore = getRetrievability(
      card,
      currentDateTime: reviewTimeUtc,
      lastReview: lastReviewUtc,
      currentStep: currentStep,
    );

    final (card: updatedFsrsCard, reviewLog: _) = scheduler.reviewCard(
      fsrsCard,
      rating.fsrsRating,
      reviewDateTime: reviewTimeUtc,
      reviewDuration: reviewDurationMs,
    );

    final retrievabilityAfter = scheduler.getCardRetrievability(
      updatedFsrsCard,
      currentDateTime: reviewTimeUtc,
    );

    final nextReps = card.reps + 1;
    final nextLapses = _computeNextLapses(
      previousState: card.state,
      currentLapses: card.lapses,
      rating: rating,
    );

    final elapsedDays = lastReviewUtc == null
        ? 0
        : math.max(0, reviewTimeUtc.difference(lastReviewUtc).inDays);

    final scheduledInterval = updatedFsrsCard.due.difference(reviewTimeUtc);
    final scheduledDays = math.max(0, scheduledInterval.inDays);

    final updatedCard = FsrsCardConverter.applyFsrsCard(
      previousCard: card,
      scheduledCard: updatedFsrsCard,
      reps: nextReps,
      lapses: nextLapses,
      updatedAt: reviewTimeUtc,
    );

    return FsrsScheduleResult(
      updatedCard: updatedCard,
      rating: rating,
      reviewedAt: reviewTimeUtc,
      elapsedDays: elapsedDays,
      scheduledDays: scheduledDays,
      scheduledInterval: scheduledInterval,
      retrievabilityBefore: retrievabilityBefore,
      retrievabilityAfter: retrievabilityAfter,
      nextStep: updatedFsrsCard.step,
    );
  }

  /// Computes scheduling previews for all four ratings without mutating state.
  Map<ReviewRating, FsrsScheduleResult> previewAllRatings(
    StudyCard card, {
    DateTime? reviewDateTime,
    DateTime? lastReview,
    int? currentStep,
  }) {
    final timestamp = (reviewDateTime ?? DateTime.now()).toUtc();
    return {
      for (final rating in ReviewRating.values)
        rating: reviewCard(
          card,
          rating,
          reviewDateTime: timestamp,
          lastReview: lastReview,
          currentStep: currentStep,
        ),
    };
  }

  /// Computes predicted recall probability (`0.0..1.0`) for [card] at
  /// [currentDateTime]. Returns `0.0` for cards with no prior review.
  double getRetrievability(
    StudyCard card, {
    DateTime? currentDateTime,
    DateTime? lastReview,
    int? currentStep,
  }) {
    final lastReviewUtc = lastReview?.toUtc();
    if (lastReviewUtc == null) {
      return 0.0;
    }

    final fsrsCard = FsrsCardConverter.toFsrsCard(
      card,
      lastReview: lastReviewUtc,
      currentStep: currentStep,
      learningSteps: config.learningSteps,
      relearningSteps: config.relearningSteps,
    );

    return scheduler.getCardRetrievability(
      fsrsCard,
      currentDateTime: (currentDateTime ?? DateTime.now()).toUtc(),
    );
  }

  int _computeNextLapses({
    required CardState previousState,
    required int currentLapses,
    required ReviewRating rating,
  }) {
    if (previousState == CardState.review && rating == ReviewRating.again) {
      return currentLapses + 1;
    }
    return currentLapses;
  }
}
