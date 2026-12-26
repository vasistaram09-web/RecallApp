import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/decks_table.dart';

part 'decks_dao.g.dart';

/// Low-level Drift data access object for the `Decks` table.
@DriftAccessor(tables: [Decks])
class DecksDao extends DatabaseAccessor<AppDatabase> with _$DecksDaoMixin {
  DecksDao(super.attachedDatabase);

  Future<int> insertDeck(DecksCompanion entry) {
    return into(decks).insert(entry);
  }

  Future<List<DeckRow>> getAllDecks() {
    return (select(decks)..orderBy([
          (t) => OrderingTerm.desc(t.updatedAt),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .get();
  }

  Stream<List<DeckRow>> watchAllDecks() {
    return (select(decks)..orderBy([
          (t) => OrderingTerm.desc(t.updatedAt),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .watch();
  }

  Future<DeckRow?> getDeckById(int id) {
    return (select(decks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> updateDeckRow(int id, DecksCompanion entry) {
    return (update(decks)..where((t) => t.id.equals(id))).write(entry);
  }

  Future<int> deleteDeckById(int id) {
    return (delete(decks)..where((t) => t.id.equals(id))).go();
  }
}
