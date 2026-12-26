import 'deck.dart';
import 'deck_summary.dart';

/// Contract for persisting and querying flashcard decks.
abstract interface class DeckRepository {
  Future<Deck> createDeck({
    required String name,
    String description = '',
    int color = 0xFF17B8A6,
  });

  Future<List<Deck>> getAllDecks();

  Stream<List<Deck>> watchAllDecks();

  Stream<List<DeckSummary>> watchDecksWithStats({DateTime? asOf});

  Future<Deck?> getDeckById(int id);

  Stream<DeckSummary?> watchDeckSummaryById(int id, {DateTime? asOf});

  Future<Deck> updateDeck(Deck deck);

  Future<bool> deleteDeck(int id);
}
