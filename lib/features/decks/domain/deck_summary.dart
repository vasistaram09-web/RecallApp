import 'deck.dart';

/// Pairs a [Deck] with real card and review metrics computed from SQLite.
class DeckSummary {
  const DeckSummary({
    required this.deck,
    this.totalCards = 0,
    this.dueCards = 0,
    this.newCards = 0,
    this.reviewCount = 0,
    this.lastStudiedAt,
  });

  final Deck deck;
  final int totalCards;
  final int dueCards;
  final int newCards;
  final int reviewCount;
  final DateTime? lastStudiedAt;

  /// Filters decks by case-insensitive substring match against [Deck.name]
  /// and [Deck.description] without modifying stored data.
  static List<DeckSummary> filterByQuery(
    List<DeckSummary> items,
    String query,
  ) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return items;
    return items
        .where(
          (item) =>
              item.deck.name.toLowerCase().contains(normalized) ||
              item.deck.description.toLowerCase().contains(normalized),
        )
        .toList(growable: false);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeckSummary &&
        other.deck == deck &&
        other.totalCards == totalCards &&
        other.dueCards == dueCards &&
        other.newCards == newCards &&
        other.reviewCount == reviewCount &&
        other.lastStudiedAt == lastStudiedAt;
  }

  @override
  int get hashCode => Object.hash(
    deck,
    totalCards,
    dueCards,
    newCards,
    reviewCount,
    lastStudiedAt,
  );
}
