import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/features/analytics/domain/analytics_models.dart';

void main() {
  final now = DateTime(2026, 12, 31, 14, 0);

  group('RatingDistribution', () {
    test('handles empty distribution without division by zero', () {
      const dist = RatingDistribution();
      expect(dist.isEmpty, isTrue);
      expect(dist.total, 0);
      expect(dist.againPercent, 0.0);
      expect(dist.hardPercent, 0.0);
      expect(dist.goodPercent, 0.0);
      expect(dist.easyPercent, 0.0);
    });

    test('computes accurate rating counts and percentages', () {
      final events = [
        (reviewedAt: now, rating: 1),
        (reviewedAt: now, rating: 2),
        (reviewedAt: now, rating: 3),
        (reviewedAt: now, rating: 3),
        (reviewedAt: now, rating: 4),
      ];
      final dist = computeRatingDistribution(events);
      expect(dist.total, 5);
      expect(dist.againPercent, closeTo(20.0, 0.001));
      expect(dist.hardPercent, closeTo(20.0, 0.001));
      expect(dist.goodPercent, closeTo(40.0, 0.001));
      expect(dist.easyPercent, closeTo(20.0, 0.001));
    });
  });

  group('Period filtering & average daily reviews', () {
    test('filters events by 7D, 30D, and All Time on local boundaries', () {
      final events = [
        (reviewedAt: DateTime(2026, 12, 31, 9, 0), rating: 3), // today
        (reviewedAt: DateTime(2026, 12, 25, 23, 0), rating: 3), // day 7
        (reviewedAt: DateTime(2026, 12, 24, 23, 0), rating: 3), // day 8
        (reviewedAt: DateTime(2026, 12, 2, 10, 0), rating: 3), // day 30
        (reviewedAt: DateTime(2026, 11, 15, 10, 0), rating: 3), // older
      ];

      expect(
        filterReviewEventsByPeriod(
          events,
          AnalyticsPeriod.last7Days,
          now: now,
        ).length,
        2,
      );
      expect(
        filterReviewEventsByPeriod(
          events,
          AnalyticsPeriod.last30Days,
          now: now,
        ).length,
        4,
      );
      expect(
        filterReviewEventsByPeriod(
          events,
          AnalyticsPeriod.allTime,
          now: now,
        ).length,
        5,
      );
    });

    test('computes average daily reviews safely for each period', () {
      expect(
        computeAverageDailyReviews(0, AnalyticsPeriod.last7Days, now: now),
        0.0,
      );
      expect(
        computeAverageDailyReviews(14, AnalyticsPeriod.last7Days, now: now),
        closeTo(2.0, 0.001),
      );
      expect(
        computeAverageDailyReviews(30, AnalyticsPeriod.last30Days, now: now),
        closeTo(1.0, 0.001),
      );
      expect(
        computeAverageDailyReviews(
          10,
          AnalyticsPeriod.allTime,
          allPeriodDates: [
            DateTime(2026, 12, 27), // 5-day inclusive span ending Dec 31
            DateTime(2026, 12, 31),
          ],
          now: now,
        ),
        closeTo(2.0, 0.001),
      );
    });
  });

  group('computeUpcomingWorkloadForecast', () {
    test(
      'separates overdue cards from next 7 local days without double counting',
      () {
        final dueDates = [
          DateTime(2026, 12, 29, 20, 0), // overdue
          DateTime(2026, 12, 30, 10, 0), // overdue
          DateTime(2026, 12, 31, 8, 0), // today
          DateTime(2026, 12, 31, 22, 0), // today
          DateTime(2027, 1, 1, 9, 0), // tomorrow
          DateTime(2027, 1, 6, 18, 0), // day 7 (index 6)
          DateTime(2027, 1, 7, 9, 0), // day 8 (excluded from next 7 days)
        ];

        final forecast = computeUpcomingWorkloadForecast(dueDates, now: now);
        expect(forecast.overdueCount, 2);
        expect(forecast.dueTodayCount, 2);
        expect(forecast.dueTomorrowCount, 1);
        expect(forecast.next7Days.length, 7);
        expect(forecast.next7Days.last.dueCount, 1);
        expect(forecast.totalNext7Days, 4);
        expect(forecast.hasAnyWorkload, isTrue);
      },
    );
  });

  group('buildAnalyticsSnapshot', () {
    test('keeps workload forecast unaffected by historical period filter', () {
      final raw = AnalyticsRawData(
        referenceNow: now,
        reviewEvents: [
          (reviewedAt: DateTime(2026, 12, 31, 10, 0), rating: 3),
          (reviewedAt: DateTime(2026, 11, 10, 10, 0), rating: 4),
        ],
        memoryInsights: const MemoryInsights(
          totalCards: 3,
          newCount: 1,
          reviewCount: 2,
          averageStability: 6.5,
          averageDifficulty: 4.2,
          trackedMemoryCount: 2,
        ),
        upcomingDueTimestamps: [
          DateTime(2026, 12, 30, 9, 0),
          DateTime(2027, 1, 2, 9, 0),
        ],
        deckStats: const [
          DeckPerformanceStat(
            deckId: 1,
            name: 'Dart',
            color: 0xFF17B8A6,
            totalCards: 3,
            dueCards: 1,
            reviewStateCards: 2,
            cardsWithLapses: 0,
            totalReviews: 2,
          ),
        ],
      );

      final sevenDay = buildAnalyticsSnapshot(raw, AnalyticsPeriod.last7Days);
      final allTime = buildAnalyticsSnapshot(raw, AnalyticsPeriod.allTime);

      expect(sevenDay.totalReviews, 1);
      expect(allTime.totalReviews, 2);
      expect(sevenDay.workloadForecast.overdueCount, 1);
      expect(allTime.workloadForecast.overdueCount, 1);
      expect(sevenDay.workloadForecast.totalNext7Days, 1);
      expect(allTime.workloadForecast.totalNext7Days, 1);
    });
  });
}
