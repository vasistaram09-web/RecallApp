import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/features/decks/domain/deck_validator.dart';

void main() {
  group('DeckValidator.normalizeName', () {
    test('trims leading and trailing whitespace', () {
      expect(DeckValidator.normalizeName('  Programming  '), 'Programming');
      expect(DeckValidator.normalizeName('\tFlutter & Dart\n'), 'Flutter & Dart');
      expect(DeckValidator.normalizeName('   '), '');
    });
  });

  group('DeckValidator.normalizeDescription', () {
    test('trims leading and trailing whitespace', () {
      expect(
        DeckValidator.normalizeDescription('  Core algorithms  '),
        'Core algorithms',
      );
      expect(DeckValidator.normalizeDescription('   '), '');
    });
  });

  group('DeckValidator.validateName', () {
    test('rejects null, empty, and whitespace-only names', () {
      expect(DeckValidator.validateName(null), isNotNull);
      expect(DeckValidator.validateName(''), isNotNull);
      expect(DeckValidator.validateName('   '), isNotNull);
      expect(DeckValidator.validateName('\n\t '), isNotNull);
    });

    test('accepts valid names including 1 and 50 trimmed characters', () {
      expect(DeckValidator.validateName('A'), isNull);
      expect(DeckValidator.validateName('  Algorithms  '), isNull);
      expect(
        DeckValidator.validateName('a' * DeckValidator.maxNameLength),
        isNull,
      );
      expect(
        DeckValidator.validateName('  ${'a' * DeckValidator.maxNameLength}  '),
        isNull,
      );
    });

    test('rejects names exceeding 50 characters after trimming', () {
      expect(
        DeckValidator.validateName('a' * (DeckValidator.maxNameLength + 1)),
        isNotNull,
      );
    });
  });

  group('DeckValidator.validateDescription', () {
    test('accepts null, empty, whitespace-only, and up to 200 characters', () {
      expect(DeckValidator.validateDescription(null), isNull);
      expect(DeckValidator.validateDescription(''), isNull);
      expect(DeckValidator.validateDescription('   '), isNull);
      expect(
        DeckValidator.validateDescription(
          'd' * DeckValidator.maxDescriptionLength,
        ),
        isNull,
      );
      expect(
        DeckValidator.validateDescription(
          '  ${'d' * DeckValidator.maxDescriptionLength}  ',
        ),
        isNull,
      );
    });

    test('rejects descriptions exceeding 200 characters after trimming', () {
      expect(
        DeckValidator.validateDescription(
          'd' * (DeckValidator.maxDescriptionLength + 1),
        ),
        isNotNull,
      );
    });
  });
}
