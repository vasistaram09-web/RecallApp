import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/app.dart';
import 'package:flashflow/app/router.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_exception.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/decks/data/decks_providers.dart';
import 'package:flashflow/features/decks/data/drift_deck_repository.dart';
import 'package:flashflow/features/decks/domain/deck.dart';
import 'package:flashflow/features/decks/domain/deck_summary.dart';
import 'package:flashflow/features/decks/domain/deck_validator.dart';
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

void main() {
  group('DeckSummary search unit tests', () {
    test('filters decks case-insensitively by name and description', () {
      final now = DateTime.utc(2026, 12, 26);
      final items = [
        DeckSummary(
          deck: Deck(
            id: 1,
            name: 'Programming',
            description: 'Algorithms and Dart internals',
            color: 0xFF17B8A6,
            createdAt: now,
            updatedAt: now,
          ),
        ),
        DeckSummary(
          deck: Deck(
            id: 2,
            name: 'Mathematics',
            description: 'Linear algebra and probability',
            color: 0xFFF4B860,
            createdAt: now,
            updatedAt: now,
          ),
        ),
      ];

      expect(DeckSummary.filterByQuery(items, ''), items);
      expect(DeckSummary.filterByQuery(items, '  prog '), [items.first]);
      expect(DeckSummary.filterByQuery(items, 'PROBABILITY'), [items.last]);
      expect(DeckSummary.filterByQuery(items, 'dart'), [items.first]);
      expect(DeckSummary.filterByQuery(items, 'history'), isEmpty);
      expect(items.length, 2);
    });
  });

  group('DriftDeckRepository & live stats queries', () {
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

    test('enforces DeckValidator limits, trims input, and updates/deletes',
        () async {
      final created = await deckRepo.createDeck(
        name: '  Dart & Flutter  ',
        description: '  Widgets and Riverpod  ',
        color: 0xFFF4B860,
      );
      expect(created.name, 'Dart & Flutter');
      expect(created.description, 'Widgets and Riverpod');
      expect(created.color, 0xFFF4B860);

      final updated = await deckRepo.updateDeck(
        created.copyWith(
          name: '  Flutter Mastery ',
          description: '  State management  ',
          color: 0xFF4F7DF3,
        ),
      );
      expect(updated.name, 'Flutter Mastery');
      expect(updated.description, 'State management');
      expect(updated.color, 0xFF4F7DF3);

      expect(
        () => deckRepo.createDeck(name: '   '),
        throwsA(isA<DatabaseOperationException>()),
      );
      expect(
        () => deckRepo.createDeck(
          name: 'a' * (DeckValidator.maxNameLength + 1),
        ),
        throwsA(isA<DatabaseOperationException>()),
      );
      expect(
        () => deckRepo.createDeck(
          name: 'Valid',
          description: 'd' * (DeckValidator.maxDescriptionLength + 1),
        ),
        throwsA(isA<DatabaseOperationException>()),
      );
    });

    test('computes real total, due, new, review counts and cascades delete',
        () async {
      final deck = await deckRepo.createDeck(name: 'Stats Deck');
      final now = DateTime.utc(2026, 12, 26, 12, 0, 0);
      final studiedAt = DateTime.utc(2026, 12, 25, 18, 30, 0);

      final c1 = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q1',
        answer: 'A1',
        dueDate: now.subtract(const Duration(hours: 1)),
        state: CardState.newCard,
      );
      await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q2',
        answer: 'A2',
        dueDate: now.add(const Duration(days: 5)),
        state: CardState.review,
      );
      await reviewRepo.saveReviewLog(
        cardId: c1.id,
        rating: 3,
        reviewedAt: studiedAt,
      );

      final summaries = await deckRepo.watchDecksWithStats(asOf: now).first;
      expect(summaries.length, 1);
      final summary = summaries.first;
      expect(summary.totalCards, 2);
      expect(summary.dueCards, 1);
      expect(summary.newCards, 1);
      expect(summary.reviewCount, 1);
      expect(summary.lastStudiedAt!.toUtc(), studiedAt);

      await deckRepo.deleteDeck(deck.id);
      expect(await cardRepo.getCardsByDeck(deck.id), isEmpty);
      expect(await reviewRepo.getTotalReviewCount(), 0);
    });
  });

  group('Deck management widget flows', () {
    late AppDatabase db;

    setUp(() async {
      db = await _seedAppDb();
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'empty state -> create with validation -> search -> details -> edit -> delete',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const FlashFlowApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Go to Decks tab -> Empty state
        await tester.tap(find.text('Decks'));
        await tester.pumpAndSettle();
        expect(find.text('My Decks'), findsOneWidget);
        expect(find.text('No decks yet'), findsOneWidget);

        // Open Create Deck form via FAB
        await tester.tap(find.widgetWithText(FloatingActionButton, 'Create Deck'));
        await tester.pumpAndSettle();

        // Submit empty name -> shows inline validation error
        final formScrollable = find
            .descendant(
              of: find.byType(Form),
              matching: find.byType(Scrollable),
            )
            .first;
        final createSubmit = find.widgetWithText(FilledButton, 'Create Deck');
        await tester.scrollUntilVisible(
          createSubmit,
          200,
          scrollable: formScrollable,
        );
        await tester.ensureVisible(createSubmit);
        await tester.pumpAndSettle();
        await tester.tap(createSubmit);
        await tester.pumpAndSettle();
        expect(find.text('Please enter a deck name.'), findsOneWidget);

        // Enter whitespace-padded deck name + description
        await tester.scrollUntilVisible(
          find.byType(TextFormField).first,
          -200,
          scrollable: formScrollable,
        );
        await tester.enterText(
          find.byType(TextFormField).at(0),
          '  Algorithms  ',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Trees and graphs',
        );
        await tester.pumpAndSettle();

        // Select Amber color
        await tester.tap(find.bySemanticsLabel('Select deck color 0xfff4b860'));
        await tester.pumpAndSettle();

        // Save deck
        await tester.scrollUntilVisible(
          createSubmit,
          200,
          scrollable: formScrollable,
        );
        await tester.ensureVisible(createSubmit);
        await tester.pumpAndSettle();
        await tester.tap(createSubmit);
        await tester.pumpAndSettle();

        // Deck appears on My Decks screen with trimmed values
        expect(find.text('Algorithms'), findsOneWidget);
        expect(find.text('Trees and graphs'), findsOneWidget);

        // Search by description matches
        await tester.enterText(find.byType(TextField).first, 'trees');
        await tester.pumpAndSettle();
        expect(find.text('Algorithms'), findsOneWidget);

        // Non-matching search shows search empty state
        await tester.enterText(find.byType(TextField).first, 'Biology');
        await tester.pumpAndSettle();
        expect(find.text('No matching decks'), findsOneWidget);

        // Clear search restores deck
        await tester.tap(find.text('Clear Search'));
        await tester.pumpAndSettle();
        expect(find.text('Algorithms'), findsOneWidget);

        // Open Deck Details
        await tester.tap(find.text('Algorithms'));
        await tester.pumpAndSettle();
        expect(find.text('Deck Details'), findsOneWidget);
        expect(find.text('Total Cards'), findsOneWidget);
        expect(find.text('Due Now'), findsOneWidget);
        expect(find.text('Study Session'), findsOneWidget);

        // Navigate to Edit Deck (prepopulated)
        await tester.tap(find.byTooltip('Edit Deck'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Deck'), findsOneWidget);
        expect(find.text('Algorithms'), findsWidgets);

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Algorithms & DS',
        );
        // Clear any floating SnackBar before tapping bottom Save Changes button
        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold).last),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        final saveButton = find.widgetWithText(FilledButton, 'Save Changes');
        final editScrollable = find
            .descendant(
              of: find.byType(Form),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          saveButton,
          200,
          scrollable: editScrollable,
        );
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.text('Algorithms & DS'), findsOneWidget);

        // Delete -> Cancel preserves deck
        await tester.tap(find.byTooltip('Delete Deck'));
        await tester.pumpAndSettle();
        expect(find.text('Delete deck?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Algorithms & DS'), findsOneWidget);

        // Delete -> Confirm removes deck and returns to empty state
        await tester.tap(find.byTooltip('Delete Deck'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();

        expect(find.text('My Decks'), findsOneWidget);
        expect(find.text('No decks yet'), findsOneWidget);

        // Unmount widget tree and advance clock so Drift closes stream timers.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets('handles invalid deck ID route safely', (tester) async {
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FlashFlowApp(),
        ),
      );
      await tester.pumpAndSettle();

      container.read(appRouterProvider).go('/decks/not-a-number');
      await tester.pumpAndSettle();

      expect(find.text('Invalid deck link'), findsOneWidget);
      await tester.tap(find.text('Back to My Decks'));
      await tester.pumpAndSettle();
      expect(find.text('My Decks'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('renders error state with retry when deck stream fails', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            decksWithStatsStreamProvider.overrideWith(
              (ref) => Stream<List<DeckSummary>>.error(
                Exception('simulated stream failure'),
              ),
            ),
          ],
          child: const FlashFlowApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Decks'));
      await tester.pumpAndSettle();

      expect(find.text('Unable to load decks'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
