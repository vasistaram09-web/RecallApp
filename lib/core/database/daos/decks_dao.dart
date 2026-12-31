import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/decks_table.dart';

part 'decks_dao.g.dart';

/// Aggregated row combining a [DeckRow] with live card and review metrics
/// computed inside SQLite.
class DeckWithStatsRow {
  const DeckWithStatsRow({
    required this.deck,
    required this.totalCards,
    required this.dueCards,
    required this.newCards,
    required this.reviewCount,
    required this.lastStudiedAt,
  });

  final DeckRow deck;
  final int totalCards;
  final int dueCards;
  final int newCards;
  final int reviewCount;
  final DateTime? lastStudiedAt;
}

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

  Stream<DeckRow?> watchDeckById(int id) {
    return (select(decks)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<int> updateDeckRow(int id, DecksCompanion entry) {
    return (update(decks)..where((t) => t.id.equals(id))).write(entry);
  }

  Future<int> deleteDeckById(int id) {
    return (delete(decks)..where((t) => t.id.equals(id))).go();
  }

  /// Watches all decks along with real aggregated card counts and review
  /// metrics computed in a single SQLite query.
  Stream<List<DeckWithStatsRow>> watchDecksWithStats({required DateTime asOf}) {
    final query = customSelect(
      '''
      SELECT
        d.id,
        d.name,
        d.description,
        d.color,
        d.created_at,
        d.updated_at,
        COALESCE(cs.total_cards, 0) AS total_cards,
        COALESCE(cs.due_cards, 0) AS due_cards,
        COALESCE(cs.new_cards, 0) AS new_cards,
        COALESCE(rs.review_count, 0) AS review_count,
        rs.last_studied_at AS last_studied_at
      FROM decks d
      LEFT JOIN (
        SELECT
          deck_id,
          COUNT(*) AS total_cards,
          SUM(CASE WHEN due_date <= ?1 THEN 1 ELSE 0 END) AS due_cards,
          SUM(CASE WHEN state = 0 THEN 1 ELSE 0 END) AS new_cards
        FROM cards
        GROUP BY deck_id
      ) cs ON cs.deck_id = d.id
      LEFT JOIN (
        SELECT
          c.deck_id AS deck_id,
          COUNT(rl.id) AS review_count,
          MAX(rl.reviewed_at) AS last_studied_at
        FROM review_logs rl
        INNER JOIN cards c ON c.id = rl.card_id
        GROUP BY c.deck_id
      ) rs ON rs.deck_id = d.id
      ORDER BY d.updated_at DESC, d.id ASC
      ''',
      variables: [Variable.withDateTime(asOf)],
      readsFrom: {
        attachedDatabase.decks,
        attachedDatabase.cards,
        attachedDatabase.reviewLogs,
      },
    );

    return query.watch().map(
      (rows) => rows.map(_mapDeckWithStatsRow).toList(growable: false),
    );
  }

  /// Watches a single deck along with its live card and review metrics.
  Stream<DeckWithStatsRow?> watchDeckWithStatsById(
    int deckId, {
    required DateTime asOf,
  }) {
    final query = customSelect(
      '''
      SELECT
        d.id,
        d.name,
        d.description,
        d.color,
        d.created_at,
        d.updated_at,
        COALESCE(cs.total_cards, 0) AS total_cards,
        COALESCE(cs.due_cards, 0) AS due_cards,
        COALESCE(cs.new_cards, 0) AS new_cards,
        COALESCE(rs.review_count, 0) AS review_count,
        rs.last_studied_at AS last_studied_at
      FROM decks d
      LEFT JOIN (
        SELECT
          deck_id,
          COUNT(*) AS total_cards,
          SUM(CASE WHEN due_date <= ?1 THEN 1 ELSE 0 END) AS due_cards,
          SUM(CASE WHEN state = 0 THEN 1 ELSE 0 END) AS new_cards
        FROM cards
        WHERE deck_id = ?2
        GROUP BY deck_id
      ) cs ON cs.deck_id = d.id
      LEFT JOIN (
        SELECT
          c.deck_id AS deck_id,
          COUNT(rl.id) AS review_count,
          MAX(rl.reviewed_at) AS last_studied_at
        FROM review_logs rl
        INNER JOIN cards c ON c.id = rl.card_id
        WHERE c.deck_id = ?2
        GROUP BY c.deck_id
      ) rs ON rs.deck_id = d.id
      WHERE d.id = ?2
      ''',
      variables: [
        Variable.withDateTime(asOf),
        Variable.withInt(deckId),
      ],
      readsFrom: {
        attachedDatabase.decks,
        attachedDatabase.cards,
        attachedDatabase.reviewLogs,
      },
    );

    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _mapDeckWithStatsRow(row),
    );
  }

  DeckWithStatsRow _mapDeckWithStatsRow(QueryRow row) {
    final typeMapping = attachedDatabase.typeMapping;
    final deck = DeckRow(
      id: typeMapping.read(DriftSqlType.int, row.data['id'])!,
      name: typeMapping.read(DriftSqlType.string, row.data['name'])!,
      description: typeMapping.read(
        DriftSqlType.string,
        row.data['description'],
      )!,
      color: typeMapping.read(DriftSqlType.int, row.data['color'])!,
      createdAt: typeMapping.read(
        DriftSqlType.dateTime,
        row.data['created_at'],
      )!,
      updatedAt: typeMapping.read(
        DriftSqlType.dateTime,
        row.data['updated_at'],
      )!,
    );

    final rawLastStudied = row.data['last_studied_at'];
    final lastStudiedAt = rawLastStudied == null
        ? null
        : typeMapping.read(DriftSqlType.dateTime, rawLastStudied);

    return DeckWithStatsRow(
      deck: deck,
      totalCards: row.read<int>('total_cards'),
      dueCards: row.read<int>('due_cards'),
      newCards: row.read<int>('new_cards'),
      reviewCount: row.read<int>('review_count'),
      lastStudiedAt: lastStudiedAt,
    );
  }

  /// Watches per-deck analytics aggregates in a single SQLite query without
  /// loading flashcard question/answer content.
  Stream<
    List<
      ({
        int deckId,
        String name,
        int color,
        int totalCards,
        int dueCards,
        int reviewStateCards,
        int cardsWithLapses,
        int totalReviews,
      })
    >
  >
  watchDeckAnalytics({required DateTime asOf}) {
    final query = customSelect(
      '''
      SELECT
        d.id AS deck_id,
        d.name AS name,
        d.color AS color,
        COALESCE(cs.total_cards, 0) AS total_cards,
        COALESCE(cs.due_cards, 0) AS due_cards,
        COALESCE(cs.review_state_cards, 0) AS review_state_cards,
        COALESCE(cs.cards_with_lapses, 0) AS cards_with_lapses,
        COALESCE(rs.total_reviews, 0) AS total_reviews
      FROM decks d
      LEFT JOIN (
        SELECT
          deck_id,
          COUNT(*) AS total_cards,
          SUM(CASE WHEN due_date <= ?1 THEN 1 ELSE 0 END) AS due_cards,
          SUM(CASE WHEN state = 2 THEN 1 ELSE 0 END) AS review_state_cards,
          SUM(CASE WHEN lapses > 0 THEN 1 ELSE 0 END) AS cards_with_lapses
        FROM cards
        GROUP BY deck_id
      ) cs ON cs.deck_id = d.id
      LEFT JOIN (
        SELECT
          c.deck_id AS deck_id,
          COUNT(rl.id) AS total_reviews
        FROM review_logs rl
        INNER JOIN cards c ON c.id = rl.card_id
        GROUP BY c.deck_id
      ) rs ON rs.deck_id = d.id
      ORDER BY due_cards DESC, total_reviews DESC, d.name ASC
      ''',
      variables: [Variable.withDateTime(asOf)],
      readsFrom: {
        attachedDatabase.decks,
        attachedDatabase.cards,
        attachedDatabase.reviewLogs,
      },
    );

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => (
              deckId: row.read<int>('deck_id'),
              name: row.read<String>('name'),
              color: row.read<int>('color'),
              totalCards: row.read<int>('total_cards'),
              dueCards: row.read<int>('due_cards'),
              reviewStateCards: row.read<int>('review_state_cards'),
              cardsWithLapses: row.read<int>('cards_with_lapses'),
              totalReviews: row.read<int>('total_reviews'),
            ),
          )
          .toList(growable: false),
    );
  }
}
