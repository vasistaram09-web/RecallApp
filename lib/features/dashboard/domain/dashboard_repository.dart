import 'dashboard_statistics.dart';

/// Contract for loading aggregated dashboard statistics from local storage.
abstract interface class DashboardRepository {
  /// Watches live dashboard statistics backed by SQLite decks, cards,
  /// review logs, and persisted settings.
  Stream<DashboardStatistics> watchDashboardStatistics({
    DateTime? now,
    int dailyGoal,
  });
}
