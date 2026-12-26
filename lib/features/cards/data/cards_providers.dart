import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../domain/card_filter.dart';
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

/// Reactive stream of a single flashcard by ID.
final cardByIdStreamProvider = StreamProvider.family<StudyCard?, int>((
  ref,
  cardId,
) {
  return ref.watch(cardRepositoryProvider).watchCardById(cardId);
});

/// Reactive stream of currently due cards across all decks.
final dueCardsStreamProvider = StreamProvider<List<StudyCard>>((ref) {
  return ref.watch(cardRepositoryProvider).watchDueCards();
});

/// Holds the active live search query for a deck's flashcard list.
class CardSearchQueryNotifier extends Notifier<String> {
  CardSearchQueryNotifier(this.deckId);

  final int deckId;

  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

final cardSearchQueryProvider =
    NotifierProvider.autoDispose.family<CardSearchQueryNotifier, String, int>(
      CardSearchQueryNotifier.new,
    );

/// Holds the active learning-state filter for a deck's flashcard list.
class CardStateFilterNotifier extends Notifier<CardStateFilter> {
  CardStateFilterNotifier(this.deckId);

  final int deckId;

  @override
  CardStateFilter build() => CardStateFilter.all;

  void setFilter(CardStateFilter filter) => state = filter;

  void reset() => state = CardStateFilter.all;
}

final cardStateFilterProvider =
    NotifierProvider.autoDispose
        .family<CardStateFilterNotifier, CardStateFilter, int>(
          CardStateFilterNotifier.new,
        );

/// Computes filtered flashcards reactively from [cardsByDeckStreamProvider],
/// [cardSearchQueryProvider], and [cardStateFilterProvider].
final filteredCardsByDeckProvider =
    Provider.autoDispose.family<AsyncValue<List<StudyCard>>, int>((
      ref,
      deckId,
    ) {
      final cardsAsync = ref.watch(cardsByDeckStreamProvider(deckId));
      final query = ref.watch(cardSearchQueryProvider(deckId));
      final stateFilter = ref.watch(cardStateFilterProvider(deckId));
      return cardsAsync.whenData(
        (items) => filterStudyCards(
          items,
          query: query,
          stateFilter: stateFilter,
        ),
      );
    });

/// Coordinates flashcard write mutations outside widget build trees.
class CardActionsController {
  CardActionsController(this._repository);

  final CardRepository _repository;

  Future<StudyCard> createCard({
    required int deckId,
    required String front,
    required String back,
  }) {
    return _repository.createCard(
      deckId: deckId,
      question: front,
      answer: back,
    );
  }

  /// Updates only the front/back content of an existing flashcard so its
  /// FSRS scheduling metadata and review history remain untouched.
  Future<StudyCard> updateCardContent({
    required int id,
    required String front,
    required String back,
  }) {
    return _repository.updateCardContent(
      id: id,
      question: front,
      answer: back,
    );
  }

  Future<bool> deleteCard(int id) {
    return _repository.deleteCard(id);
  }
}

final cardActionsProvider = Provider<CardActionsController>((ref) {
  return CardActionsController(ref.watch(cardRepositoryProvider));
});
