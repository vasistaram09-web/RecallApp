/// Daily review aggregate used for the 7-day weekly activity chart and
/// recent study activity feed.
class DailyReviewActivity {
  const DailyReviewActivity({
    required this.date,
    required this.reviewCount,
    this.againCount = 0,
    this.hardCount = 0,
    this.goodCount = 0,
    this.easyCount = 0,
    this.isToday = false,
  });

  /// Local calendar date (midnight `00:00:00`).
  final DateTime date;
  final int reviewCount;
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;
  final bool isToday;

  bool get hasActivity => reviewCount > 0;
}

/// Pure immutable snapshot of the FlashFlow Dashboard computed from real
/// persisted SQLite records.
class DashboardStatistics {
  const DashboardStatistics({
    this.totalDecks = 0,
    this.totalCards = 0,
    this.totalReviews = 0,
    this.reviewedToday = 0,
    this.dailyGoal = 20,
    this.dueToday = 0,
    this.overdueCards = 0,
    this.upcomingTomorrow = 0,
    this.newCards = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.studiedToday = false,
    this.weeklyActivity = const [],
    this.recentActivity = const [],
    this.primaryDueDeckId,
    this.primaryDueDeckName,
    this.primaryAnyDeckId,
    this.userName,
  });

  final int totalDecks;
  final int totalCards;
  final int totalReviews;
  final int reviewedToday;
  final int dailyGoal;

  /// Cards whose `dueDate` is strictly before today's local start (00:00).
  final int overdueCards;

  /// Cards whose `dueDate` is due today (`>= startOfToday && <= now`).
  final int dueToday;

  /// Cards scheduled for tomorrow (`> now && <= endOfTomorrow`).
  final int upcomingTomorrow;

  final int newCards;
  final int currentStreak;
  final int longestStreak;
  final bool studiedToday;

  /// Ordered oldest -> newest (7 entries ending with today).
  final List<DailyReviewActivity> weeklyActivity;

  /// Ordered newest -> oldest containing only days with actual reviews.
  final List<DailyReviewActivity> recentActivity;

  /// Deck with the most due cards (for one-tap Start Review).
  final int? primaryDueDeckId;
  final String? primaryDueDeckName;

  /// Fallback deck ID when decks exist even if none are currently due.
  final int? primaryAnyDeckId;

  /// Optional display name if persisted in `app_settings`.
  final String? userName;

  int get totalPendingReviews => overdueCards + dueToday;

  int get remainingToday {
    final remaining = dailyGoal - reviewedToday;
    return remaining < 0 ? 0 : remaining;
  }

  double get dailyProgress {
    if (dailyGoal <= 0) return 0.0;
    return (reviewedToday / dailyGoal).clamp(0.0, 1.0);
  }

  int get dailyProgressPercent => (dailyProgress * 100).round();

  bool get hasDecks => totalDecks > 0;
  bool get hasDueReviews => totalPendingReviews > 0;
  bool get hasWeeklyActivity => weeklyActivity.any((d) => d.reviewCount > 0);
  bool get hasRecentActivity => recentActivity.isNotEmpty;
  bool get isDailyGoalComplete => dailyGoal > 0 && reviewedToday >= dailyGoal;
}

/// Returns a local midnight [DateTime] for [date].
DateTime normalizeLocalDay(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Computes a time-appropriate greeting label.
String dashboardGreeting(DateTime now, {String? userName}) {
  final hour = now.toLocal().hour;
  final base = hour < 12
      ? 'Good morning'
      : hour < 17
      ? 'Good afternoon'
      : 'Good evening';
  final trimmed = userName?.trim();
  if (trimmed != null && trimmed.isNotEmpty) {
    return '$base, $trimmed';
  }
  return base;
}

/// Computes current and longest consecutive study streaks from actual review
/// timestamps.
///
/// A streak remains active if the user reviewed today OR yesterday (so an
/// evening streak isn't prematurely reset to 0 before today's session).
({int current, int longest, bool studiedToday}) computeStudyStreaks(
  Iterable<DateTime> reviewTimestamps, {
  DateTime? now,
}) {
  final today = normalizeLocalDay(now ?? DateTime.now());
  final uniqueDays = <DateTime>{
    for (final ts in reviewTimestamps) normalizeLocalDay(ts),
  };

  if (uniqueDays.isEmpty) {
    return (current: 0, longest: 0, studiedToday: false);
  }

  final studiedToday = uniqueDays.contains(today);

  // Longest consecutive streak across all unique study days.
  final sortedDays = uniqueDays.toList()..sort();
  var longest = 1;
  var run = 1;
  for (var i = 1; i < sortedDays.length; i++) {
    final prev = sortedDays[i - 1];
    final curr = sortedDays[i];
    final diffDays = curr.difference(prev).inDays;
    if (diffDays == 1) {
      run++;
      if (run > longest) longest = run;
    } else if (diffDays > 1) {
      run = 1;
    }
  }

  // Current streak counting backwards from today (or yesterday if not yet
  // studied today).
  var cursor = studiedToday ? today : today.subtract(const Duration(days: 1));
  var current = 0;
  while (uniqueDays.contains(cursor)) {
    current++;
    cursor = cursor.subtract(const Duration(days: 1));
  }

  return (current: current, longest: longest, studiedToday: studiedToday);
}

/// Builds the 7-day weekly activity series ending at [now]'s local calendar
/// day, ordered oldest -> newest.
List<DailyReviewActivity> buildWeeklyActivitySeries(
  Map<DateTime, DailyReviewActivity> byDay, {
  DateTime? now,
}) {
  final today = normalizeLocalDay(now ?? DateTime.now());
  return List<DailyReviewActivity>.generate(7, (index) {
    final day = today.subtract(Duration(days: 6 - index));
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

/// Aggregates a list of `(reviewedAt, rating)` review events into a map keyed
/// by local calendar day.
Map<DateTime, DailyReviewActivity> aggregateReviewsByDay(
  Iterable<({DateTime reviewedAt, int rating})> reviews, {
  DateTime? now,
}) {
  final today = normalizeLocalDay(now ?? DateTime.now());
  final counters = <DateTime, _DayCounter>{};

  for (final review in reviews) {
    final day = normalizeLocalDay(review.reviewedAt);
    final counter = counters.putIfAbsent(day, _DayCounter.new);
    counter.total++;
    switch (review.rating) {
      case 1:
        counter.again++;
      case 2:
        counter.hard++;
      case 3:
        counter.good++;
      case 4:
        counter.easy++;
    }
  }

  return {
    for (final entry in counters.entries)
      entry.key: DailyReviewActivity(
        date: entry.key,
        reviewCount: entry.value.total,
        againCount: entry.value.again,
        hardCount: entry.value.hard,
        goodCount: entry.value.good,
        easyCount: entry.value.easy,
        isToday: entry.key == today,
      ),
  };
}

class _DayCounter {
  int total = 0;
  int again = 0;
  int hard = 0;
  int good = 0;
  int easy = 0;
}
