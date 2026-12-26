/// Domain validation and normalization rules for FlashFlow decks.
abstract final class DeckValidator {
  /// Maximum allowed length for a trimmed deck name.
  static const int maxNameLength = 50;

  /// Maximum allowed length for a trimmed deck description.
  static const int maxDescriptionLength = 200;

  /// Trims leading and trailing whitespace from a deck name.
  static String normalizeName(String value) => value.trim();

  /// Trims leading and trailing whitespace from a deck description.
  static String normalizeDescription(String value) => value.trim();

  /// Validates a deck name and returns a user-facing error message, or `null`
  /// when valid.
  static String? validateName(String? value) {
    final trimmed = normalizeName(value ?? '');
    if (trimmed.isEmpty) {
      return 'Please enter a deck name.';
    }
    if (trimmed.length > maxNameLength) {
      return 'Deck name must be $maxNameLength characters or fewer.';
    }
    return null;
  }

  /// Validates an optional deck description and returns a user-facing error
  /// message, or `null` when valid.
  static String? validateDescription(String? value) {
    final trimmed = normalizeDescription(value ?? '');
    if (trimmed.length > maxDescriptionLength) {
      return 'Description must be $maxDescriptionLength characters or fewer.';
    }
    return null;
  }
}
