import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/features/dashboard/domain/dashboard_statistics.dart';

void main() {
  group('dashboardGreeting', () {
    test('returns time-based greeting with optional display name', () {
      expect(dashboardGreeting(DateTime(2026, 12, 29, 8)), 'Good morning');
      expect(dashboardGreeting(DateTime(2026, 12, 29, 14)), 'Good afternoon');
      expect(dashboardGreeting(DateTime(2026, 12, 29, 19)), 'Good evening');
      expect(
        dashboardGreeting(DateTime(2026, 12, 29, 9), userName: '  Alex  '),
        'Good morning, Alex',
      );
      expect(
        dashboardGreeting(DateTime(2026, 12, 29, 9), userName: '   '),
        'Good morning',
      );
    });
  });

  group('DashboardStatistics computed fields', () {
    test('computes daily progress, remaining, and pending reviews', () {
      const stats = DashboardStatistics(
        dailyGoal: 20,
        reviewedToday: 12,
        overdueCards: 3,
        dueToday: 5,
      );
      expect(stats.totalPendingReviews, 8);
      expect(stats.remainingToday, 8);
      expect(stats.dailyProgress, closeTo(0.6, 0.001));
      expect(stats.dailyProgressPercent, 60);
      expect(stats.isDailyGoalComplete, isFalse);

      const done = DashboardStatistics(dailyGoal: 10, reviewedToday: 14);
      expect(done.remainingToday, 0);
      expect(done.dailyProgress, 1.0);
      expect(done.isDailyGoalComplete, isTrue);
    });

    test('handles empty stats without misleading values', () {
      const empty = DashboardStatistics();
      expect(empty.hasDecks, isFalse);
      expect(empty.hasDueReviews, isFalse);
      expect(empty.hasWeeklyActivity, isFalse);
      expect(empty.hasRecentActivity, isFalse);
      expect(empty.currentStreak, 0);
      expect(empty.longestStreak, 0);
    });
  });

  group('computeStudyStreaks', () {
    final now = DateTime(2026, 12, 29, 15, 0);

    test('returns zeros when no reviews exist', () {
      final result = computeStudyStreaks(const [], now: now);
      expect(result.current, 0);
      expect(result.longest, 0);
      expect(result.studiedToday, isFalse);
    });

    test('computes current and longest streaks accurately', () {
      final timestamps = [
        DateTime(2026, 12, 29, 9, 0), // today
        DateTime(2026, 12, 29, 11, 0), // duplicate day
        DateTime(2026, 12, 28, 18, 0), // yesterday
        DateTime(2026, 12, 27, 20, 0), // 2 days ago -> current = 3
        // gap on Dec 26
        DateTime(2026, 12, 25, 10, 0),
        DateTime(2026, 12, 24, 10, 0),
        DateTime(2026, 12, 23, 10, 0),
        DateTime(2026, 12, 22, 10, 0), // 4-day run -> longest = 4
      ];
      final result = computeStudyStreaks(timestamps, now: now);
      expect(result.current, 3);
      expect(result.longest, 4);
      expect(result.studiedToday, isTrue);
    });

    test('keeps current streak alive when last review was yesterday', () {
      final timestamps = [
        DateTime(2026, 12, 28, 21, 0),
        DateTime(2026, 12, 27, 19, 0),
      ];
      final result = computeStudyStreaks(timestamps, now: now);
      expect(result.current, 2);
      expect(result.longest, 2);
      expect(result.studiedToday, isFalse);
    });
  });

  group('aggregateReviewsByDay & buildWeeklyActivitySeries', () {
    test('groups ratings per day and builds 7-day series ending today', () {
      final now = DateTime(2026, 12, 29, 12, 0);
      final events = [
        (reviewedAt: DateTime(2026, 12, 29, 9, 0), rating: 3),
        (reviewedAt: DateTime(2026, 12, 29, 10, 0), rating: 4),
        (reviewedAt: DateTime(2026, 12, 29, 11, 0), rating: 1),
        (reviewedAt: DateTime(2026, 12, 27, 15, 0), rating: 2),
      ];

      final byDay = aggregateReviewsByDay(events, now: now);
      final series = buildWeeklyActivitySeries(byDay, now: now);

      expect(series.length, 7);
      expect(series.last.isToday, isTrue);
      expect(series.last.reviewCount, 3);
      expect(series.last.goodCount, 1);
      expect(series.last.easyCount, 1);
      expect(series.last.againCount, 1);
      expect(series[4].reviewCount, 1);
      expect(series[4].hardCount, 1);
      expect(series[5].reviewCount, 0);
    });
  });
}
