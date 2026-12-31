import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/theme/theme.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/analytics/domain/analytics_models.dart';
import 'package:flashflow/features/analytics/presentation/analytics_screen.dart';
import 'package:flashflow/features/analytics/presentation/providers/analytics_providers.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/decks/data/drift_deck_repository.dart';
import 'package:flashflow/features/reviews/data/drift_review_repository.dart';

Future<void> _pumpFrames(
  WidgetTester tester, {
  int count = 6,
  Duration step = const Duration(milliseconds: 60),
}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

void main() {
  test(
    'analyticsRawDataProvider aggregates real SQLite data accurately',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final deckRepo = DriftDeckRepository(db.decksDao);
      final cardRepo = DriftCardRepository(db.cardsDao);
      final reviewRepo = DriftReviewRepository(db.reviewLogsDao);

      final deck = await deckRepo.createDeck(name: 'Systems');
      final now = DateTime.now();
      final c1 = await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q1',
        answer: 'A1',
        state: CardState.review,
        stability: 10.0,
        difficulty: 4.0,
        reps: 3,
        lapses: 1,
        dueDate: now.subtract(const Duration(days: 2)),
      );
      await cardRepo.createCard(
        deckId: deck.id,
        question: 'Q2',
        answer: 'A2',
        state: CardState.newCard,
        dueDate: now.add(const Duration(days: 1)),
      );
      await reviewRepo.saveReviewLog(cardId: c1.id, rating: 3, reviewedAt: now);
      await reviewRepo.saveReviewLog(cardId: c1.id, rating: 1, reviewedAt: now);

      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final sub = container.listen(analyticsRawDataProvider, (_, _) {});
      addTearDown(sub.close);

      final raw = await container.read(analyticsRawDataProvider.future);
      expect(raw.reviewEvents.length, 2);
      expect(raw.memoryInsights.totalCards, 2);
      expect(raw.memoryInsights.newCount, 1);
      expect(raw.memoryInsights.reviewCount, 1);
      expect(raw.memoryInsights.trackedMemoryCount, 1);
      expect(raw.memoryInsights.averageStability, closeTo(10.0, 0.001));
      expect(raw.memoryInsights.averageDifficulty, closeTo(4.0, 0.001));
      expect(raw.memoryInsights.cardsWithLapses, 1);
      expect(raw.memoryInsights.totalReps, 3);
      expect(raw.deckStats.single.name, 'Systems');
      expect(raw.deckStats.single.totalReviews, 2);
      expect(raw.deckStats.single.cardsWithLapses, 1);
    },
  );

  testWidgets(
    'AnalyticsScreen renders empty states and switches period cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 4400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const AnalyticsScreen(),
          ),
        ),
      );
      await _pumpFrames(tester);

      expect(find.text('Analytics'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('No review activity yet'), findsOneWidget);
      expect(find.text('No ratings in this period'), findsOneWidget);
      expect(find.text('Memory Insights'), findsOneWidget);
      expect(find.text('Upcoming Workload Forecast'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch period to 30 Days & All Time
      await tester.tap(find.text('30 Days'));
      await _pumpFrames(tester, count: 3);
      await tester.tap(find.text('All Time'));
      await _pumpFrames(tester, count: 3);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('AnalyticsScreen renders charts with real data in dark theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final deckRepo = DriftDeckRepository(db.decksDao);
    final cardRepo = DriftCardRepository(db.cardsDao);
    final reviewRepo = DriftReviewRepository(db.reviewLogsDao);

    final deck = await deckRepo.createDeck(name: 'Flutter');
    final now = DateTime.now();
    final c1 = await cardRepo.createCard(
      deckId: deck.id,
      question: 'State management',
      answer: 'Riverpod',
      state: CardState.review,
      stability: 8.5,
      difficulty: 4.5,
      reps: 4,
      dueDate: now,
    );
    await reviewRepo.saveReviewLog(cardId: c1.id, rating: 3, reviewedAt: now);
    await reviewRepo.saveReviewLog(
      cardId: c1.id,
      rating: 4,
      reviewedAt: now.subtract(const Duration(days: 1)),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.dark, home: const AnalyticsScreen()),
      ),
    );
    await _pumpFrames(tester);

    expect(find.text('8.5d'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('AnalyticsScreen renders error state when stream fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          analyticsRawDataProvider.overrideWith(
            (ref) => Stream<AnalyticsRawData>.error(Exception('DB failure')),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AnalyticsScreen(),
        ),
      ),
    );
    await _pumpFrames(tester);

    expect(find.text('Unable to load analytics'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
