import 'review_rating.dart';
import 'scheduling_result.dart';

/// Contract for submitting card reviews and previewing FSRS intervals backed
/// by persistent storage.
abstract interface class StudyReviewService {
  /// Loads the card and its latest review timestamp, computes the FSRS update,
  /// and atomically persists both the updated card and new review log.
  Future<ReviewSubmissionResult> submitReview({
    required int cardId,
    required ReviewRating rating,
    DateTime? reviewedAt,
    int? reviewDurationMs,
    int? currentStep,
  });

  /// Returns non-persisted scheduling previews for all four ratings.
  Future<Map<ReviewRating, FsrsScheduleResult>> previewRatings({
    required int cardId,
    DateTime? reviewedAt,
    int? currentStep,
  });
}
