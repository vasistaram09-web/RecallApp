import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../data/analytics_repository_impl.dart';
import '../../domain/analytics_models.dart';
import '../../domain/analytics_repository.dart';

/// Provides the Drift-backed [AnalyticsRepository].
final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return AnalyticsRepositoryImpl(db);
});

/// Holds the currently selected historical date range filter.
class AnalyticsPeriodNotifier extends Notifier<AnalyticsPeriod> {
  @override
  AnalyticsPeriod build() => AnalyticsPeriod.last7Days;

  void setPeriod(AnalyticsPeriod period) => state = period;
}

final analyticsPeriodProvider =
    NotifierProvider<AnalyticsPeriodNotifier, AnalyticsPeriod>(
      AnalyticsPeriodNotifier.new,
    );

/// Cached raw database stream. Switching [analyticsPeriodProvider] reuses
/// this stream without issuing duplicate SQLite queries.
final analyticsRawDataProvider = StreamProvider<AnalyticsRawData>((ref) {
  return ref.watch(analyticsRepositoryProvider).watchAnalyticsRawData();
});

/// Period-filtered [AnalyticsSnapshot] derived synchronously from
/// [analyticsRawDataProvider] and [analyticsPeriodProvider].
final analyticsSnapshotProvider = Provider<AsyncValue<AnalyticsSnapshot>>((
  ref,
) {
  final rawAsync = ref.watch(analyticsRawDataProvider);
  final period = ref.watch(analyticsPeriodProvider);
  return rawAsync.whenData((raw) => buildAnalyticsSnapshot(raw, period));
});
