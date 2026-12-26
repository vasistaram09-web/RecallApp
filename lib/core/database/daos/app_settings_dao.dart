import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_settings_table.dart';

part 'app_settings_dao.g.dart';

/// Low-level Drift data access object for the `AppSettings` table.
@DriftAccessor(tables: [AppSettings])
class AppSettingsDao extends DatabaseAccessor<AppDatabase>
    with _$AppSettingsDaoMixin {
  AppSettingsDao(super.attachedDatabase);

  Future<int> insertSetting(AppSettingsCompanion entry) {
    return into(appSettings).insert(entry);
  }

  /// Inserts a setting or updates its [value] when [key] already exists.
  Future<int> upsertSetting({required String key, required String value}) {
    return into(appSettings).insert(
      AppSettingsCompanion.insert(key: key, value: value),
      onConflict: DoUpdate(
        (_) => AppSettingsCompanion(value: Value(value)),
        target: [appSettings.key],
      ),
    );
  }

  Future<AppSettingRow?> getSettingByKey(String key) {
    return (select(appSettings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
  }

  Stream<AppSettingRow?> watchSettingByKey(String key) {
    return (select(appSettings)..where((t) => t.key.equals(key)))
        .watchSingleOrNull();
  }

  Future<List<AppSettingRow>> getAllSettings() {
    return (select(appSettings)..orderBy([(t) => OrderingTerm.asc(t.key)]))
        .get();
  }

  Future<int> updateSettingValue({
    required String key,
    required String value,
  }) {
    return (update(appSettings)..where((t) => t.key.equals(key))).write(
      AppSettingsCompanion(value: Value(value)),
    );
  }

  Future<int> deleteSettingByKey(String key) {
    return (delete(appSettings)..where((t) => t.key.equals(key))).go();
  }
}
