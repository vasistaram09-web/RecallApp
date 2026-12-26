import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/app.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/cards/data/drift_card_repository.dart';
import 'package:flashflow/features/decks/data/drift_deck_repository.dart';
import 'package:flashflow/features/onboarding/domain/onboarding_state.dart';
import 'package:flashflow/features/reviews/data/drift_review_repository.dart';
import 'package:flashflow/features/settings/data/drift_settings_repository.dart';
import 'package:flashflow/features/study/domain/voice_language.dart';
import 'package:flashflow/features/study/domain/voice_state.dart';
import 'package:flashflow/features/study/providers/voice_assistant_controller.dart';
import 'package:flashflow/features/study/services/stt_service.dart';
import 'package:flashflow/features/study/services/tts_service.dart';

class _NoOpTts implements TtsService {
  @override
  void setStatusListener(
    void Function(TtsStatus status, String? message)? listener,
  ) {}
  @override
  Future<bool> initialize() async => true;
  @override
  Future<bool> isLanguageAvailable(VoiceLanguage language) async => true;
  @override
  Future<bool> setLanguage(VoiceLanguage language) async => true;
  @override
  Future<void> speak(String text) async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

class _NoOpStt implements SttService {
  @override
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async => true;
  @override
  Future<bool> hasPermission() async => false;
  @override
  Future<bool> startListening({
    required VoiceLanguage language,
    required void Function(String recognizedWords, bool isFinal) onResult,
  }) async => false;
  @override
  Future<void> stopListening() async {}
  @override
  Future<void> cancel() async {}
  @override
  Future<void> dispose() async {}
}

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
  late AppDatabase db;

  setUp(() async {
    db = await _seedAppDb();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'deck details -> study due cards -> reveal -> rate all -> completion screen',
    (tester) async {
      final deckRepo = DriftDeckRepository(db.decksDao);
      final cardRepo = DriftCardRepository(db.cardsDao);
      final reviewRepo = DriftReviewRepository(db.reviewLogsDao);

      final deck = await deckRepo.createDeck(name: 'Flutter Basics');
      await cardRepo.createCard(
        deckId: deck.id,
        question: 'What is a StatelessWidget?',
        answer: 'A widget that describes part of the UI without mutable state.',
      );
      await cardRepo.createCard(
        deckId: deck.id,
        question: 'What is Riverpod?',
        answer: 'A reactive state-management and dependency-injection library.',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            ttsServiceProvider.overrideWithValue(_NoOpTts()),
            sttServiceProvider.overrideWithValue(_NoOpStt()),
          ],
          child: const FlashFlowApp(),
        ),
      );
      await _pumpFrames(tester);

      // Navigate to Decks -> Flutter Basics -> Study Due Cards
      await tester.tap(find.text('Decks'));
      await _pumpFrames(tester);
      await tester.tap(find.text('Flutter Basics'));
      await _pumpFrames(tester);
      await tester.tap(find.text('Study Due Cards'));
      await _pumpFrames(tester);

      // Question visible first, answer hidden, rating buttons hidden
      expect(find.text('What is a StatelessWidget?'), findsOneWidget);
      expect(
        find.text(
          'A widget that describes part of the UI without mutable state.',
        ),
        findsNothing,
      );
      expect(find.text('Show Answer'), findsOneWidget);
      expect(find.text('Good'), findsNothing);

      // Reveal answer -> 4 rating buttons appear
      await tester.tap(find.text('Show Answer'));
      await _pumpFrames(tester);
      expect(
        find.text(
          'A widget that describes part of the UI without mutable state.',
        ),
        findsOneWidget,
      );
      expect(find.text('Again'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);

      // Rate first card Good
      await tester.tap(find.text('Good'));
      await _pumpFrames(tester);
      expect(find.text('What is Riverpod?'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);

      // Reveal and rate second card Easy
      await tester.tap(find.text('Show Answer'));
      await _pumpFrames(tester);
      await tester.tap(find.text('Easy'));
      await _pumpFrames(tester, count: 10);

      // Completion screen with accurate counts
      expect(find.text('Session Complete'), findsOneWidget);
      expect(find.text('Great work!'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Study Again'), findsOneWidget);
      expect(find.text('Return to Deck'), findsOneWidget);
      expect(find.text('Return to Today'), findsOneWidget);

      // Verify SQLite persisted both reviews
      expect(await reviewRepo.getTotalReviewCount(), 2);

      // Unmount tree and flush Drift timers before tearDown
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('empty deck shows Add Card CTA and exit confirmation protects progress',
      (tester) async {
    final deckRepo = DriftDeckRepository(db.decksDao);
    final cardRepo = DriftCardRepository(db.cardsDao);

    await deckRepo.createDeck(name: 'Empty Deck');
    final activeDeck = await deckRepo.createDeck(name: 'Exit Test Deck');
    await cardRepo.createCard(
      deckId: activeDeck.id,
      question: 'A very long question ' * 12,
      answer: 'A very long answer ' * 16,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          ttsServiceProvider.overrideWithValue(_NoOpTts()),
          sttServiceProvider.overrideWithValue(_NoOpStt()),
        ],
        child: const FlashFlowApp(),
      ),
    );
    await _pumpFrames(tester);

    // Check Empty Deck
    await tester.tap(find.text('Decks'));
    await _pumpFrames(tester);
    await tester.tap(find.text('Empty Deck'));
    await _pumpFrames(tester);
    await tester.tap(find.text('Study Session'));
    await _pumpFrames(tester);
    expect(find.text('No flashcards in this deck'), findsOneWidget);
    expect(find.text('Add Card'), findsOneWidget);

    // Go back to Decks -> Exit Test Deck -> Study Due Cards
    await tester.tap(find.byTooltip('Exit study session'));
    await _pumpFrames(tester, count: 14);
    await tester.tap(find.byType(BackButton).first);
    await _pumpFrames(tester, count: 12);
    await tester.tap(find.text('Exit Test Deck'));
    await _pumpFrames(tester);
    await tester.tap(find.text('Study Due Cards'));
    await _pumpFrames(tester);

    // Reveal long card without overflow
    await tester.tap(find.text('Show Answer'));
    await _pumpFrames(tester);
    expect(tester.takeException(), isNull);

    // Exit confirmation dialog
    await tester.tap(find.byTooltip('Exit study session'));
    await _pumpFrames(tester);
    expect(find.text('End study session?'), findsOneWidget);
    await tester.tap(find.text('Keep Studying'));
    await _pumpFrames(tester);
    expect(find.text('End study session?'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
