import '../../cards/domain/study_card.dart';
import '../../reviews/domain/review_log.dart';
import 'review_rating.dart';

/// Pure scheduling output returned by [FsrsEngine.reviewCard] before
/// persistence.
class FsrsScheduleResult {
  const FsrsScheduleResult({
    required this.updatedCard,
    required this.rating,
    required this.reviewedAt,
    required this.elapsedDays,
    required this.scheduledDays,
    required this.scheduledInterval,
    required this.retrievabilityBefore,
    required this.retrievabilityAfter,
    required this.nextStep,
  });

  /// Card carrying the updated FSRS due date, stability, difficulty, reps,
  /// lapses, and state.
  final StudyCard updatedCard;

  /// Rating that produced this scheduling outcome.
  final ReviewRating rating;

  /// UTC timestamp of the review.
  final DateTime reviewedAt;

  /// Whole days elapsed since the card's previous review (`0` for new cards).
  final int elapsedDays;

  /// Whole days until the next due date (`0` for intra-day learning steps).
  final int scheduledDays;

  /// Exact duration until the card is due next (preserves minute-level steps).
  final Duration scheduledInterval;

  /// Predicted recall probability immediately prior to this review (`0.0..1.0`).
  final double retrievabilityBefore;

  /// Predicted recall probability immediately after this review (`0.0..1.0`).
  final double retrievabilityAfter;

  /// FSRS learning/relearning step after the review (`null` when graduated to review).
  final int? nextStep;
}

/// Complete persisted outcome returned after a review transaction succeeds.
class ReviewSubmissionResult {
  const ReviewSubmissionResult({
    required this.scheduleResult,
    required this.reviewLog,
  });

  final FsrsScheduleResult scheduleResult;
  final ReviewLog reviewLog;

  StudyCard get updatedCard => scheduleResult.updatedCard;
}
