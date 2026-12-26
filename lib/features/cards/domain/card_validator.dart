/// Domain validation and normalization rules for FlashFlow flashcards.
abstract final class CardValidator {
  /// Trims leading and trailing whitespace from card front/back content.
  static String normalizeContent(String value) => value.trim();

  /// Validates flashcard front content and returns a user-facing error
  /// message, or `null` when valid.
  static String? validateFront(String? value) {
    final trimmed = normalizeContent(value ?? '');
    if (trimmed.isEmpty) {
      return 'Please enter front content.';
    }
    return null;
  }

  /// Validates flashcard back content and returns a user-facing error
  /// message, or `null` when valid.
  static String? validateBack(String? value) {
    final trimmed = normalizeContent(value ?? '');
    if (trimmed.isEmpty) {
      return 'Please enter back content.';
    }
    return null;
  }
}
