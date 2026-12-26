/// Core application constants and brand metadata for FlashFlow.
abstract final class AppConstants {
  static const String appName = 'FlashFlow';
  static const String tagline = 'Remember More. Forget Less.';
  static const String appVersion = '1.0.0';

  /// Default FSRS desired retention rate (90%).
  static const double defaultDesiredRetention = 0.90;

  /// Default daily review goal for the Today dashboard.
  static const int defaultDailyReviewGoal = 20;

  /// Minimum touch target height per Material/Android accessibility guidelines.
  static const double minTouchTarget = 48.0;
}
