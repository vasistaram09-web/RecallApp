import 'package:flutter_test/flutter_test.dart';

import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/cards/domain/study_card.dart';
import 'package:flashflow/features/study/domain/study_mode.dart';
import 'package:flashflow/features/study/domain/study_session_state.dart';

void main() {
  group('StudyMode.fromQueryParam', () {
    test('parses due and all safely with due default', () {
      expect(StudyMode.fromQueryParam('all'), StudyMode.all);
      expect(StudyMode.fromQueryParam('ALL'), StudyMode.all);
      expect(StudyMode.fromQueryParam('due'), StudyMode.due);
      expect(StudyMode.fromQueryParam(null), StudyMode.due);
      expect(StudyMode.fromQueryParam('unknown'), StudyMode.due);
    });
  });

  group('selectCardsForStudy', () {
    final now = DateTime.utc(2026, 12, 26, 12, 0);
    final overdue = StudyCard(
      id: 2,
      deckId: 1,
      question: 'Overdue',
      answer: 'A2',
      createdAt: now,
      updatedAt: now,
      dueDate: now.subtract(const Duration(days: 2)),
      state: CardState.review,
      stability: 5.0,
      difficulty: 4.0,
      reps: 3,
    );
    final dueNow = StudyCard(
      id: 1,
      deckId: 1,
      question: 'Due now',
      answer: 'A1',
      createdAt: now,
      updatedAt: now,
      dueDate: now,
      state: CardState.newCard,
    );
    final future = StudyCard(
      id: 3,
      deckId: 1,
      question: 'Future',
      answer: 'A3',
      createdAt: now,
      updatedAt: now,
      dueDate: now.add(const Duration(days: 5)),
      state: CardState.review,
      stability: 10.0,
      difficulty: 3.5,
      reps: 4,
    );

    test('due mode selects only due and overdue cards ordered oldest-first', () {
      final selected = selectCardsForStudy(
        [future, dueNow, overdue],
        StudyMode.due,
        asOf: now,
      );
      expect(selected, [overdue, dueNow]);
    });

    test('all mode includes every card without mutating scheduling data', () {
      final selected = selectCardsForStudy(
        [future, dueNow, overdue],
        StudyMode.all,
        asOf: now,
      );
      expect(selected, [overdue, dueNow, future]);
      expect(selected.last.stability, 10.0);
      expect(selected.last.difficulty, 3.5);
      expect(selected.last.reps, 4);
      expect(selected.last.dueDate, future.dueDate);
    });

    test('returns empty unmodifiable list when deck has no cards', () {
      final selected = selectCardsForStudy(const [], StudyMode.due, asOf: now);
      expect(selected, isEmpty);
      expect(() => selected.add(dueNow), throwsUnsupportedError);
    });
  });

  group('StudySessionState & Summary calculations', () {
    final start = DateTime.utc(2026, 12, 26, 10, 0, 0);
    final end = DateTime.utc(2026, 12, 26, 10, 2, 35);

    test('empty state computes zero progress and zero display card number', () {
      const state = StudySessionState(
        status: StudySessionStatus.empty,
        deckId: 1,
      );
      expect(state.totalCards, 0);
      expect(state.remainingCount, 0);
      expect(state.displayCardNumber, 0);
      expect(state.progress, 0.0);
      expect(state.currentCard, isNull);
    });

    test('summary computes accurate duration and completion progress', () {
      final summary = StudySessionSummary(
        deckId: 1,
        deckName: 'Dart',
        mode: StudyMode.due,
        totalCards: 4,
        reviewedCount: 4,
        againCount: 1,
        hardCount: 0,
        goodCount: 2,
        easyCount: 1,
        startedAt: start,
        completedAt: end,
      );
      expect(summary.duration, const Duration(minutes: 2, seconds: 35));
      expect(summary.completionProgress, 1.0);
      expect(
        summary.againCount +
            summary.hardCount +
            summary.goodCount +
            summary.easyCount,
        summary.reviewedCount,
      );
    });

    test('duration formatter and interval formatter produce clean labels', () {
      expect(formatSessionDuration(const Duration(seconds: 42)), '42s');
      expect(formatSessionDuration(const Duration(minutes: 3)), '3m');
      expect(
        formatSessionDuration(const Duration(minutes: 2, seconds: 35)),
        '2m 35s',
      );
      expect(
        formatSessionDuration(const Duration(hours: 1, minutes: 15)),
        '1h 15m',
      );

      expect(formatScheduledInterval(const Duration(seconds: 30)), '<1m');
      expect(formatScheduledInterval(const Duration(minutes: 10)), '10m');
      expect(formatScheduledInterval(const Duration(hours: 5)), '5h');
      expect(formatScheduledInterval(const Duration(days: 4)), '4d');
      expect(formatScheduledInterval(const Duration(days: 60)), '2mo');
    });
  });
}
