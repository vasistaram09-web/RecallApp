import 'package:drift/drift.dart';

/// Key-value store for persistent application settings.
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get key => text().unique().check(
    // ignore: recursive_getters
    key.trim().length.isBiggerThanValue(0),
  )();

  TextColumn get value => text()();
}
