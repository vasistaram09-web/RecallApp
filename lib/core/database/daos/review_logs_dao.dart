import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/review_logs_table.dart';

part 'review_logs_dao.g.dart';

/// Low-level Drift data access object for the `ReviewLogs` table.
@DriftAccessor(tables: [ReviewLogs])
class ReviewLogsDao extends DatabaseAccessor<AppDatabase>
    with _$ReviewLogsDaoMixin {
  ReviewLogsDao(super.attachedDatabase);

  Future<int> insertReviewLog(ReviewLogsCompanion entry) {
    return into(reviewLogs).insert(entry);
  }

  Future<List<ReviewLogRow>> getReviewHistoryByCard(int cardId) {
    return (select(reviewLogs)
          ..where((t) => t.cardId.equals(cardId))
          ..orderBy([
            (t) => OrderingTerm.desc(t.reviewedAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
  }

  Stream<List<ReviewLogRow>> watchReviewHistoryByCard(int cardId) {
    return (select(reviewLogs)
          ..where((t) => t.cardId.equals(cardId))
          ..orderBy([
            (t) => OrderingTerm.desc(t.reviewedAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Future<int> getTotalReviewCount() async {
    final countExp = reviewLogs.id.count();
    final query = selectOnly(reviewLogs)..addColumns([countExp]);
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  Stream<int> watchTotalReviewCount() {
    final countExp = reviewLogs.id.count();
    final query = selectOnly(reviewLogs)..addColumns([countExp]);
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  /// Watches all review log timestamps and ratings (newest-first) for
  /// streak, weekly activity, and recent-activity aggregation without loading
  /// flashcard content.
  Stream<List<({DateTime reviewedAt, int rating})>> watchReviewEvents() {
    final query = selectOnly(reviewLogs)
      ..addColumns([reviewLogs.reviewedAt, reviewLogs.rating])
      ..orderBy([OrderingTerm.desc(reviewLogs.reviewedAt)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => (
              reviewedAt: row.read(reviewLogs.reviewedAt)!,
              rating: row.read(reviewLogs.rating)!,
            ),
          )
          .toList(growable: false),
    );
  }
}
