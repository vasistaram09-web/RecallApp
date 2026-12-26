import 'card_state.dart';
import 'study_card.dart';

/// Filter options for browsing flashcards by learning state.
///
/// [learning] matches both [CardState.learning] and [CardState.relearning]
/// so cards currently being relearned remain discoverable under Learning.
enum CardStateFilter {
  all('All'),
  newCard('New'),
  learning('Learning'),
  review('Review');

  const CardStateFilter(this.label);

  final String label;

  bool matches(CardState state) {
    return switch (this) {
      CardStateFilter.all => true,
      CardStateFilter.newCard => state == CardState.newCard,
      CardStateFilter.learning =>
        state == CardState.learning || state == CardState.relearning,
      CardStateFilter.review => state == CardState.review,
    };
  }
}

/// Filters [cards] by case-insensitive substring match against front
/// ([StudyCard.question]) or back ([StudyCard.answer]) content, combined
/// with [stateFilter].
List<StudyCard> filterStudyCards(
  List<StudyCard> cards, {
  String query = '',
  CardStateFilter stateFilter = CardStateFilter.all,
}) {
  final normalizedQuery = query.trim().toLowerCase();

  return cards
      .where((card) {
        if (!stateFilter.matches(card.state)) {
          return false;
        }
        if (normalizedQuery.isEmpty) {
          return true;
        }
        return card.question.toLowerCase().contains(normalizedQuery) ||
            card.answer.toLowerCase().contains(normalizedQuery);
      })
      .toList(growable: false);
}
