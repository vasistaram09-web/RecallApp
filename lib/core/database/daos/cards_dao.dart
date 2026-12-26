import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/cards_table.dart';

part 'cards_dao.g.dart';

/// Low-level Drift data access object for the `Cards` table.
@DriftAccessor(tables: [Cards])
class CardsDao extends DatabaseAccessor<AppDatabase> with _$CardsDaoMixin {
  CardsDao(super.attachedDatabase);

  Future<int> insertCard(CardsCompanion entry) {
    return into(cards).insert(entry);
  }

  Future<List<CardRow>> getCardsByDeck(int deckId) {
    return (select(cards)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.dueDate),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Stream<List<CardRow>> watchCardsByDeck(int deckId) {
    return (select(cards)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.dueDate),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<CardRow?> getCardById(int id) {
    return (select(cards)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Stream<CardRow?> watchCardById(int id) {
    return (select(cards)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<int> updateCardRow(int id, CardsCompanion entry) {
    return (update(cards)..where((t) => t.id.equals(id))).write(entry);
  }

  Future<int> deleteCardById(int id) {
    return (delete(cards)..where((t) => t.id.equals(id))).go();
  }

  /// Returns all cards whose `dueDate` is at or before [asOf], optionally
  /// scoped to a single [deckId] and capped at [limit].
  Future<List<CardRow>> getDueCards({
    required DateTime asOf,
    int? deckId,
    int? limit,
  }) {
    final query = select(cards)
      ..where((t) {
        final dueCondition = t.dueDate.isSmallerOrEqualValue(asOf);
        if (deckId == null) return dueCondition;
        return dueCondition & t.deckId.equals(deckId);
      })
      ..orderBy([
        (t) => OrderingTerm.asc(t.dueDate),
        (t) => OrderingTerm.asc(t.id),
      ]);

    if (limit != null) {
      query.limit(limit);
    }

    return query.get();
  }

  Stream<List<CardRow>> watchDueCards({
    required DateTime asOf,
    int? deckId,
    int? limit,
  }) {
    final query = select(cards)
      ..where((t) {
        final dueCondition = t.dueDate.isSmallerOrEqualValue(asOf);
        if (deckId == null) return dueCondition;
        return dueCondition & t.deckId.equals(deckId);
      })
      ..orderBy([
        (t) => OrderingTerm.asc(t.dueDate),
        (t) => OrderingTerm.asc(t.id),
      ]);

    if (limit != null) {
      query.limit(limit);
    }

    return query.watch();
  }
}
