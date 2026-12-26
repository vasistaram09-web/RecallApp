/// Determines which cards from a deck are loaded into a study session.
enum StudyMode {
  /// Only cards that are currently due or overdue.
  due('Due Cards'),

  /// Every card in the deck, preserving existing scheduling data until rated.
  all('All Cards');

  const StudyMode(this.label);

  final String label;

  static StudyMode fromQueryParam(String? value) {
    return switch (value?.trim().toLowerCase()) {
      'all' => StudyMode.all,
      _ => StudyMode.due,
    };
  }
}
