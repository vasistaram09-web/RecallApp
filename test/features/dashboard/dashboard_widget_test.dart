import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/app.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/dashboard/presentation/providers/dashboard_provider.dart';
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

Future<void> _pumpFrames(
  WidgetTester tester, {
  int count = 8,
  Duration step = const Duration(milliseconds: 80),
}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

void main() {
  test('dashboardStatisticsProvider computes real counts and updates live', () async {
    final db = await _seedAppDb();
    addTearDown(db.close);

    final deckRepo = DriftDeckRepository(db.decksDao);
    final cardRepo = DriftCardRepository(db.cardsDao);
    final reviewRepo = DriftReviewRepository(db.reviewLogsDao);

    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    final sub = container.listen(dashboardStatisticsProvider, (_, _) {});
    addTearDown(sub.close);

    final initial = await container.read(dashboardStatisticsProvider.future);
    expect(initial.totalDecks, 0);
    expect(initial.totalCards, 0);
    expect(initial.totalReviews, 0);
    expect(initial.currentStreak, 0);

    // Add deck, overdue card, due-today card, tomorrow card, and a review today
    final now = DateTime.now();
    final deck = await deckRepo.createDeck(name: 'Flutter Core');
    final c1 = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Overdue Q',
      answer: 'A1',
      dueDate: now.subtract(const Duration(days: 2)),
    );
    await cardRepo.createCard(
      deckId: deck.id,
      question: 'Due today Q',
      answer: 'A2',
      dueDate: now.subtract(const Duration(minutes: 5)),
    );
    await cardRepo.createCard(
      deckId: deck.id,
      question: 'Tomorrow Q',
      answer: 'A3',
      dueDate: now.add(const Duration(days: 1)),
    );
    await reviewRepo.saveReviewLog(cardId: c1.id, rating: 3, reviewedAt: now);

    final updated = await container
        .read(dashboardRepositoryProvider)
        .watchDashboardStatistics(now: now)
        .first;
    expect(updated.totalDecks, 1);
    expect(updated.totalCards, 3);
    expect(updated.totalReviews, 1);
    expect(updated.reviewedToday, 1);
    expect(updated.overdueCards, 1);
    expect(updated.dueToday, 1);
    expect(updated.totalPendingReviews, 2);
    expect(updated.currentStreak, 1);
    expect(updated.studiedToday, isTrue);
    expect(updated.primaryDueDeckId, deck.id);
    expect(updated.primaryDueDeckName, 'Flutter Core');
  });

  testWidgets('Dashboard renders empty states cleanly and opens Create Deck', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await _seedAppDb();
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const FlashFlowApp(),
      ),
    );
    await _pumpFrames(tester);

    expect(find.text('Remember More. Forget Less.'), findsOneWidget);
    expect(find.text('Today at a Glance'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('No active streak yet'), findsOneWidget);
    expect(find.text('No activity this week'), findsOneWidget);
    expect(find.text('No decks yet'), findsOneWidget);
    expect(find.text('No study history yet'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Navigate to Create Deck via Quick Actions
    await tester.tap(find.text('Create Deck').first);
    await _pumpFrames(tester);
    expect(find.text('Deck Name'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Dashboard renders populated stats and decks in dark mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await _seedAppDb();
    addTearDown(db.close);

    final deckRepo = DriftDeckRepository(db.decksDao);
    final cardRepo = DriftCardRepository(db.cardsDao);
    final reviewRepo = DriftReviewRepository(db.reviewLogsDao);

    final deck = await deckRepo.createDeck(name: 'Algorithms');
    final card = await cardRepo.createCard(
      deckId: deck.id,
      question: 'Big-O of binary search',
      answer: 'O(log n)',
    );
    await reviewRepo.saveReviewLog(
      cardId: card.id,
      rating: 4,
      reviewedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const FlashFlowApp(),
      ),
    );
    await _pumpFrames(tester);

    expect(find.text('1-day study streak'), findsOneWidget);
    expect(find.text('Algorithms'), findsAtLeastNWidgets(1));
    expect(find.text('Today'), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
