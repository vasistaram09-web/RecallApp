import 'package:drift/drift.dart';

/// Builds FlashFlow's versioned [MigrationStrategy].
///
/// Always enables SQLite foreign-key enforcement in [beforeOpen] so
/// `ON DELETE CASCADE` and referential integrity rules are active on every
/// connection (including in-memory test databases).
MigrationStrategy buildFlashFlowMigrationStrategy(GeneratedDatabase db) {
  return MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Schema v1 is the initial release. Future migrations should be added
      // sequentially using `if (from < N) { ... }`.
      if (from < 1) {
        await m.createAll();
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await db.customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
