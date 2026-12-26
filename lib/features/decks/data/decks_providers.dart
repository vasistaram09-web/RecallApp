import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../domain/deck.dart';
import '../domain/deck_repository.dart';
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
