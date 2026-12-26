import 'app_setting.dart';

/// Contract for persisting key-value application settings.
abstract interface class SettingsRepository {
  /// Inserts a new setting or updates the existing row with the same [key].
  Future<AppSetting> saveSetting({required String key, required String value});

  /// Returns the raw value for [key], or `null` if it has not been saved yet.
  Future<String?> readSetting(String key);

  /// Emits updates to the value for [key].
  Stream<String?> watchSetting(String key);

  /// Updates an existing setting for [key]. Throws if [key] does not exist.
  Future<AppSetting> updateSetting({
    required String key,
    required String value,
  });
}
