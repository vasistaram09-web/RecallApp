import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/app.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_exception.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/decks/data/drift_deck_repository.dart';
import 'package:flashflow/features/onboarding/domain/onboarding_state.dart';
import 'package:flashflow/features/reviews/data/drift_review_repository.dart';
import 'package:flashflow/features/settings/data/drift_settings_repository.dart';

Future<AppDatabase> _seedAppDb() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final settings = DriftSettingsRepository(db.appSettingsDao);
  await settings.saveSetting(key: OnboardingKeys.completed, value: 'true');
  await settings.saveSetting(
    key: OnboardingKeys.version,
    value: OnboardingKeys.currentVersion.toString(),
  );
  return db;
}

/// Pumps frames for a bounded duration so Drift streams and route transitions
/// complete without risking an unbounded `pumpAndSettle()` timeout.
Future<void> _pumpFrames(
  WidgetTester tester, {
  int count = 6,
  Duration step = const Duration(milliseconds: 80),
}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

Future<void> _dismissSnackBar(WidgetTester tester) async {
  final scaffolds = find.byType(Scaffold);
  if (scaffolds.evaluate().isNotEmpty) {
    ScaffoldMessenger.of(
      tester.element(scaffolds.last),
    ).removeCurrentSnackBar();
  }
  await _pumpFrames(tester, count: 2);
}

void main() {
  group('DriftCardRepository content management', () {
    late AppDatabase db;
    late DriftDeckRepository deckRepo;
    late DriftCardRepository cardRepo;
    late DriftReviewRepository reviewRepo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      deckRepo = DriftDeckRepository(db.decksDao);
      cardRepo = DriftCardRepository(db.cardsDao);
      reviewRepo = DriftReviewRepository(db.reviewLogsDao);
    });

    tearDown(() async {
      await db.close();
    });

    test('creates trimmed cards with FSRS defaults and correct deck association',
        () async {
      final deckA = await deckRepo.createDeck(name: 'Deck A');
      final deckB = await deckRepo.createDeck(name: 'Deck B');

      final card = await cardRepo.createCard(
        deckId: deckA.id,
        question: '  Front prompt  ',
        answer: '  Back explanation  ',
      );

      expect(card.deckId, deckA.id);
      expect(card.question, 'Front prompt');
      expect(card.answer, 'Back explanation');
      expect(card.state, CardState.newCard);
      expect(card.stability, 0.0);
      expect(card.difficulty, 0.0);
      expect(card.reps, 0);
      expect(card.lapses, 0);

      expect(await cardRepo.getCardsByDeck(deckA.id), [card]);
      expect(await cardRepo.getCardsByDeck(deckB.id), isEmpty);

      expect(
        () => cardRepo.createCard(
          deckId: deckA.id,
          question: '   ',
          answer: 'Valid',
        ),
        throwsA(isA<DatabaseOperationException>()),
      );
      expect(
        () => cardRepo.createCard(
          deckId: deckA.id,
          question: 'Valid',
          answer: '   ',
        ),
        throwsA(isA<DatabaseOperationException>()),
      );
    });

    test('updateCardContent preserves all FSRS scheduling fields and logs',
        () async {
      final deck = await deckRepo.createDeck(name: 'Memory Deck');
      final due = DateTime.utc(2027, 1, 15, 9, 30, 0);
      final reviewedAt = DateTime.utc(2026, 12, 20, 14, 0, 0);

      final created = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Original Q',
        answer: 'Original A',
        dueDate: due,
        stability: 14.25,
        difficulty: 5.75,
        reps: 7,
        lapses: 2,
        state: CardState.review,
      );

      await reviewRepo.saveReviewLog(
        cardId: created.id,
        rating: 3,
        reviewedAt: reviewedAt,
        elapsedDays: 5,
        scheduledDays: 14,
      );

      final updated = await cardRepo.updateCardContent(
        id: created.id,
        question: '  Edited Q  ',
        answer: '  Edited A  ',
      );

      expect(updated.question, 'Edited Q');
      expect(updated.answer, 'Edited A');
      expect(updated.deckId, deck.id);
      expect(updated.createdAt, created.createdAt);
      expect(updated.dueDate.toUtc(), due);
      expect(updated.stability, 14.25);
      expect(updated.difficulty, 5.75);
      expect(updated.reps, 7);
      expect(updated.lapses, 2);
      expect(updated.state, CardState.review);
      expect(await reviewRepo.getTotalReviewCount(), 1);
    });

    test('deleteCard removes card and cascades review logs', () async {
      final deck = await deckRepo.createDeck(name: 'Cascade Deck');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Delete me',
        answer: 'With my history',
      );
      await reviewRepo.saveReviewLog(
        cardId: card.id,
        rating: 4,
        reviewedAt: DateTime.utc(2026, 12, 26),
      );

      expect(await reviewRepo.getTotalReviewCount(), 1);
      final deleted = await cardRepo.deleteCard(card.id);
      expect(deleted, isTrue);
      expect(await cardRepo.getCardById(card.id), isNull);
      expect(await reviewRepo.getTotalReviewCount(), 0);
    });
  });

  group('Flashcard management widget flows', () {
    late AppDatabase db;

    setUp(() async {
      db = await _seedAppDb();
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'deck details -> empty list -> create validation -> details -> edit -> '
      'search & filter -> delete confirmation',
      (tester) async {
        final deckRepo = DriftDeckRepository(db.decksDao);
        final cardRepo = DriftCardRepository(db.cardsDao);
        final deck = await deckRepo.createDeck(name: 'Algorithms');
        final existingReviewDue = DateTime.now().add(const Duration(days: 10));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const FlashFlowApp(),
          ),
        );
        await _pumpFrames(tester);

        // Navigate to Decks -> Algorithms -> View Cards
        await tester.tap(find.text('Decks'));
        await _pumpFrames(tester);
        await tester.tap(find.text('Algorithms'));
        await _pumpFrames(tester);

        await tester.ensureVisible(find.text('View Cards'));
        await _pumpFrames(tester, count: 2);
        await tester.tap(find.text('View Cards'));
        await _pumpFrames(tester);
        expect(find.text('No flashcards yet'), findsOneWidget);

        // Tap Add Card FAB
        await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Card'));
        await _pumpFrames(tester);
        expect(find.text('Create Flashcard'), findsOneWidget);

        // Submit empty form -> validation errors
        await tester.tap(find.text('Save Card'));
        await _pumpFrames(tester, count: 3);
        expect(find.text('Please enter front content.'), findsOneWidget);
        expect(find.text('Please enter back content.'), findsOneWidget);

        // Enter front & back content and save
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), '  What is Big-O?  ');
        await tester.enterText(fields.at(1), '  Asymptotic upper bound  ');
        await tester.tap(find.text('Save Card'));
        await _pumpFrames(tester);

        // Card appears in list
        expect(find.text('What is Big-O?'), findsOneWidget);
        expect(find.text('Asymptotic upper bound'), findsOneWidget);
        await _dismissSnackBar(tester);

        // Seed a Review card directly to test state filtering & search
        await cardRepo.createCard(
          deckId: deck.id,
          question: 'Merge sort time',
          answer: 'O(n log n) average and worst case',
          dueDate: existingReviewDue,
          stability: 8.5,
          difficulty: 4.2,
          reps: 4,
          state: CardState.review,
        );
        await _pumpFrames(tester);
        expect(find.text('Merge sort time'), findsOneWidget);

        // Filter by Review state
        await tester.tap(find.widgetWithText(FilterChip, 'Review'));
        await _pumpFrames(tester, count: 4);
        expect(find.text('Merge sort time'), findsOneWidget);
        expect(find.text('What is Big-O?'), findsNothing);

        // Search within Review filter
        final searchField = find.byType(TextField).first;
        await tester.enterText(searchField, 'upper bound');
        await _pumpFrames(tester, count: 4);
        expect(find.text('No matching flashcards'), findsOneWidget);

        // Reset Filters
        await tester.tap(find.text('Reset Filters'));
        await _pumpFrames(tester, count: 4);
        expect(find.text('What is Big-O?'), findsOneWidget);
        expect(find.text('Merge sort time'), findsOneWidget);

        // Open Card Details for the review card
        await tester.tap(find.text('Merge sort time'));
        await _pumpFrames(tester, count: 10);
        expect(find.text('Card Details'), findsOneWidget);
        expect(
          find.text('O(n log n) average and worst case'),
          findsAtLeastNWidgets(1),
        );
        expect(find.text('Algorithms'), findsAtLeastNWidgets(1));
        expect(find.text('Review'), findsAtLeastNWidgets(1));

        // Edit Card and verify FSRS fields are preserved
        await tester.tap(find.byTooltip('Edit Card'));
        await _pumpFrames(tester, count: 10);
        expect(find.text('Edit Flashcard'), findsOneWidget);
        final editFields = find.byType(TextFormField);
        await tester.enterText(editFields.at(0), 'Merge sort complexity');
        await tester.tap(find.text('Save Changes'));
        await _pumpFrames(tester, count: 10);

        expect(find.text('Merge sort complexity'), findsAtLeastNWidgets(1));
        final updatedCards = await cardRepo.getCardsByDeck(deck.id);
        final edited = updatedCards.firstWhere(
          (c) => c.question == 'Merge sort complexity',
        );
        expect(edited.state, CardState.review);
        expect(edited.stability, 8.5);
        expect(edited.difficulty, 4.2);
        expect(edited.reps, 4);

        // Delete flow: Cancel keeps card, Confirm deletes it
        await tester.tap(find.byTooltip('Delete Card'));
        await _pumpFrames(tester, count: 6);
        expect(find.text('Delete flashcard?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await _pumpFrames(tester, count: 6);
        expect(find.text('Merge sort complexity'), findsAtLeastNWidgets(1));

        await tester.tap(find.byTooltip('Delete Card'));
        await _pumpFrames(tester, count: 6);
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await _pumpFrames(tester, count: 10);
        expect(find.text('Merge sort complexity'), findsNothing);
        expect(find.text('What is Big-O?'), findsOneWidget);

        // Unmount the widget tree and flush Drift's zero-duration stream
        // close timer before tearDown closes the in-memory database.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      },
    );
  });
}
