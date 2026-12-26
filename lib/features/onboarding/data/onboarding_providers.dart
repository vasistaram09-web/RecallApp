import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/data/settings_providers.dart';
import '../domain/onboarding_state.dart';

/// Manages onboarding completion state backed by Module 2's
/// [SettingsRepository] (`onboarding_completed` & `onboarding_version`).
class OnboardingController extends AsyncNotifier<OnboardingStatus> {
  @override
  Future<OnboardingStatus> build() async {
    final settings = ref.watch(settingsRepositoryProvider);
    final completedRaw = await settings.readSetting(OnboardingKeys.completed);
    final versionRaw = await settings.readSetting(OnboardingKeys.version);

    final completed = completedRaw?.toLowerCase() == 'true';
    final version = int.tryParse(versionRaw ?? '') ?? 0;

    return OnboardingStatus(completed: completed, version: version);
  }

  /// Marks the current onboarding version as completed and persists both keys.
  Future<void> completeOnboarding() async {
    final settings = ref.read(settingsRepositoryProvider);
    await settings.saveSetting(
      key: OnboardingKeys.completed,
      value: 'true',
    );
    await settings.saveSetting(
      key: OnboardingKeys.version,
      value: OnboardingKeys.currentVersion.toString(),
    );

    state = const AsyncData(
      OnboardingStatus(
        completed: true,
        version: OnboardingKeys.currentVersion,
      ),
    );
  }

  /// Safely resets onboarding flags for development/testing without affecting
  /// decks, cards, or review logs.
  Future<void> resetOnboarding() async {
    final settings = ref.read(settingsRepositoryProvider);
    await settings.saveSetting(
      key: OnboardingKeys.completed,
      value: 'false',
    );
    await settings.saveSetting(
      key: OnboardingKeys.version,
      value: '0',
    );

    state = const AsyncData(OnboardingStatus.initial);
  }

  /// Retries reading onboarding state after a transient error.
  Future<void> retry() async {
    state = const AsyncLoading();
    ref.invalidateSelf();
  }
}

final onboardingControllerProvider =
    AsyncNotifierProvider<OnboardingController, OnboardingStatus>(
      OnboardingController.new,
    );
