import 'card_state.dart';
import 'study_card.dart';

/// Contract for persisting and querying flashcards.
abstract interface class CardRepository {
  Future<StudyCard> createCard({
    required int deckId,
    required String question,
    required String answer,
    DateTime? dueDate,
    double stability = 0.0,
    double difficulty = 0.0,
    int reps = 0,
    int lapses = 0,
    CardState state = CardState.newCard,
  });

  Future<List<StudyCard>> getCardsByDeck(int deckId);

  Stream<List<StudyCard>> watchCardsByDeck(int deckId);

  Future<StudyCard?> getCardById(int id);

  Stream<StudyCard?> watchCardById(int id);

  Future<StudyCard> updateCard(StudyCard card);

  /// Updates only a card's front/back content and `updatedAt` timestamp,
  /// preserving all FSRS scheduling fields and review metadata.
  Future<StudyCard> updateCardContent({
    required int id,
    required String question,
    required String answer,
  });

  Future<bool> deleteCard(int id);

  Future<List<StudyCard>> getDueCards({
    DateTime? asOf,
    int? deckId,
    int? limit,
  });

  Stream<List<StudyCard>> watchDueCards({
    DateTime? asOf,
    int? deckId,
    int? limit,
  });
}
