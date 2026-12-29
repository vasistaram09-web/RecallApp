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

  /// Watches aggregated due/overdue/upcoming/new card counts in a single
  /// SQLite query without loading card question/answer text into memory.
  Stream<
    ({
      int totalCards,
      int overdueCards,
      int dueToday,
      int upcomingTomorrow,
      int newCards,
    })
  >
  watchCardOverviewCounts({
    required DateTime startOfToday,
    required DateTime now,
    required DateTime endOfTomorrow,
  }) {
    final query = customSelect(
      '''
      SELECT
        COUNT(*) AS total_cards,
        COALESCE(SUM(CASE WHEN due_date < ?1 THEN 1 ELSE 0 END), 0) AS overdue_cards,
        COALESCE(SUM(CASE WHEN due_date >= ?1 AND due_date <= ?2 THEN 1 ELSE 0 END), 0) AS due_today,
        COALESCE(SUM(CASE WHEN due_date > ?2 AND due_date <= ?3 THEN 1 ELSE 0 END), 0) AS upcoming_tomorrow,
        COALESCE(SUM(CASE WHEN state = 0 THEN 1 ELSE 0 END), 0) AS new_cards
      FROM cards
      ''',
      variables: [
        Variable.withDateTime(startOfToday),
        Variable.withDateTime(now),
        Variable.withDateTime(endOfTomorrow),
      ],
      readsFrom: {attachedDatabase.cards},
    );

    return query.watchSingle().map(
      (row) => (
        totalCards: row.read<int>('total_cards'),
        overdueCards: row.read<int>('overdue_cards'),
        dueToday: row.read<int>('due_today'),
        upcomingTomorrow: row.read<int>('upcoming_tomorrow'),
        newCards: row.read<int>('new_cards'),
      ),
    );
  }
}
