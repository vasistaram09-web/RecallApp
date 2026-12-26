import 'review_log.dart';

/// Contract for recording and querying review history.
abstract interface class ReviewRepository {
  Future<ReviewLog> saveReviewLog({
    required int cardId,
    required int rating,
    DateTime? reviewedAt,
    int elapsedDays = 0,
    int scheduledDays = 0,
  });

  Future<List<ReviewLog>> getReviewHistoryByCard(int cardId);

  Stream<List<ReviewLog>> watchReviewHistoryByCard(int cardId);

  Future<int> getTotalReviewCount();

  Stream<int> watchTotalReviewCount();
}
