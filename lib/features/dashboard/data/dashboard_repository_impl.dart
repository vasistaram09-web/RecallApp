import 'dart:async';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/decks_dao.dart';
import '../domain/dashboard_repository.dart';
import '../domain/dashboard_statistics.dart';

/// Persistence key for an optional user display name in `app_settings`.
const String kUserDisplayNameSettingKey = 'user_display_name';

/// Drift-backed implementation of [DashboardRepository] using efficient
/// aggregate SQLite queries without loading flashcard content into memory.
class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<DashboardStatistics> watchDashboardStatistics({
    DateTime? now,
    int dailyGoal = AppConstants.defaultDailyReviewGoal,
  }) {
    final referenceNow = now ?? DateTime.now();
    final startOfToday = normalizeLocalDay(referenceNow);
    final endOfTomorrow = startOfToday
        .add(const Duration(days: 2))
        .subtract(const Duration(milliseconds: 1));

    final controller = StreamController<DashboardStatistics>();

    List<DeckWithStatsRow>? latestDecks;
    ({
      int totalCards,
      int overdueCards,
      int dueToday,
      int upcomingTomorrow,
      int newCards,
    })?
    latestCardCounts;
    List<({DateTime reviewedAt, int rating})>? latestReviewEvents;
    String? latestUserName;

    var hasDecks = false;
    var hasCardCounts = false;
    var hasReviews = false;

    void emitIfReady() {
      if (controller.isClosed) return;
      if (!hasDecks || !hasCardCounts || !hasReviews) return;

      final decks = latestDecks ?? const [];
      final cardCounts = latestCardCounts!;
      final reviewEvents = latestReviewEvents ?? const [];

      final byDay = aggregateReviewsByDay(reviewEvents, now: referenceNow);
      final todayActivity = byDay[startOfToday];
      final reviewedToday = todayActivity?.reviewCount ?? 0;
      final streaks = computeStudyStreaks(
        reviewEvents.map((e) => e.reviewedAt),
        now: referenceNow,
      );
      final weekly = buildWeeklyActivitySeries(byDay, now: referenceNow);
      final recentDays = byDay.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      final recent = recentDays.take(7).toList(growable: false);

      // Find the deck with the most due cards for one-tap Start Review.
      DeckWithStatsRow? bestDueDeck;
      for (final d in decks) {
        if (d.dueCards > 0) {
          if (bestDueDeck == null || d.dueCards > bestDueDeck.dueCards) {
            bestDueDeck = d;
          }
        }
      }

      controller.add(
        DashboardStatistics(
          totalDecks: decks.length,
          totalCards: cardCounts.totalCards,
          totalReviews: reviewEvents.length,
          reviewedToday: reviewedToday,
          dailyGoal: dailyGoal,
          overdueCards: cardCounts.overdueCards,
          dueToday: cardCounts.dueToday,
          upcomingTomorrow: cardCounts.upcomingTomorrow,
          newCards: cardCounts.newCards,
          currentStreak: streaks.current,
          longestStreak: streaks.longest,
          studiedToday: streaks.studiedToday,
          weeklyActivity: weekly,
          recentActivity: recent,
          primaryDueDeckId: bestDueDeck?.deck.id,
          primaryDueDeckName: bestDueDeck?.deck.name,
          primaryAnyDeckId: decks.isNotEmpty ? decks.first.deck.id : null,
          userName: latestUserName?.trim().isNotEmpty == true
              ? latestUserName!.trim()
              : null,
        ),
      );
    }

    final subscriptions = <StreamSubscription<Object?>>[];

    controller.onListen = () {
      subscriptions.add(
        _db.decksDao.watchDecksWithStats(asOf: referenceNow).listen((decks) {
          latestDecks = decks;
          hasDecks = true;
          emitIfReady();
        }, onError: controller.addError),
      );

      subscriptions.add(
        _db.cardsDao
            .watchCardOverviewCounts(
              startOfToday: startOfToday,
              now: referenceNow,
              endOfTomorrow: endOfTomorrow,
            )
            .listen((counts) {
              latestCardCounts = counts;
              hasCardCounts = true;
              emitIfReady();
            }, onError: controller.addError),
      );

      subscriptions.add(
        _db.reviewLogsDao.watchReviewEvents().listen((events) {
          latestReviewEvents = events;
          hasReviews = true;
          emitIfReady();
        }, onError: controller.addError),
      );

      subscriptions.add(
        _db.appSettingsDao
            .watchSettingByKey(kUserDisplayNameSettingKey)
            .listen(
              (row) {
                latestUserName = row?.value;
                emitIfReady();
              },
              onError: (_) {
                // Optional profile field should never break dashboard loading.
              },
            ),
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
