import '../../../core/database/app_database.dart';
import '../domain/deck.dart';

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
