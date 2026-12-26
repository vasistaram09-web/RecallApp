import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_provider.dart';
import '../../cards/data/cards_providers.dart';
import '../../reviews/data/reviews_providers.dart';
import '../domain/fsrs_config.dart';
import '../domain/fsrs_engine.dart';
import '../domain/fsrs_exception.dart';
import '../domain/review_rating.dart';
import '../domain/scheduling_result.dart';
import '../domain/study_review_service.dart';
import 'drift_study_review_service.dart';

/// Holds the active [FsrsConfig].
///
/// Defaults to FlashFlow's standard retention target (0.90) with fuzzing
/// enabled. Tests and settings screens can update or override this provider.
class FsrsConfigNotifier extends Notifier<FsrsConfig> {
  @override
  FsrsConfig build() {
    return FsrsConfig(desiredRetention: AppConstants.defaultDesiredRetention);
  }

  void updateConfig(FsrsConfig config) {
    config.validate();
    state = config;
  }

  void setDesiredRetention(double retention) {
    state = state.copyWith(desiredRetention: retention);
  }
}

final fsrsConfigProvider = NotifierProvider<FsrsConfigNotifier, FsrsConfig>(
  FsrsConfigNotifier.new,
);

/// Provides the real `fsrs` package [fsrs.Scheduler] built from
/// [fsrsConfigProvider].
final fsrsSchedulerProvider = Provider<fsrs.Scheduler>((ref) {
  final config = ref.watch(fsrsConfigProvider);
  return config.createScheduler();
});

/// Provides the [FsrsEngine] wrapping [fsrsSchedulerProvider].
final fsrsEngineProvider = Provider<FsrsEngine>((ref) {
  final config = ref.watch(fsrsConfigProvider);
  final scheduler = ref.watch(fsrsSchedulerProvider);
  return FsrsEngine(config: config, scheduler: scheduler);
});

/// Provides the transactional Drift-backed [StudyReviewService].
final studyReviewServiceProvider = Provider<StudyReviewService>((ref) {
  return DriftStudyReviewService(
    database: ref.watch(appDatabaseProvider),
    cardRepository: ref.watch(cardRepositoryProvider),
    reviewRepository: ref.watch(reviewRepositoryProvider),
    engine: ref.watch(fsrsEngineProvider),
  );
});

/// Coordinates review submissions with duplicate/in-flight protection for each
/// card and exposes the latest [ReviewSubmissionResult] state.
class ReviewSubmissionNotifier
    extends AsyncNotifier<ReviewSubmissionResult?> {
  final Set<int> _inFlightCardIds = <int>{};

  @override
  Future<ReviewSubmissionResult?> build() async => null;

  /// Submits a review rating for [cardId] atomically.
  ///
  /// Throws [FsrsSchedulingException] with [FsrsErrorCode.duplicateSubmission]
  /// if a submission for the same card is already in flight.
  Future<ReviewSubmissionResult> submit({
    required int cardId,
    required ReviewRating rating,
    DateTime? reviewedAt,
    int? reviewDurationMs,
    int? currentStep,
  }) async {
    if (!_inFlightCardIds.add(cardId)) {
      throw FsrsSchedulingException(
        'A review submission for card #$cardId is already in progress.',
        code: FsrsErrorCode.duplicateSubmission,
      );
    }

    state = const AsyncLoading();
    try {
      final result = await ref
          .read(studyReviewServiceProvider)
          .submitReview(
            cardId: cardId,
            rating: rating,
            reviewedAt: reviewedAt,
            reviewDurationMs: reviewDurationMs,
            currentStep: currentStep,
          );
      state = AsyncData(result);
      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    } finally {
      _inFlightCardIds.remove(cardId);
    }
  }
}

final reviewSubmissionProvider =
    AsyncNotifierProvider<ReviewSubmissionNotifier, ReviewSubmissionResult?>(
      ReviewSubmissionNotifier.new,
    );
