import 'analytics_models.dart';

/// Contract for streaming raw SQLite analytics aggregates.
abstract interface class AnalyticsRepository {
  /// Watches raw review events, FSRS memory aggregates, upcoming due dates,
  /// and per-deck analytics from SQLite.
  Stream<AnalyticsRawData> watchAnalyticsRawData({DateTime? now});
}
