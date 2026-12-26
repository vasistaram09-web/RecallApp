/// Lifecycle state of a flashcard, persisted as its integer [value].
///
/// Mirrors the states needed by FSRS scheduling in Module 3 without
/// coupling the database schema directly to an external scheduling package.
enum CardState {
  newCard(0),
  learning(1),
  review(2),
  relearning(3);

  const CardState(this.value);

  final int value;

  static CardState fromValue(int value) {
    return switch (value) {
      0 => CardState.newCard,
      1 => CardState.learning,
      2 => CardState.review,
      3 => CardState.relearning,
      _ => throw ArgumentError.value(value, 'value', 'Unknown CardState value'),
    };
  }
}
