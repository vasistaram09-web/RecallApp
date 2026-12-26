import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/decks/data/drift_deck_repository.dart';
import 'package:flashflow/features/reviews/data/drift_review_repository.dart';
import 'package:flashflow/features/study/domain/review_rating.dart';
import 'package:flashflow/features/study/domain/study_mode.dart';
import 'package:flashflow/features/study/domain/study_session_state.dart';
import 'package:flashflow/features/study/providers/study_session_controller.dart';

void main() {
  late AppDatabase db;
  late DriftDeckRepository deckRepo;
  late DriftCardRepository cardRepo;
  late DriftReviewRepository reviewRepo;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    deckRepo = DriftDeckRepository(db.decksDao);
    cardRepo = DriftCardRepository(db.cardsDao);
    reviewRepo = DriftReviewRepository(db.reviewLogsDao);
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('handles invalid deck ID and empty deck gracefully', () async {
    final missingArgs = const StudySessionArgs(deckId: 999);
    final missingSub = container.listen(
      studySessionControllerProvider(missingArgs),
      (_, _) {},
    );
    await container
        .read(studySessionControllerProvider(missingArgs).notifier)
        .loadSession();
    expect(
      container.read(studySessionControllerProvider(missingArgs)).status,
      StudySessionStatus.deckNotFound,
    );
    missingSub.close();

    final emptyDeck = await deckRepo.createDeck(name: 'Empty');
    final emptyArgs = StudySessionArgs(deckId: emptyDeck.id);
    final emptySub = container.listen(
      studySessionControllerProvider(emptyArgs),
      (_, _) {},
    );
    await container
        .read(studySessionControllerProvider(emptyArgs).notifier)
        .loadSession();
    final emptyState = container.read(
      studySessionControllerProvider(emptyArgs),
    );
    expect(emptyState.status, StudySessionStatus.empty);
    expect(emptyState.isEmptyDeck, isTrue);
    emptySub.close();
  });

  test('submitting all four FSRS ratings persists updates and prevents duplicates',
      () async {
    final deck = await deckRepo.createDeck(name: 'FSRS Study');
    final now = DateTime.now().toUtc();
    final c1 = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Card 1',
      answer: 'Answer 1',
      dueDate: now.subtract(const Duration(minutes: 5)),
    );
    final c2 = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Card 2',
      answer: 'Answer 2',
      dueDate: now.subtract(const Duration(minutes: 4)),
    );
    final c3 = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Card 3',
      answer: 'Answer 3',
      dueDate: now.subtract(const Duration(minutes: 3)),
    );
    final c4 = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Card 4',
      answer: 'Answer 4',
      dueDate: now.subtract(const Duration(minutes: 2)),
    );

    final args = StudySessionArgs(deckId: deck.id, mode: StudyMode.due);
    final sub = container.listen(
      studySessionControllerProvider(args),
      (_, _) {},
    );
    final controller = container.read(
      studySessionControllerProvider(args).notifier,
    );
    await controller.loadSession();

    // Displaying a card does NOT modify SQLite or create logs.
    expect(await reviewRepo.getTotalReviewCount(), 0);
    expect((await cardRepo.getCardById(c1.id))!.reps, 0);

    // Rating before revealing answer is ignored.
    expect(await controller.submitRating(ReviewRating.good), isFalse);
    expect(await reviewRepo.getTotalReviewCount(), 0);

    // Card 1: Again (with concurrent duplicate submission check)
    controller.revealAnswer();
    final results = await Future.wait([
      controller.submitRating(ReviewRating.again),
      controller.submitRating(ReviewRating.easy),
    ]);
    expect(results.where((ok) => ok).length, 1);
    expect(await reviewRepo.getTotalReviewCount(), 1);
    expect((await cardRepo.getCardById(c1.id))!.reps, 1);

    // Card 2: Hard
    controller.revealAnswer();
    expect(await controller.submitRating(ReviewRating.hard), isTrue);
    expect((await cardRepo.getCardById(c2.id))!.reps, 1);

    // Card 3: Good
    controller.revealAnswer();
    expect(await controller.submitRating(ReviewRating.good), isTrue);
    expect((await cardRepo.getCardById(c3.id))!.reps, 1);

    // Card 4: Easy
    controller.revealAnswer();
    expect(await controller.submitRating(ReviewRating.easy), isTrue);
    final updatedC4 = await cardRepo.getCardById(c4.id);
    expect(updatedC4!.reps, 1);
    expect(updatedC4.stability, greaterThan(0));
    expect(updatedC4.difficulty, greaterThan(0));

    final finalState = container.read(studySessionControllerProvider(args));
    expect(finalState.status, StudySessionStatus.completed);
    expect(finalState.reviewedCount, 4);
    expect(finalState.againCount, 1);
    expect(finalState.hardCount, 1);
    expect(finalState.goodCount, 1);
    expect(finalState.easyCount, 1);
    expect(finalState.remainingCount, 0);
    expect(finalState.completedAt, isNotNull);
    expect(await reviewRepo.getTotalReviewCount(), 4);

    sub.close();
  });

  test('Study All preserves future scheduling data until reviewed', () async {
    final deck = await deckRepo.createDeck(name: 'Practice Ahead');
    final futureDue = DateTime.utc(2027, 6, 1, 12, 0);
    final card = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Future Card',
      answer: 'Future Answer',
      dueDate: futureDue,
      stability: 12.5,
      difficulty: 4.1,
      reps: 5,
      state: CardState.review,
    );

    final dueArgs = StudySessionArgs(deckId: deck.id, mode: StudyMode.due);
    final dueSub = container.listen(
      studySessionControllerProvider(dueArgs),
      (_, _) {},
    );
    await container
        .read(studySessionControllerProvider(dueArgs).notifier)
        .loadSession();
    final dueState = container.read(studySessionControllerProvider(dueArgs));
    expect(dueState.status, StudySessionStatus.empty);
    expect(dueState.isEmptyDeck, isFalse);
    dueSub.close();

    final allArgs = StudySessionArgs(deckId: deck.id, mode: StudyMode.all);
    final allSub = container.listen(
      studySessionControllerProvider(allArgs),
      (_, _) {},
    );
    final allController = container.read(
      studySessionControllerProvider(allArgs).notifier,
    );
    await allController.loadSession();

    // Merely viewing in Study All does NOT alter scheduling fields.
    final loaded = await cardRepo.getCardById(card.id);
    expect(loaded!.dueDate.toUtc(), futureDue);
    expect(loaded.stability, 12.5);
    expect(loaded.difficulty, 4.1);
    expect(loaded.reps, 5);
    expect(loaded.state, CardState.review);

    allSub.close();
  });

  test('handles deleted card safely during active session', () async {
    final deck = await deckRepo.createDeck(name: 'Deleted Card Deck');
    final card = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Will disappear',
      answer: 'Oops',
    );

    final args = StudySessionArgs(deckId: deck.id, mode: StudyMode.due);
    final sub = container.listen(
      studySessionControllerProvider(args),
      (_, _) {},
    );
    final controller = container.read(
      studySessionControllerProvider(args).notifier,
    );
    await controller.loadSession();

    await cardRepo.deleteCard(card.id);
    controller.revealAnswer();
    final ok = await controller.submitRating(ReviewRating.good);
    expect(ok, isFalse);

    final state = container.read(studySessionControllerProvider(args));
    expect(state.reviewedCount, 0);
    expect(state.lastSubmissionError, isNotNull);
    expect(state.isSubmitting, isFalse);

    sub.close();
  });
}
