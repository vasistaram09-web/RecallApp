import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../domain/card_repository.dart';
import '../domain/study_card.dart';
import 'drift_card_repository.dart';

/// Provides the Drift-backed [CardRepository].
final cardRepositoryProvider = Provider<CardRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftCardRepository(db.cardsDao);
});

/// Reactive stream of cards belonging to a specific deck.
final cardsByDeckStreamProvider =
    StreamProvider.family<List<StudyCard>, int>((ref, deckId) {
      return ref.watch(cardRepositoryProvider).watchCardsByDeck(deckId);
    });

/// Reactive stream of currently due cards across all decks.
final dueCardsStreamProvider = StreamProvider<List<StudyCard>>((ref) {
  return ref.watch(cardRepositoryProvider).watchDueCards();
});
