import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/features/cards/domain/card_filter.dart';
import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/cards/domain/card_validator.dart';
import 'package:flashflow/features/cards/domain/study_card.dart';

void main() {
  group('CardValidator', () {
    test('trims leading and trailing whitespace', () {
      expect(CardValidator.normalizeContent('  hello world \n'), 'hello world');
    });

    test('rejects empty or whitespace-only front content', () {
      expect(CardValidator.validateFront(''), isNotNull);
      expect(CardValidator.validateFront('   \t\n  '), isNotNull);
      expect(CardValidator.validateFront('Valid front'), isNull);
    });

    test('rejects empty or whitespace-only back content', () {
      expect(CardValidator.validateBack(''), isNotNull);
      expect(CardValidator.validateBack('   '), isNotNull);
      expect(CardValidator.validateBack('Valid back'), isNull);
    });
  });

  group('filterStudyCards', () {
    final now = DateTime.utc(2026, 12, 26);
    final cards = [
      StudyCard(
        id: 1,
        deckId: 10,
        question: 'What is Dart?',
        answer: 'A client-optimized programming language.',
        createdAt: now,
        updatedAt: now,
        dueDate: now,
        state: CardState.newCard,
      ),
      StudyCard(
        id: 2,
        deckId: 10,
        question: 'What is Riverpod?',
        answer: 'A reactive caching and state-management library.',
        createdAt: now,
        updatedAt: now,
        dueDate: now,
        state: CardState.learning,
      ),
      StudyCard(
        id: 3,
        deckId: 10,
        question: 'Explain FSRS',
        answer: 'Free Spaced Repetition Scheduler.',
        createdAt: now,
        updatedAt: now,
        dueDate: now.add(const Duration(days: 5)),
        state: CardState.review,
      ),
      StudyCard(
        id: 4,
        deckId: 10,
        question: 'What is Drift?',
        answer: 'A reactive SQLite library for Dart and Flutter.',
        createdAt: now,
        updatedAt: now,
        dueDate: now,
        state: CardState.relearning,
      ),
    ];

    test('searches front and back content case-insensitively', () {
      expect(filterStudyCards(cards, query: ''), cards);
      expect(filterStudyCards(cards, query: 'DART'), [cards[0], cards[3]]);
      expect(filterStudyCards(cards, query: 'scheduler'), [cards[2]]);
      expect(filterStudyCards(cards, query: '  riverpod  '), [cards[1]]);
      expect(filterStudyCards(cards, query: 'nonexistent'), isEmpty);
    });

    test('filters by card state including relearning under Learning', () {
      expect(
        filterStudyCards(cards, stateFilter: CardStateFilter.newCard),
        [cards[0]],
      );
      expect(
        filterStudyCards(cards, stateFilter: CardStateFilter.learning),
        [cards[1], cards[3]],
      );
      expect(
        filterStudyCards(cards, stateFilter: CardStateFilter.review),
        [cards[2]],
      );
      expect(
        filterStudyCards(cards, stateFilter: CardStateFilter.all),
        cards,
      );
    });

    test('combines search query and state filter together', () {
      expect(
        filterStudyCards(
          cards,
          query: 'dart',
          stateFilter: CardStateFilter.newCard,
        ),
        [cards[0]],
      );
      expect(
        filterStudyCards(
          cards,
          query: 'dart',
          stateFilter: CardStateFilter.learning,
        ),
        [cards[3]],
      );
      expect(
        filterStudyCards(
          cards,
          query: 'dart',
          stateFilter: CardStateFilter.review,
        ),
        isEmpty,
      );
    });
  });
}
