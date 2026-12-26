import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../domain/deck.dart';
import '../domain/deck_repository.dart';
import '../domain/deck_summary.dart';
import 'drift_deck_repository.dart';

/// Provides the Drift-backed [DeckRepository].
final deckRepositoryProvider = Provider<DeckRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftDeckRepository(db.decksDao);
});

/// Reactive stream of all decks stored locally.
final decksStreamProvider = StreamProvider<List<Deck>>((ref) {
  return ref.watch(deckRepositoryProvider).watchAllDecks();
});

/// Reactive stream of all decks paired with live card and review metrics.
final decksWithStatsStreamProvider = StreamProvider<List<DeckSummary>>((ref) {
  return ref.watch(deckRepositoryProvider).watchDecksWithStats();
});

/// Reactive stream of a single deck paired with live card and review metrics.
final deckSummaryStreamProvider = StreamProvider.family<DeckSummary?, int>((
  ref,
  deckId,
) {
  return ref.watch(deckRepositoryProvider).watchDeckSummaryById(deckId);
});

/// Holds the active live search query for the My Decks screen.
class DeckSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

final deckSearchQueryProvider =
    NotifierProvider<DeckSearchQueryNotifier, String>(
      DeckSearchQueryNotifier.new,
    );

/// Computes filtered decks reactively from [decksWithStatsStreamProvider] and
/// [deckSearchQueryProvider] without modifying stored data.
final filteredDecksProvider = Provider<AsyncValue<List<DeckSummary>>>((ref) {
  final decksAsync = ref.watch(decksWithStatsStreamProvider);
  final query = ref.watch(deckSearchQueryProvider);
  return decksAsync.whenData(
    (items) => DeckSummary.filterByQuery(items, query),
  );
});

/// Coordinates deck write mutations outside widget build trees.
class DeckActionsController {
  DeckActionsController(this._repository);

  final DeckRepository _repository;

  Future<Deck> createDeck({
    required String name,
    String description = '',
    int color = 0xFF17B8A6,
  }) {
    return _repository.createDeck(
      name: name,
      description: description,
      color: color,
    );
  }

  Future<Deck> updateDeck(Deck deck) {
    return _repository.updateDeck(deck);
  }

  Future<bool> deleteDeck(int id) {
    return _repository.deleteDeck(id);
  }
}

final deckActionsProvider = Provider<DeckActionsController>((ref) {
  return DeckActionsController(ref.watch(deckRepositoryProvider));
});
