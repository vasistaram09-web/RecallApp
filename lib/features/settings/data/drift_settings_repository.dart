import '../../../core/database/daos/app_settings_dao.dart';
import '../../../core/database/database_exception.dart';
import '../domain/app_setting.dart';
import '../domain/settings_repository.dart';
import 'setting_mapper.dart';

/// Drift SQLite implementation of [SettingsRepository].
class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._dao);

  final AppSettingsDao _dao;

  @override
  Future<AppSetting> saveSetting({
    required String key,
    required String value,
  }) {
    final trimmedKey = key.trim();
    if (trimmedKey.isEmpty) {
      throw const DatabaseOperationException('Setting key cannot be empty.');
    }

    return runDatabaseOperation(
      'Failed to save setting "$trimmedKey".',
      () async {
        await _dao.upsertSetting(key: trimmedKey, value: value);
        final saved = await _dao.getSettingByKey(trimmedKey);
        if (saved == null) {
          throw DatabaseOperationException(
            'Saved setting "$trimmedKey" could not be reloaded.',
          );
        }
        return saved.toDomain();
      },
    );
  }

  @override
  Future<String?> readSetting(String key) {
    final trimmedKey = key.trim();
    return runDatabaseOperation(
      'Failed to read setting "$trimmedKey".',
      () async {
        final row = await _dao.getSettingByKey(trimmedKey);
        return row?.value;
      },
    );
  }

  @override
  Stream<String?> watchSetting(String key) {
    return _dao.watchSettingByKey(key.trim()).map((row) => row?.value);
  }

  @override
  Future<AppSetting> updateSetting({
    required String key,
    required String value,
  }) {
    final trimmedKey = key.trim();
    if (trimmedKey.isEmpty) {
      throw const DatabaseOperationException('Setting key cannot be empty.');
    }

    return runDatabaseOperation(
      'Failed to update setting "$trimmedKey".',
      () async {
        final updatedRows = await _dao.updateSettingValue(
          key: trimmedKey,
          value: value,
        );
        if (updatedRows == 0) {
          throw DatabaseOperationException(
            'Setting "$trimmedKey" was not found.',
          );
        }
        final reloaded = await _dao.getSettingByKey(trimmedKey);
        if (reloaded == null) {
          throw DatabaseOperationException(
            'Updated setting "$trimmedKey" could not be reloaded.',
          );
        }
        return reloaded.toDomain();
      },
    );
  }
}
