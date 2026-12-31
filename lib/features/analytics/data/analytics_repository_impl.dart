import 'dart:async';

import '../../../core/database/app_database.dart';
import '../../dashboard/domain/dashboard_statistics.dart';
import '../domain/analytics_models.dart';
import '../domain/analytics_repository.dart';

/// Drift-backed implementation of [AnalyticsRepository] combining four
/// lightweight aggregate streams without loading flashcard text.
class AnalyticsRepositoryImpl implements AnalyticsRepository {
  AnalyticsRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<AnalyticsRawData> watchAnalyticsRawData({DateTime? now}) {
    final referenceNow = now ?? DateTime.now();
    final today = normalizeLocalDay(referenceNow);
    final endOfForecast = today
        .add(const Duration(days: 7))
        .subtract(const Duration(milliseconds: 1));

    final controller = StreamController<AnalyticsRawData>();

    List<({DateTime reviewedAt, int rating})>? latestEvents;
    MemoryInsights? latestMemory;
    List<DateTime>? latestDueDates;
    List<DeckPerformanceStat>? latestDecks;

    var hasEvents = false;
    var hasMemory = false;
    var hasDueDates = false;
    var hasDecks = false;

    void emitIfReady() {
      if (controller.isClosed) return;
      if (!hasEvents || !hasMemory || !hasDueDates || !hasDecks) return;

      controller.add(
        AnalyticsRawData(
          referenceNow: referenceNow,
          reviewEvents: latestEvents ?? const [],
          memoryInsights: latestMemory ?? const MemoryInsights(),
          upcomingDueTimestamps: latestDueDates ?? const [],
          deckStats: latestDecks ?? const [],
        ),
      );
    }

    final subscriptions = <StreamSubscription<Object?>>[];

    controller.onListen = () {
      subscriptions.add(
        _db.reviewLogsDao.watchReviewEvents().listen((events) {
          latestEvents = events;
          hasEvents = true;
          emitIfReady();
        }, onError: controller.addError),
      );

      subscriptions.add(
        _db.cardsDao.watchMemoryInsightsAggregate().listen((agg) {
          latestMemory = MemoryInsights(
            totalCards: agg.totalCards,
            newCount: agg.newCount,
            learningCount: agg.learningCount,
            reviewCount: agg.reviewCount,
            relearningCount: agg.relearningCount,
            averageStability: agg.avgStability,
            averageDifficulty: agg.avgDifficulty,
            cardsWithLapses: agg.cardsWithLapses,
            totalLapses: agg.totalLapses,
            totalReps: agg.totalReps,
            trackedMemoryCount: agg.trackedMemoryCount,
          );
          hasMemory = true;
          emitIfReady();
        }, onError: controller.addError),
      );

      subscriptions.add(
        _db.cardsDao
            .watchUpcomingDueTimestamps(endOfForecast: endOfForecast)
            .listen((dueDates) {
              latestDueDates = dueDates;
              hasDueDates = true;
              emitIfReady();
            }, onError: controller.addError),
      );

      subscriptions.add(
        _db.decksDao.watchDeckAnalytics(asOf: referenceNow).listen((rows) {
          latestDecks = rows
              .map(
                (r) => DeckPerformanceStat(
                  deckId: r.deckId,
                  name: r.name,
                  color: r.color,
                  totalCards: r.totalCards,
                  dueCards: r.dueCards,
                  reviewStateCards: r.reviewStateCards,
                  cardsWithLapses: r.cardsWithLapses,
                  totalReviews: r.totalReviews,
                ),
              )
              .toList(growable: false);
          hasDecks = true;
          emitIfReady();
        }, onError: controller.addError),
      );
    };

    controller.onCancel = () async {
      final futures = [for (final sub in subscriptions) sub.cancel()];
      subscriptions.clear();
      await Future.wait(futures);
    };

    return controller.stream;
  }
}
