import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../domain/settings_repository.dart';
import 'drift_settings_repository.dart';

/// Provides the Drift-backed [SettingsRepository].
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftSettingsRepository(db.appSettingsDao);
});

/// Reactive stream for a specific persisted setting value by key.
final settingValueStreamProvider = StreamProvider.family<String?, String>((
  ref,
  key,
) {
  return ref.watch(settingsRepositoryProvider).watchSetting(key);
});
