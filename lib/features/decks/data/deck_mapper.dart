import '../../../core/database/app_database.dart';
import '../../../core/database/daos/decks_dao.dart';
import '../domain/deck.dart';
import '../domain/deck_summary.dart';

extension DeckRowMapper on DeckRow {
  Deck toDomain() {
    return Deck(
      id: id,
      name: name,
      description: description,
      color: color,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension DeckWithStatsRowMapper on DeckWithStatsRow {
  DeckSummary toDomain() {
    return DeckSummary(
      deck: deck.toDomain(),
      totalCards: totalCards,
      dueCards: dueCards,
      newCards: newCards,
      reviewCount: reviewCount,
      lastStudiedAt: lastStudiedAt,
    );
  }
}
