import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../domain/review_log.dart';
import '../domain/review_repository.dart';
import 'drift_review_repository.dart';

/// Provides the Drift-backed [ReviewRepository].
final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftReviewRepository(db.reviewLogsDao);
});

/// Reactive stream of review logs for a single card.
final reviewHistoryByCardStreamProvider =
    StreamProvider.family<List<ReviewLog>, int>((ref, cardId) {
      return ref
          .watch(reviewRepositoryProvider)
          .watchReviewHistoryByCard(cardId);
    });

/// Reactive stream of the total persisted review count.
final totalReviewCountStreamProvider = StreamProvider<int>((ref) {
  return ref.watch(reviewRepositoryProvider).watchTotalReviewCount();
});
