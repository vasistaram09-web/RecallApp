import '../../dashboard/domain/dashboard_statistics.dart';

/// Historical date range filter for Analytics & Progress.
///
/// Upcoming workload forecast is always future-facing and is intentionally
/// unaffected by historical period selection.
enum AnalyticsPeriod {
  last7Days('7 Days', '7D', 7),
  last30Days('30 Days', '30D', 30),
  allTime('All Time', 'All', null);

  const AnalyticsPeriod(this.label, this.shortLabel, this.dayCount);

  final String label;
  final String shortLabel;

  /// Number of local calendar days included (`null` = full history).
  final int? dayCount;
}

/// Review rating breakdown with safe percentage calculations.
class RatingDistribution {
  const RatingDistribution({
    this.againCount = 0,
    this.hardCount = 0,
    this.goodCount = 0,
    this.easyCount = 0,
  });

  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;

  int get total => againCount + hardCount + goodCount + easyCount;

  bool get isEmpty => total == 0;

  double percentageOf(int count) {
    if (total <= 0) return 0.0;
    return (count / total) * 100.0;
  }

  double get againPercent => percentageOf(againCount);
  double get hardPercent => percentageOf(hardCount);
  double get goodPercent => percentageOf(goodCount);
  double get easyPercent => percentageOf(easyCount);
}

/// FSRS memory metrics aggregated directly from persisted `Cards` rows.
///
/// Note: [averageStability] is the mean FSRS stability (measured in days)
/// across cards that have been reviewed (`stability > 0`). It is **not** a
/// retention percentage.
class MemoryInsights {
  const MemoryInsights({
    this.totalCards = 0,
    this.newCount = 0,
    this.learningCount = 0,
    this.reviewCount = 0,
    this.relearningCount = 0,
    this.averageStability = 0.0,
    this.averageDifficulty = 0.0,
    this.cardsWithLapses = 0,
    this.totalLapses = 0,
    this.totalReps = 0,
    this.trackedMemoryCount = 0,
  });

  final int totalCards;
  final int newCount;
  final int learningCount;
  final int reviewCount;
  final int relearningCount;
  final double averageStability;
  final double averageDifficulty;
  final int cardsWithLapses;
  final int totalLapses;
  final int totalReps;

  /// Number of cards with `stability > 0` included in [averageStability] and
  /// [averageDifficulty] so brand-new zero-stability cards do not skew means.
  final int trackedMemoryCount;

  bool get hasTrackedMemory => trackedMemoryCount > 0;
}

/// Single day bucket in the future-facing 7-day workload forecast.
class UpcomingDayWorkload {
  const UpcomingDayWorkload({
    required this.date,
    required this.dueCount,
    this.isToday = false,
    this.isTomorrow = false,
  });

  final DateTime date;
  final int dueCount;
  final bool isToday;
  final bool isTomorrow;
}

/// Estimate of upcoming review workload derived strictly from persisted
/// `Cards.dueDate` values.
///
/// Overdue cards (`dueDate < startOfToday`) are counted separately in
/// [overdueCount] and intentionally excluded from [next7Days].
class UpcomingWorkloadForecast {
  const UpcomingWorkloadForecast({
    this.overdueCount = 0,
    this.dueTodayCount = 0,
    this.dueTomorrowCount = 0,
    this.next7Days = const [],
  });

  final int overdueCount;
  final int dueTodayCount;
  final int dueTomorrowCount;
  final List<UpcomingDayWorkload> next7Days;

  int get totalNext7Days =>
      next7Days.fold<int>(0, (sum, day) => sum + day.dueCount);

  bool get hasAnyWorkload => overdueCount > 0 || totalNext7Days > 0;
}

/// Per-deck analytics row aggregated in SQLite.
class DeckPerformanceStat {
  const DeckPerformanceStat({
    required this.deckId,
    required this.name,
    required this.color,
    required this.totalCards,
    required this.dueCards,
    required this.reviewStateCards,
    required this.cardsWithLapses,
    required this.totalReviews,
  });

  final int deckId;
  final String name;
  final int color;
  final int totalCards;
  final int dueCards;
  final int reviewStateCards;
  final int cardsWithLapses;
  final int totalReviews;
}

/// Raw database-backed payload cached by Riverpod so switching
/// [AnalyticsPeriod] never triggers redundant SQLite queries.
class AnalyticsRawData {
  const AnalyticsRawData({
    required this.referenceNow,
    this.reviewEvents = const [],
    this.memoryInsights = const MemoryInsights(),
    this.upcomingDueTimestamps = const [],
    this.deckStats = const [],
  });

  final DateTime referenceNow;
  final List<({DateTime reviewedAt, int rating})> reviewEvents;
  final MemoryInsights memoryInsights;
  final List<DateTime> upcomingDueTimestamps;
  final List<DeckPerformanceStat> deckStats;
}

/// Complete, period-filtered immutable analytics snapshot rendered by
/// `AnalyticsScreen`.
class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.period,
    required this.referenceNow,
    this.totalReviews = 0,
    this.totalFlashcards = 0,
    this.activeDecks = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalActiveStudyDays = 0,
    this.studiedToday = false,
    this.reviewsToday = 0,
    this.averageDailyReviews = 0.0,
    this.activitySeries = const [],
    this.weeklyConsistency = const [],
    this.ratingDistribution = const RatingDistribution(),
    this.memoryInsights = const MemoryInsights(),
    this.workloadForecast = const UpcomingWorkloadForecast(),
    this.deckStats = const [],
    this.recentActivity = const [],
  });

  final AnalyticsPeriod period;
  final DateTime referenceNow;
  final int totalReviews;
  final int totalFlashcards;
  final int activeDecks;
  final int currentStreak;
  final int longestStreak;
  final int totalActiveStudyDays;
  final bool studiedToday;
  final int reviewsToday;
  final double averageDailyReviews;

  /// Daily activity bars matching the selected [period] (oldest -> newest).
  final List<DailyReviewActivity> activitySeries;

  /// Always the last 7 local days (reusing dashboard `buildWeeklyActivitySeries`).
  final List<DailyReviewActivity> weeklyConsistency;

  final RatingDistribution ratingDistribution;
  final MemoryInsights memoryInsights;
  final UpcomingWorkloadForecast workloadForecast;
  final List<DeckPerformanceStat> deckStats;

  /// Recent review days (newest -> oldest) within the selected [period].
  final List<DailyReviewActivity> recentActivity;

  bool get hasAnyReviewsInPeriod => totalReviews > 0;
  bool get hasDecks => activeDecks > 0;
}

/// Filters review events to the selected historical [period] using local
/// calendar-day boundaries.
List<({DateTime reviewedAt, int rating})> filterReviewEventsByPeriod(
  List<({DateTime reviewedAt, int rating})> events,
  AnalyticsPeriod period, {
  DateTime? now,
}) {
  final dayCount = period.dayCount;
  if (dayCount == null) return events;

  final today = normalizeLocalDay(now ?? DateTime.now());
  final startDay = today.subtract(Duration(days: dayCount - 1));

  return events
      .where((event) {
        final day = normalizeLocalDay(event.reviewedAt);
        return !day.isBefore(startDay) && !day.isAfter(today);
      })
      .toList(growable: false);
}

/// Computes rating counts from review events.
RatingDistribution computeRatingDistribution(
  Iterable<({DateTime reviewedAt, int rating})> events,
) {
  var again = 0;
  var hard = 0;
  var good = 0;
  var easy = 0;

  for (final event in events) {
    switch (event.rating) {
      case 1:
        again++;
      case 2:
        hard++;
      case 3:
        good++;
      case 4:
        easy++;
    }
  }

  return RatingDistribution(
    againCount: again,
    hardCount: hard,
    goodCount: good,
    easyCount: easy,
  );
}

/// Computes average daily reviews safely without dividing by zero.
///
/// - For `7D` and `30D`, divides total period reviews by `7` or `30`.
/// - For `All Time`, divides total reviews by the span in days from the
///   earliest review date through today (at least `1` when reviews exist).
double computeAverageDailyReviews(
  int totalReviews,
  AnalyticsPeriod period, {
  Iterable<DateTime> allPeriodDates = const [],
  DateTime? now,
}) {
  if (totalReviews <= 0) return 0.0;
  final fixedDays = period.dayCount;
  if (fixedDays != null) {
    return totalReviews / fixedDays;
  }

  if (allPeriodDates.isEmpty) return 0.0;
  final today = normalizeLocalDay(now ?? DateTime.now());
  DateTime? earliest;
  for (final d in allPeriodDates) {
    final day = normalizeLocalDay(d);
    if (earliest == null || day.isBefore(earliest)) {
      earliest = day;
    }
  }
  if (earliest == null) return 0.0;
  final spanDays = today.difference(earliest).inDays + 1;
  return totalReviews / (spanDays < 1 ? 1 : spanDays);
}

/// Builds a continuous daily activity series (oldest -> newest) for [period].
///
/// Reuses `buildWeeklyActivitySeries` for 7-day views. For `All Time`, caps
/// the displayed chart window to the most recent 30 local days so bars remain
/// legible while overview totals still reflect all-time history.
List<DailyReviewActivity> buildActivitySeriesForPeriod(
  Map<DateTime, DailyReviewActivity> byDay,
  AnalyticsPeriod period, {
  DateTime? now,
}) {
  final referenceNow = now ?? DateTime.now();
  if (period == AnalyticsPeriod.last7Days) {
    return buildWeeklyActivitySeries(byDay, now: referenceNow);
  }

  final today = normalizeLocalDay(referenceNow);
  const days = 30;
  return List<DailyReviewActivity>.generate(days, (index) {
    final day = today.subtract(Duration(days: days - 1 - index));
    final existing = byDay[day];
    if (existing != null) {
      return DailyReviewActivity(
        date: day,
        reviewCount: existing.reviewCount,
        againCount: existing.againCount,
        hardCount: existing.hardCount,
        goodCount: existing.goodCount,
        easyCount: existing.easyCount,
        isToday: day == today,
      );
    }
    return DailyReviewActivity(
      date: day,
      reviewCount: 0,
      isToday: day == today,
    );
  }, growable: false);
}

/// Groups persisted `dueDate` timestamps into Overdue, Due Today,
/// Due Tomorrow, and the next 7 local calendar days without double counting.
UpcomingWorkloadForecast computeUpcomingWorkloadForecast(
  Iterable<DateTime> dueDates, {
  DateTime? now,
}) {
  final today = normalizeLocalDay(now ?? DateTime.now());
  final tomorrow = today.add(const Duration(days: 1));
  final lastDay = today.add(const Duration(days: 6));

  var overdue = 0;
  final futureBuckets = <DateTime, int>{
    for (var i = 0; i < 7; i++) today.add(Duration(days: i)): 0,
  };

  for (final rawDue in dueDates) {
    final dueDay = normalizeLocalDay(rawDue);
    if (dueDay.isBefore(today)) {
      overdue++;
    } else if (!dueDay.isAfter(lastDay)) {
      futureBuckets[dueDay] = (futureBuckets[dueDay] ?? 0) + 1;
    }
  }

  final days = List<UpcomingDayWorkload>.generate(7, (index) {
    final day = today.add(Duration(days: index));
    return UpcomingDayWorkload(
      date: day,
      dueCount: futureBuckets[day] ?? 0,
      isToday: day == today,
      isTomorrow: day == tomorrow,
    );
  }, growable: false);

  return UpcomingWorkloadForecast(
    overdueCount: overdue,
    dueTodayCount: futureBuckets[today] ?? 0,
    dueTomorrowCount: futureBuckets[tomorrow] ?? 0,
    next7Days: days,
  );
}

/// Derives a complete [AnalyticsSnapshot] from cached [AnalyticsRawData] for
/// the chosen [period] without re-querying SQLite.
AnalyticsSnapshot buildAnalyticsSnapshot(
  AnalyticsRawData raw,
  AnalyticsPeriod period,
) {
  final now = raw.referenceNow;
  final today = normalizeLocalDay(now);

  // Full-history aggregations for streaks & "reviewed today" consistency.
  final allByDay = aggregateReviewsByDay(raw.reviewEvents, now: now);
  final streaks = computeStudyStreaks(
    raw.reviewEvents.map((e) => e.reviewedAt),
    now: now,
  );
  final weeklyConsistency = buildWeeklyActivitySeries(allByDay, now: now);
  final reviewsToday = allByDay[today]?.reviewCount ?? 0;

  // Period-filtered aggregations.
  final periodEvents = filterReviewEventsByPeriod(
    raw.reviewEvents,
    period,
    now: now,
  );
  final periodByDay = aggregateReviewsByDay(periodEvents, now: now);
  final distribution = computeRatingDistribution(periodEvents);
  final avgDaily = computeAverageDailyReviews(
    periodEvents.length,
    period,
    allPeriodDates: periodEvents.map((e) => e.reviewedAt),
    now: now,
  );
  final activitySeries = buildActivitySeriesForPeriod(
    allByDay,
    period,
    now: now,
  );
  final recentDays = periodByDay.values.toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  final forecast = computeUpcomingWorkloadForecast(
    raw.upcomingDueTimestamps,
    now: now,
  );

  return AnalyticsSnapshot(
    period: period,
    referenceNow: now,
    totalReviews: periodEvents.length,
    totalFlashcards: raw.memoryInsights.totalCards,
    activeDecks: raw.deckStats.length,
    currentStreak: streaks.current,
    longestStreak: streaks.longest,
    totalActiveStudyDays: allByDay.length,
    studiedToday: streaks.studiedToday,
    reviewsToday: reviewsToday,
    averageDailyReviews: avgDaily,
    activitySeries: activitySeries,
    weeklyConsistency: weeklyConsistency,
    ratingDistribution: distribution,
    memoryInsights: raw.memoryInsights,
    workloadForecast: forecast,
    deckStats: raw.deckStats,
    recentActivity: recentDays.take(10).toList(growable: false),
  );
}
