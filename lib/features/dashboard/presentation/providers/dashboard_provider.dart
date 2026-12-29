import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/database_provider.dart';
import '../../data/dashboard_repository_impl.dart';
import '../../domain/dashboard_repository.dart';
import '../../domain/dashboard_statistics.dart';

/// Provides the Drift-backed [DashboardRepository].
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DashboardRepositoryImpl(db);
});

/// Reactive stream of live [DashboardStatistics] automatically refreshed when
/// decks, cards, review logs, or user display name change in SQLite.
final dashboardStatisticsProvider = StreamProvider<DashboardStatistics>((ref) {
  return ref
      .watch(dashboardRepositoryProvider)
      .watchDashboardStatistics(dailyGoal: AppConstants.defaultDailyReviewGoal);
});
