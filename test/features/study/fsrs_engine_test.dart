import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'package:flashflow/features/cards/domain/card_state.dart';
import 'package:flashflow/features/cards/domain/study_card.dart';
import 'package:flashflow/features/study/domain/fsrs_card_converter.dart';
import 'package:flashflow/features/study/domain/fsrs_config.dart';
import 'package:flashflow/features/study/domain/fsrs_engine.dart';
import 'package:flashflow/features/study/domain/fsrs_exception.dart';
import 'package:flashflow/features/study/domain/review_rating.dart';

StudyCard _newCard({int id = 1, DateTime? createdAt}) {
  final ts = createdAt ?? DateTime.utc(2026, 12, 26, 9, 0);
  return StudyCard(
    id: id,
    deckId: 1,
    question: 'What is spaced repetition?',
    answer: 'Reviewing information at increasing intervals.',
    createdAt: ts,
    updatedAt: ts,
    dueDate: ts,
  );
}

void main() {
  final baseTime = DateTime.utc(2026, 12, 26, 9, 0);
  late FsrsEngine engine;

  setUp(() {
    engine = FsrsEngine(
      config: FsrsConfig(
        desiredRetention: 0.9,
        enableFuzzing: false,
      ),
    );
  });

  group('FsrsConfig validation', () {
    test('rejects invalid retention, max interval, parameters, and steps', () {
      expect(
        () => FsrsConfig(desiredRetention: 0.0),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.invalidConfig,
          ),
        ),
      );
      expect(
        () => FsrsConfig(desiredRetention: 1.0),
        throwsA(isA<FsrsSchedulingException>()),
      );
      expect(
        () => FsrsConfig(maximumInterval: 0),
        throwsA(isA<FsrsSchedulingException>()),
      );
      expect(
        () => FsrsConfig(parameters: [1.0, 2.0]),
        throwsA(isA<FsrsSchedulingException>()),
      );
      final badParams = List<double>.from(fsrs.defaultParameters);
      badParams[0] = -1.0;
      expect(
        () => FsrsConfig(parameters: badParams),
        throwsA(isA<FsrsSchedulingException>()),
      );
      expect(
        () => FsrsConfig(learningSteps: const [Duration.zero]),
        throwsA(isA<FsrsSchedulingException>()),
      );
      expect(
        () => FsrsConfig(relearningSteps: const [Duration(seconds: -5)]),
        throwsA(isA<FsrsSchedulingException>()),
      );
    });
  });

  group('ReviewRating mapping', () {
    test('maps valid integers 1..4 and rejects invalid grades', () {
      expect(ReviewRating.fromValue(1), ReviewRating.again);
      expect(ReviewRating.fromValue(2), ReviewRating.hard);
      expect(ReviewRating.fromValue(3), ReviewRating.good);
      expect(ReviewRating.fromValue(4), ReviewRating.easy);

      expect(ReviewRating.again.fsrsRating, fsrs.Rating.again);
      expect(ReviewRating.easy.fsrsRating, fsrs.Rating.easy);

      expect(
        () => ReviewRating.fromValue(0),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.invalidRating,
          ),
        ),
      );
      expect(
        () => ReviewRating.fromValue(5),
        throwsA(isA<FsrsSchedulingException>()),
      );
    });
  });

  group('New card scheduling', () {
    test('produces exact FSRS initial metrics and monotonic ordering', () {
      final card = _newCard(createdAt: baseTime);
      final previews = engine.previewAllRatings(card, reviewDateTime: baseTime);

      final again = previews[ReviewRating.again]!;
      final hard = previews[ReviewRating.hard]!;
      final good = previews[ReviewRating.good]!;
      final easy = previews[ReviewRating.easy]!;

      // Exact initial stability matches fsrs.defaultParameters[0..3]
      expect(
        again.updatedCard.stability,
        closeTo(fsrs.defaultParameters[0], 1e-6),
      );
      expect(
        hard.updatedCard.stability,
        closeTo(fsrs.defaultParameters[1], 1e-6),
      );
      expect(
        good.updatedCard.stability,
        closeTo(fsrs.defaultParameters[2], 1e-6),
      );
      expect(
        easy.updatedCard.stability,
        closeTo(fsrs.defaultParameters[3], 1e-6),
      );

      // Stability strictly increases with rating
      expect(again.updatedCard.stability, lessThan(hard.updatedCard.stability));
      expect(hard.updatedCard.stability, lessThan(good.updatedCard.stability));
      expect(good.updatedCard.stability, lessThan(easy.updatedCard.stability));

      // Difficulty strictly decreases with rating and stays in [1, 10]
      expect(
        again.updatedCard.difficulty,
        greaterThan(hard.updatedCard.difficulty),
      );
      expect(
        hard.updatedCard.difficulty,
        greaterThan(good.updatedCard.difficulty),
      );
      expect(
        good.updatedCard.difficulty,
        greaterThan(easy.updatedCard.difficulty),
      );
      for (final result in previews.values) {
        expect(result.updatedCard.difficulty, inInclusiveRange(1.0, 10.0));
        expect(result.updatedCard.reps, 1);
        expect(result.updatedCard.lapses, 0);
        expect(result.elapsedDays, 0);
        expect(result.retrievabilityBefore, 0.0);
        expect(result.retrievabilityAfter, closeTo(1.0, 1e-6));
      }

      // Default learningSteps = [1m, 10m]
      expect(again.updatedCard.state, CardState.learning);
      expect(again.nextStep, 0);
      expect(again.scheduledInterval, const Duration(minutes: 1));
      expect(again.updatedCard.dueDate, baseTime.add(const Duration(minutes: 1)));

      expect(hard.updatedCard.state, CardState.learning);
      expect(hard.nextStep, 0);
      expect(hard.scheduledInterval, const Duration(minutes: 5, seconds: 30));

      expect(good.updatedCard.state, CardState.learning);
      expect(good.nextStep, 1);
      expect(good.scheduledInterval, const Duration(minutes: 10));

      expect(easy.updatedCard.state, CardState.review);
      expect(easy.nextStep, isNull);
      expect(easy.scheduledDays, greaterThanOrEqualTo(1));
      expect(
        easy.updatedCard.dueDate,
        baseTime.add(Duration(days: easy.scheduledDays)),
      );
    });

    test('converts local DateTime to UTC cleanly', () {
      final card = _newCard(createdAt: baseTime);
      final localTime = DateTime(2026, 12, 26, 14, 30);

      final result = engine.scheduleNewCard(
        card,
        ReviewRating.easy,
        reviewDateTime: localTime,
      );

      expect(result.reviewedAt.isUtc, isTrue);
      expect(result.updatedCard.dueDate.isUtc, isTrue);
      expect(result.reviewedAt, localTime.toUtc());
    });
  });

  group('Repeated reviews and lapses', () {
    test('graduates Good -> Good and grows stability across review cycles', () {
      var card = _newCard(createdAt: baseTime);

      // Step 0 -> Step 1 (learning)
      final r1 = engine.scheduleNewCard(
        card,
        ReviewRating.good,
        reviewDateTime: baseTime,
      );
      expect(r1.updatedCard.state, CardState.learning);
      expect(r1.nextStep, 1);

      // Step 1 -> Review (graduated)
      final t2 = r1.updatedCard.dueDate;
      final r2 = engine.reviewCard(
        r1.updatedCard,
        ReviewRating.good,
        reviewDateTime: t2,
        lastReview: r1.reviewedAt,
        currentStep: r1.nextStep,
      );
      expect(r2.updatedCard.state, CardState.review);
      expect(r2.nextStep, isNull);
      expect(r2.updatedCard.reps, 2);
      expect(r2.scheduledDays, greaterThanOrEqualTo(1));

      // Next scheduled review: stability and interval must grow substantially
      final t3 = r2.updatedCard.dueDate;
      final r3 = engine.reviewCard(
        r2.updatedCard,
        ReviewRating.good,
        reviewDateTime: t3,
        lastReview: r2.reviewedAt,
      );
      expect(r3.updatedCard.state, CardState.review);
      expect(r3.updatedCard.reps, 3);
      expect(r3.elapsedDays, r2.scheduledDays);
      expect(r3.updatedCard.stability, greaterThan(r2.updatedCard.stability));
      expect(r3.scheduledDays, greaterThan(r2.scheduledDays));
      expect(r3.retrievabilityBefore, inInclusiveRange(0.7, 0.99));

      // Compare Hard / Good / Easy on the same mature review card
      final compareTime = r3.updatedCard.dueDate;
      final hard = engine.reviewCard(
        r3.updatedCard,
        ReviewRating.hard,
        reviewDateTime: compareTime,
        lastReview: r3.reviewedAt,
      );
      final good = engine.reviewCard(
        r3.updatedCard,
        ReviewRating.good,
        reviewDateTime: compareTime,
        lastReview: r3.reviewedAt,
      );
      final easy = engine.reviewCard(
        r3.updatedCard,
        ReviewRating.easy,
        reviewDateTime: compareTime,
        lastReview: r3.reviewedAt,
      );
      expect(hard.updatedCard.stability, lessThan(good.updatedCard.stability));
      expect(good.updatedCard.stability, lessThan(easy.updatedCard.stability));
      expect(hard.scheduledDays, lessThanOrEqualTo(good.scheduledDays));
      expect(good.scheduledDays, lessThanOrEqualTo(easy.scheduledDays));
    });

    test('Again on a Review card triggers lapse and relearning', () {
      final first = engine.scheduleNewCard(
        _newCard(createdAt: baseTime),
        ReviewRating.easy,
        reviewDateTime: baseTime,
      );
      expect(first.updatedCard.state, CardState.review);
      expect(first.updatedCard.lapses, 0);

      final lapsedAt = first.updatedCard.dueDate;
      final lapse = engine.reviewCard(
        first.updatedCard,
        ReviewRating.again,
        reviewDateTime: lapsedAt,
        lastReview: first.reviewedAt,
      );

      expect(lapse.updatedCard.state, CardState.relearning);
      expect(lapse.nextStep, 0);
      expect(lapse.updatedCard.lapses, 1);
      expect(lapse.updatedCard.reps, 2);
      expect(lapse.updatedCard.stability, lessThan(first.updatedCard.stability));
      expect(
        lapse.updatedCard.difficulty,
        greaterThan(first.updatedCard.difficulty),
      );
      expect(lapse.scheduledInterval, const Duration(minutes: 10));
    });

    test('higher desiredRetention produces shorter review intervals', () {
      final strictEngine = FsrsEngine(
        config: FsrsConfig(desiredRetention: 0.96, enableFuzzing: false),
      );
      final relaxedEngine = FsrsEngine(
        config: FsrsConfig(desiredRetention: 0.80, enableFuzzing: false),
      );

      final card = _newCard(createdAt: baseTime);
      final strict = strictEngine.scheduleNewCard(
        card,
        ReviewRating.easy,
        reviewDateTime: baseTime,
      );
      final relaxed = relaxedEngine.scheduleNewCard(
        card,
        ReviewRating.easy,
        reviewDateTime: baseTime,
      );

      expect(strict.scheduledDays, lessThan(relaxed.scheduledDays));
    });

    test('retrievability decays as elapsed days increase', () {
      final reviewed = engine.scheduleNewCard(
        _newCard(createdAt: baseTime),
        ReviewRating.easy,
        reviewDateTime: baseTime,
      );

      final day0 = engine.getRetrievability(
        reviewed.updatedCard,
        currentDateTime: baseTime,
        lastReview: baseTime,
      );
      final day10 = engine.getRetrievability(
        reviewed.updatedCard,
        currentDateTime: baseTime.add(const Duration(days: 10)),
        lastReview: baseTime,
      );
      final day40 = engine.getRetrievability(
        reviewed.updatedCard,
        currentDateTime: baseTime.add(const Duration(days: 40)),
        lastReview: baseTime,
      );

      expect(day0, closeTo(1.0, 1e-6));
      expect(day10, lessThan(day0));
      expect(day40, lessThan(day10));
      expect(day40, greaterThan(0.0));
    });
  });

  group('Error handling', () {
    test('rejects review timestamps earlier than previous review', () {
      final reviewed = engine.scheduleNewCard(
        _newCard(createdAt: baseTime),
        ReviewRating.easy,
        reviewDateTime: baseTime,
      );

      expect(
        () => engine.reviewCard(
          reviewed.updatedCard,
          ReviewRating.good,
          reviewDateTime: baseTime.subtract(const Duration(minutes: 5)),
          lastReview: baseTime,
        ),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.invalidDate,
          ),
        ),
      );
    });

    test('rejects scheduleNewCard on an already-reviewed card', () {
      final reviewed = engine.scheduleNewCard(
        _newCard(createdAt: baseTime),
        ReviewRating.good,
        reviewDateTime: baseTime,
      );

      expect(
        () => engine.scheduleNewCard(reviewed.updatedCard, ReviewRating.good),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.invalidState,
          ),
        ),
      );
    });

    test('rejects corrupted non-new card memory state', () {
      final corrupted = _newCard(createdAt: baseTime).copyWith(
        state: CardState.review,
        reps: 2,
        stability: 0.0,
        difficulty: 0.0,
      );

      expect(
        () => FsrsCardConverter.toFsrsCard(corrupted),
        throwsA(
          isA<FsrsSchedulingException>().having(
            (e) => e.code,
            'code',
            FsrsErrorCode.invalidState,
          ),
        ),
      );

      final outOfRangeDifficulty = _newCard(createdAt: baseTime).copyWith(
        state: CardState.review,
        reps: 2,
        stability: 5.0,
        difficulty: 12.0,
      );

      expect(
        () => FsrsCardConverter.toFsrsCard(outOfRangeDifficulty),
        throwsA(isA<FsrsSchedulingException>()),
      );
    });
  });
}
