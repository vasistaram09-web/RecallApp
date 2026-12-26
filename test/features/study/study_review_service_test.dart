import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/decks/data/drift_deck_repository.dart';
import 'package:flashflow/features/reviews/data/drift_review_repository.dart';
import 'package:flashflow/features/study/data/drift_study_review_service.dart';
import 'package:flashflow/features/study/data/study_providers.dart';
import 'package:flashflow/features/study/domain/fsrs_config.dart';
import 'package:flashflow/features/study/domain/fsrs_engine.dart';
import 'package:flashflow/features/study/domain/fsrs_exception.dart';
import 'package:flashflow/features/study/domain/review_rating.dart';

void main() {
  late AppDatabase db;
  late DriftDeckRepository deckRepo;
  late DriftCardRepository cardRepo;
  late DriftReviewRepository reviewRepo;
  late FsrsEngine engine;
  late DriftStudyReviewService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    deckRepo = DriftDeckRepository(db.decksDao);
    cardRepo = DriftCardRepository(db.cardsDao);
    reviewRepo = DriftReviewRepository(db.reviewLogsDao);
    engine = FsrsEngine(
      config: FsrsConfig(desiredRetention: 0.9, enableFuzzing: false),
    );
    service = DriftStudyReviewService(
      database: db,
      cardRepository: cardRepo,
      reviewRepository: reviewRepo,
      engine: engine,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('DriftStudyReviewService persistence & transactions', () {
    test('persists card scheduling update and review log across repeated reviews',
        () async {
      final deck = await deckRepo.createDeck(name: 'Biology');
      final initialCard = await cardRepo.createCard(
        deckId: deck.id,
        question: 'What organelle generates ATP?',
        answer: 'Mitochondria',
      );
      final t1 = DateTime.utc(2026, 12, 26, 10, 0, 0);

      // Review 1: Good on new card -> learning step 1 (+10m)
      final r1 = await service.submitReview(
        cardId: initialCard.id,
        rating: ReviewRating.good,
        reviewedAt: t1,
      );
      expect(r1.updatedCard.state, CardState.learning);
      expect(r1.updatedCard.reps, 1);
      expect(r1.updatedCard.lapses, 0);
      expect(r1.updatedCard.stability, greaterThan(0));
      expect(r1.updatedCard.difficulty, inInclusiveRange(1.0, 10.0));
      expect(r1.reviewLog.rating, ReviewRating.good.value);
      expect(r1.reviewLog.elapsedDays, 0);

      // Verify persisted in SQLite
      final reloadedAfterR1 = await cardRepo.getCardById(initialCard.id);
      expect(reloadedAfterR1, isNotNull);
      expect(reloadedAfterR1!.reps, 1);
      expect(reloadedAfterR1.stability, r1.updatedCard.stability);
      expect(reloadedAfterR1.dueDate.toUtc(), t1.add(const Duration(minutes: 10)));

      // Review 2: Good at due time -> step 1 inferred from persisted dueDate-lastReview
      // -> graduates to CardState.review!
      final t2 = reloadedAfterR1.dueDate.toUtc();
      final r2 = await service.submitReview(
        cardId: initialCard.id,
        rating: ReviewRating.good,
        reviewedAt: t2,
      );
      expect(r2.updatedCard.state, CardState.review);
      expect(r2.updatedCard.reps, 2);
      expect(r2.scheduleResult.scheduledDays, greaterThanOrEqualTo(1));

      // Review 3: Good when due -> stability increases further
      final t3 = r2.updatedCard.dueDate.toUtc();
      final r3 = await service.submitReview(
        cardId: initialCard.id,
        rating: ReviewRating.good,
        reviewedAt: t3,
      );
      expect(r3.updatedCard.state, CardState.review);
      expect(r3.updatedCard.reps, 3);
      expect(r3.reviewLog.elapsedDays, r2.scheduleResult.scheduledDays);
      expect(r3.updatedCard.stability, greaterThan(r2.updatedCard.stability));

      // Review 4: Again -> lapses to relearning and increments lapses
      final t4 = r3.updatedCard.dueDate.toUtc();
      final r4 = await service.submitReview(
        cardId: initialCard.id,
        rating: ReviewRating.again,
        reviewedAt: t4,
      );
      expect(r4.updatedCard.state, CardState.relearning);
      expect(r4.updatedCard.reps, 4);
      expect(r4.updatedCard.lapses, 1);

      final history = await reviewRepo.getReviewHistoryByCard(initialCard.id);
      expect(history.length, 4);
      expect(
        history.map((log) => log.rating).toList(),
        [
          ReviewRating.again.value,
          ReviewRating.good.value,
          ReviewRating.good.value,
          ReviewRating.good.value,
        ],
      );
      expect(await reviewRepo.getTotalReviewCount(), 4);
    });

    test('previewRatings returns all four grades without mutating storage',
        () async {
      final deck = await deckRepo.createDeck(name: 'Preview Deck');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Capital of Japan?',
        answer: 'Tokyo',
      );
      final now = DateTime.utc(2026, 12, 26, 12, 0, 0);

      final previews = await service.previewRatings(
        cardId: card.id,
        reviewedAt: now,
      );

      expect(previews.keys.toSet(), ReviewRating.values.toSet());
      expect(await reviewRepo.getTotalReviewCount(), 0);
      final persisted = await cardRepo.getCardById(card.id);
      expect(persisted!.reps, 0);
      expect(persisted.state, CardState.newCard);
    });

    test('rolls back card update if review log insertion fails in transaction',
        () async {
      final deck = await deckRepo.createDeck(name: 'Atomic Test');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Why use transactions?',
        answer: 'All-or-nothing atomicity.',
      );

      // Inject a real SQLite trigger that aborts review_logs inserts.
      await db.customStatement('''
        CREATE TRIGGER fail_review_log_insert
        BEFORE INSERT ON review_logs
        BEGIN
          SELECT RAISE(ABORT, 'simulated review_logs write failure');
        END;
      ''');

      await expectLater(
        service.submitReview(
          cardId: card.id,
          rating: ReviewRating.easy,
          reviewedAt: DateTime.utc(2026, 12, 26, 15, 0, 0),
        ),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.persistenceFailure,
          ),
        ),
      );

      // Card state must be completely untouched (rolled back).
      final reloaded = await cardRepo.getCardById(card.id);
      expect(reloaded, isNotNull);
      expect(reloaded!.reps, 0);
      expect(reloaded.lapses, 0);
      expect(reloaded.stability, 0.0);
      expect(reloaded.difficulty, 0.0);
      expect(reloaded.state, CardState.newCard);
      expect(await reviewRepo.getTotalReviewCount(), 0);
    });

    test('throws typed errors for missing card and backdated review', () async {
      await expectLater(
        service.submitReview(cardId: 99999, rating: ReviewRating.good),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.cardNotFound,
          ),
        ),
      );

      final deck = await deckRepo.createDeck(name: 'Date Guard');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q',
        answer: 'A',
      );
      final t1 = DateTime.utc(2026, 12, 26, 12, 0, 0);

      await service.submitReview(
        cardId: card.id,
        rating: ReviewRating.easy,
        reviewedAt: t1,
      );

      await expectLater(
        service.submitReview(
          cardId: card.id,
          rating: ReviewRating.good,
          reviewedAt: t1.subtract(const Duration(hours: 1)),
        ),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.invalidDate,
          ),
        ),
      );
      expect(await reviewRepo.getTotalReviewCount(), 1);
    });
  });

  group('Riverpod 3 study providers', () {
    test('wires config, scheduler, engine, service, and submission notifier',
        () async {
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);

      container
          .read(fsrsConfigProvider.notifier)
          .updateConfig(
            FsrsConfig(desiredRetention: 0.92, enableFuzzing: false),
          );

      final config = container.read(fsrsConfigProvider);
      final scheduler = container.read(fsrsSchedulerProvider);
      expect(config.desiredRetention, 0.92);
      expect(scheduler.desiredRetention, 0.92);
      expect(scheduler.enableFuzzing, isFalse);

      final deck = await deckRepo.createDeck(name: 'Provider Deck');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'What is Riverpod?',
        answer: 'A reactive state-management framework for Dart/Flutter.',
      );

      final result = await container
          .read(reviewSubmissionProvider.notifier)
          .submit(
            cardId: card.id,
            rating: ReviewRating.easy,
            reviewedAt: DateTime.utc(2026, 12, 26, 16, 0, 0),
          );

      expect(result.updatedCard.state, CardState.review);
      expect(result.updatedCard.reps, 1);
      expect(
        container.read(reviewSubmissionProvider).value?.reviewLog.id,
        result.reviewLog.id,
      );
      expect(await reviewRepo.getTotalReviewCount(), 1);
    });

    test('blocks duplicate concurrent review submission for the same card',
        () async {
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final deck = await deckRepo.createDeck(name: 'Concurrency Deck');
      final card = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q',
        answer: 'A',
      );
      final notifier = container.read(reviewSubmissionProvider.notifier);

      final first = notifier.submit(
        cardId: card.id,
        rating: ReviewRating.good,
        reviewedAt: DateTime.utc(2026, 12, 26, 17, 0, 0),
      );
      final second = notifier.submit(
        cardId: card.id,
        rating: ReviewRating.easy,
        reviewedAt: DateTime.utc(2026, 12, 26, 17, 0, 0),
      );

      await expectLater(
        second,
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.duplicateSubmission,
          ),
        ),
      );
      await first;
      expect(await reviewRepo.getTotalReviewCount(), 1);
    });
  });
}
