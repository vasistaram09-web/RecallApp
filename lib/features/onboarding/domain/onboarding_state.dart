/// Persistence keys and versioning constants for the onboarding flow.
abstract final class OnboardingKeys {
  static const String completed = 'onboarding_completed';
  static const String version = 'onboarding_version';

  /// Bump when onboarding content changes enough to re-present it.
  static const int currentVersion = 1;
}

/// Persisted onboarding completion status read from `SettingsRepository`.
class OnboardingStatus {
  const OnboardingStatus({
    required this.completed,
    required this.version,
  });

  /// Whether the user has completed onboarding.
  final bool completed;

  /// Version of onboarding that was last completed (`0` if never completed).
  final int version;

  /// True only when onboarding is marked complete for at least the current
  /// [OnboardingKeys.currentVersion].
  bool get shouldSkipOnboarding =>
      completed && version >= OnboardingKeys.currentVersion;

  static const OnboardingStatus initial = OnboardingStatus(
    completed: false,
    version: 0,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OnboardingStatus &&
        other.completed == completed &&
        other.version == version;
  }

  @override
  int get hashCode => Object.hash(completed, version);
}
