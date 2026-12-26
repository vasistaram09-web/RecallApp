import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_exception.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/cards/data/cards_providers.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/decks/data/decks_providers.dart';
import 'package:flashflow/features/decks/data/drift_deck_repository.dart';
import 'package:flashflow/features/reviews/data/drift_review_repository.dart';
import 'package:flashflow/features/reviews/data/reviews_providers.dart';
import 'package:flashflow/features/settings/data/drift_settings_repository.dart';
import 'package:flashflow/features/settings/data/settings_providers.dart';

void main() {
  late AppDatabase db;
  late DriftDeckRepository deckRepo;
  late DriftCardRepository cardRepo;
  late DriftReviewRepository reviewRepo;
  late DriftSettingsRepository settingsRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    deckRepo = DriftDeckRepository(db.decksDao);
    cardRepo = DriftCardRepository(db.cardsDao);
    reviewRepo = DriftReviewRepository(db.reviewLogsDao);
    settingsRepo = DriftSettingsRepository(db.appSettingsDao);
  });

  tearDown(() async {
    await db.close();
  });

  group('Database initialization', () {
    test('uses schema version 1 and enables SQLite foreign keys', () async {
      expect(db.schemaVersion, 1);

      final fkRow = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fkRow.data['foreign_keys'], 1);
    });

    test('creates all four tables and expected indexes', () async {
      final tables = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      final tableNames = tables.map((r) => r.read<String>('name')).toSet();

      expect(
        tableNames,
        containsAll(['decks', 'cards', 'review_logs', 'app_settings']),
      );

      final indexes = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name LIKE 'idx_%'",
          )
          .get();
      final indexNames = indexes.map((r) => r.read<String>('name')).toSet();

      expect(
        indexNames,
        containsAll([
          'idx_decks_name',
          'idx_cards_deck_id',
          'idx_cards_due_date',
          'idx_cards_deck_due',
          'idx_review_logs_card_id',
          'idx_review_logs_reviewed_at',
        ]),
      );
    });
  });

  group('Deck CRUD', () {
    test('creates, reads, updates, and deletes a deck', () async {
      final created = await deckRepo.createDeck(
        name: 'Cognitive Science',
        description: 'Memory models and learning laws',
        color: 0xFF17B8A6,
      );

      expect(created.id, greaterThan(0));
      expect(created.name, 'Cognitive Science');
      expect(created.description, 'Memory models and learning laws');
      expect(created.color, 0xFF17B8A6);

      final all = await deckRepo.getAllDecks();
      expect(all, [created]);

      final updated = await deckRepo.updateDeck(
        created.copyWith(
          name: 'Cognitive Science 101',
          color: 0xFFF4B860,
        ),
      );
      expect(updated.name, 'Cognitive Science 101');
      expect(updated.color, 0xFFF4B860);
      expect(
        updated.updatedAt.isAfter(created.updatedAt) ||
            updated.updatedAt.isAtSameMomentAs(created.updatedAt),
        isTrue,
      );

      final fetched = await deckRepo.getDeckById(created.id);
      expect(fetched, updated);

      final deleted = await deckRepo.deleteDeck(created.id);
      expect(deleted, isTrue);
      expect(await deckRepo.getAllDecks(), isEmpty);
      expect(await deckRepo.deleteDeck(created.id), isFalse);
    });

    test('rejects empty deck names and missing deck updates', () async {
      expect(
        () => deckRepo.createDeck(name: '   '),
        throwsA(isA<DatabaseOperationException>()),
      );

      final now = DateTime.now();
      final missing = await deckRepo.createDeck(name: 'Temp');
      await deckRepo.deleteDeck(missing.id);

      await expectLater(
        deckRepo.updateDeck(missing.copyWith(name: 'Renamed', updatedAt: now)),
        throwsA(isA<DatabaseOperationException>()),
      );
    });
  });

  group('Card CRUD', () {
    test('creates, reads by deck/id, updates, and deletes a card', () async {
      final deck = await deckRepo.createDeck(name: 'Flutter Basics');
      final due = DateTime(2026, 12, 26, 12, 0);

      final created = await cardRepo.createCard(
        deckId: deck.id,
        question: 'What widget rebuilds when a Riverpod provider changes?',
        answer: 'ConsumerWidget or Consumer',
        dueDate: due,
        stability: 1.5,
        difficulty: 4.2,
        reps: 2,
        lapses: 1,
        state: CardState.review,
      );

      expect(created.id, greaterThan(0));
      expect(created.deckId, deck.id);
      expect(created.state, CardState.review);
      expect(created.stability, 1.5);
      expect(created.difficulty, 4.2);
      expect(created.reps, 2);
      expect(created.lapses, 1);

      final byDeck = await cardRepo.getCardsByDeck(deck.id);
      expect(byDeck, [created]);

      final byId = await cardRepo.getCardById(created.id);
      expect(byId, created);

      final updated = await cardRepo.updateCard(
        created.copyWith(
          answer: 'ConsumerWidget, Consumer, or HookConsumerWidget',
          reps: 3,
          state: CardState.relearning,
        ),
      );
      expect(updated.reps, 3);
      expect(updated.state, CardState.relearning);
      expect(
        updated.answer,
        'ConsumerWidget, Consumer, or HookConsumerWidget',
      );

      expect(await cardRepo.deleteCard(created.id), isTrue);
      expect(await cardRepo.getCardById(created.id), isNull);
    });

    test('rejects blank question or answer', () async {
      final deck = await deckRepo.createDeck(name: 'Validation');

      expect(
        () => cardRepo.createCard(
          deckId: deck.id,
          question: '  ',
          answer: 'Valid',
        ),
        throwsA(isA<DatabaseOperationException>()),
      );
      expect(
        () => cardRepo.createCard(
          deckId: deck.id,
          question: 'Valid',
          answer: '',
        ),
        throwsA(isA<DatabaseOperationException>()),
      );
    });
  });

  group('Foreign-key relationships', () {
    test('enforces FK on card insert and review log insert', () async {
      await expectLater(
        cardRepo.createCard(
          deckId: 9999,
          question: 'Orphan question',
          answer: 'Orphan answer',
        ),
        throwsA(isA<DatabaseOperationException>()),
      );

      await expectLater(
        reviewRepo.saveReviewLog(cardId: 9999, rating: 3),
        throwsA(isA<DatabaseOperationException>()),
      );
    });

    test('cascades deletes from deck to cards and review logs', () async {
      final deck = await deckRepo.createDeck(name: 'Cascade Test');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q1',
        answer: 'A1',
      );
      await reviewRepo.saveReviewLog(cardId: card.id, rating: 3);

      expect(await reviewRepo.getTotalReviewCount(), 1);

      await deckRepo.deleteDeck(deck.id);

      expect(await cardRepo.getCardsByDeck(deck.id), isEmpty);
      expect(await reviewRepo.getReviewHistoryByCard(card.id), isEmpty);
      expect(await reviewRepo.getTotalReviewCount(), 0);
    });

    test('cascades deletes from card to review logs', () async {
      final deck = await deckRepo.createDeck(name: 'Card Cascade');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q1',
        answer: 'A1',
      );
      await reviewRepo.saveReviewLog(cardId: card.id, rating: 4);
      await reviewRepo.saveReviewLog(cardId: card.id, rating: 2);

      await cardRepo.deleteCard(card.id);

      expect(await reviewRepo.getReviewHistoryByCard(card.id), isEmpty);
      expect(await reviewRepo.getTotalReviewCount(), 0);
    });
  });

  group('Review history', () {
    test('saves logs, returns newest-first history, and counts total', () async {
      final deck = await deckRepo.createDeck(name: 'History Deck');
      final cardA = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Card A',
        answer: 'Answer A',
      );
      final cardB = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Card B',
        answer: 'Answer B',
      );

      final t1 = DateTime(2026, 12, 20, 9, 0);
      final t2 = DateTime(2026, 12, 22, 9, 0);
      final t3 = DateTime(2026, 12, 23, 9, 0);

      final log1 = await reviewRepo.saveReviewLog(
        cardId: cardA.id,
        rating: 3,
        reviewedAt: t1,
        elapsedDays: 0,
        scheduledDays: 1,
      );
      final log2 = await reviewRepo.saveReviewLog(
        cardId: cardA.id,
        rating: 4,
        reviewedAt: t2,
        elapsedDays: 2,
        scheduledDays: 5,
      );
      await reviewRepo.saveReviewLog(
        cardId: cardB.id,
        rating: 1,
        reviewedAt: t3,
        elapsedDays: 0,
        scheduledDays: 0,
      );

      final historyA = await reviewRepo.getReviewHistoryByCard(cardA.id);
      expect(historyA, [log2, log1]);
      expect(await reviewRepo.getTotalReviewCount(), 3);
    });

    test('validates rating bounds and non-negative day counts', () async {
      final deck = await deckRepo.createDeck(name: 'Check Deck');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q',
        answer: 'A',
      );

      expect(
        () => reviewRepo.saveReviewLog(cardId: card.id, rating: 0),
        throwsA(isA<DatabaseOperationException>()),
      );
      expect(
        () => reviewRepo.saveReviewLog(cardId: card.id, rating: 5),
        throwsA(isA<DatabaseOperationException>()),
      );
      expect(
        () => reviewRepo.saveReviewLog(
          cardId: card.id,
          rating: 3,
          elapsedDays: -1,
        ),
        throwsA(isA<DatabaseOperationException>()),
      );
    });
  });

  group('Settings persistence', () {
    test('saves, reads, upserts, updates, and streams settings', () async {
      expect(await settingsRepo.readSetting('theme_mode'), isNull);

      final saved = await settingsRepo.saveSetting(
        key: 'theme_mode',
        value: 'system',
      );
      expect(saved.key, 'theme_mode');
      expect(saved.value, 'system');
      expect(await settingsRepo.readSetting('theme_mode'), 'system');

      // Upsert on duplicate key preserves unique constraint and updates value
      final upserted = await settingsRepo.saveSetting(
        key: 'theme_mode',
        value: 'dark',
      );
      expect(upserted.id, saved.id);
      expect(await settingsRepo.readSetting('theme_mode'), 'dark');

      final updated = await settingsRepo.updateSetting(
        key: 'theme_mode',
        value: 'light',
      );
      expect(updated.value, 'light');
      expect(await settingsRepo.readSetting('theme_mode'), 'light');

      expect(await settingsRepo.watchSetting('theme_mode').first, 'light');
    });

    test('throws on empty key or updating missing key', () async {
      expect(
        () => settingsRepo.saveSetting(key: '  ', value: 'x'),
        throwsA(isA<DatabaseOperationException>()),
      );

      await expectLater(
        settingsRepo.updateSetting(key: 'does_not_exist', value: 'y'),
        throwsA(isA<DatabaseOperationException>()),
      );
    });
  });

  group('Due-card queries', () {
    test('returns due cards ordered oldest-first with deck/limit filters',
        () async {
      final deck1 = await deckRepo.createDeck(name: 'Deck 1');
      final deck2 = await deckRepo.createDeck(name: 'Deck 2');
      final now = DateTime(2026, 12, 26, 12, 0);

      final overdue = await cardRepo.createCard(
        deckId: deck1.id,
        question: 'Overdue',
        answer: 'A',
        dueDate: now.subtract(const Duration(days: 2)),
      );
      final dueNow = await cardRepo.createCard(
        deckId: deck2.id,
        question: 'Due now',
        answer: 'A',
        dueDate: now,
      );
      final dueEarlier = await cardRepo.createCard(
        deckId: deck1.id,
        question: 'Due 1h ago',
        answer: 'A',
        dueDate: now.subtract(const Duration(hours: 1)),
      );
      await cardRepo.createCard(
        deckId: deck1.id,
        question: 'Future',
        answer: 'A',
        dueDate: now.add(const Duration(days: 1)),
      );

      final allDue = await cardRepo.getDueCards(asOf: now);
      expect(allDue, [overdue, dueEarlier, dueNow]);

      final deck1Due = await cardRepo.getDueCards(asOf: now, deckId: deck1.id);
      expect(deck1Due, [overdue, dueEarlier]);

      final limited = await cardRepo.getDueCards(asOf: now, limit: 2);
      expect(limited, [overdue, dueEarlier]);
    });
  });

  group('Riverpod provider integration', () {
    test('wires all repositories through appDatabaseProvider override',
        () async {
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final dRepo = container.read(deckRepositoryProvider);
      final cRepo = container.read(cardRepositoryProvider);
      final rRepo = container.read(reviewRepositoryProvider);
      final sRepo = container.read(settingsRepositoryProvider);

      final deck = await dRepo.createDeck(name: 'DI Deck');
      final card = await cRepo.createCard(
        deckId: deck.id,
        question: 'Q',
        answer: 'A',
      );
      await rRepo.saveReviewLog(cardId: card.id, rating: 3);
      await sRepo.saveSetting(key: 'daily_goal', value: '25');

      // Attach active subscriptions (Riverpod 3 pauses unlistened StreamProviders).
      final decksSub = container.listen(decksStreamProvider, (_, _) {});
      final cardsSub = container.listen(
        cardsByDeckStreamProvider(deck.id),
        (_, _) {},
      );
      final countSub = container.listen(
        totalReviewCountStreamProvider,
        (_, _) {},
      );
      final settingSub = container.listen(
        settingValueStreamProvider('daily_goal'),
        (_, _) {},
      );
      addTearDown(() {
        decksSub.close();
        cardsSub.close();
        countSub.close();
        settingSub.close();
      });

      expect(await container.read(decksStreamProvider.future), [deck]);
      expect(
        await container.read(cardsByDeckStreamProvider(deck.id).future),
        [card],
      );
      expect(await container.read(totalReviewCountStreamProvider.future), 1);
      expect(
        await container.read(settingValueStreamProvider('daily_goal').future),
        '25',
      );
    });
  });
}
