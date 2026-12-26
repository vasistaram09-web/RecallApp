import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/daos.dart';
import 'migrations/migration_strategy.dart';
import 'tables/tables.dart';

part 'app_database.g.dart';

/// Current SQLite schema version for FlashFlow.
const int kFlashFlowSchemaVersion = 1;

/// Offline-first SQLite database for FlashFlow powered by Drift.
@DriftDatabase(
  tables: [Decks, Cards, ReviewLogs, AppSettings],
  daos: [DecksDao, CardsDao, ReviewLogsDao, AppSettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Creates an instance backed by a caller-supplied [QueryExecutor]
  /// (e.g. `NativeDatabase.memory()` in unit tests).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => kFlashFlowSchemaVersion;

  @override
  MigrationStrategy get migration => buildFlashFlowMigrationStrategy(this);

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'flashflow_db',
      native: const DriftNativeOptions(shareAcrossIsolates: true),
    );
  }
}
