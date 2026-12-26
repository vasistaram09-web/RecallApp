import 'package:fsrs/fsrs.dart' as fsrs;

import '../../cards/domain/card_state.dart';
import '../../cards/domain/study_card.dart';
import 'fsrs_exception.dart';

/// Converts between FlashFlow's persisted [StudyCard] model and the
/// `fsrs` package's [fsrs.Card] model (which operates strictly in UTC).
abstract final class FsrsCardConverter {
  /// Maps FlashFlow's [CardState] to [fsrs.State].
  ///
  /// Note: `fsrs: 2.0.1` represents brand-new unreviewed cards as
  /// [fsrs.State.learning] with `stability == null` and `difficulty == null`.
  static fsrs.State toFsrsState(CardState state) {
    return switch (state) {
      CardState.newCard => fsrs.State.learning,
      CardState.learning => fsrs.State.learning,
      CardState.review => fsrs.State.review,
      CardState.relearning => fsrs.State.relearning,
    };
  }

  /// Maps [fsrs.State] back to FlashFlow's persisted [CardState].
  static CardState fromFsrsState(fsrs.State state) {
    return switch (state) {
      fsrs.State.learning => CardState.learning,
      fsrs.State.review => CardState.review,
      fsrs.State.relearning => CardState.relearning,
    };
  }

  /// Builds a brand-new [fsrs.Card] ready for its first review.
  static fsrs.Card createNewFsrsCard({
    required int cardId,
    DateTime? dueDate,
  }) {
    return fsrs.Card(
      cardId: cardId,
      state: fsrs.State.learning,
      step: 0,
      due: (dueDate ?? DateTime.now()).toUtc(),
    );
  }

  /// Converts a persisted [StudyCard] into an [fsrs.Card].
  ///
  /// Pass [lastReview] (loaded from the latest `ReviewLog.reviewedAt`) when
  /// available so FSRS computes elapsed days and retrievability accurately.
  ///
  /// Pass [currentStep] when the caller tracks the learning/relearning step
  /// in memory; otherwise the converter infers a safe step using
  /// [learningSteps] / [relearningSteps] because Module 2's `cards` table
  /// does not yet include a dedicated `step` column.
  static fsrs.Card toFsrsCard(
    StudyCard card, {
    DateTime? lastReview,
    int? currentStep,
    List<Duration> learningSteps = const [
      Duration(minutes: 1),
      Duration(minutes: 10),
    ],
    List<Duration> relearningSteps = const [
      Duration(minutes: 10),
    ],
  }) {
    if (card.stability < 0 ||
        card.stability.isNaN ||
        card.difficulty < 0 ||
        card.difficulty.isNaN) {
      throw FsrsSchedulingException(
        'Card #${card.id} has invalid memory state '
        '(stability=${card.stability}, difficulty=${card.difficulty}).',
        code: FsrsErrorCode.invalidState,
      );
    }

    final dueUtc = card.dueDate.toUtc();
    final lastReviewUtc = lastReview?.toUtc();

    final isUnreviewedNew =
        card.state == CardState.newCard &&
        card.reps == 0 &&
        card.stability == 0.0 &&
        card.difficulty == 0.0;

    if (isUnreviewedNew) {
      return createNewFsrsCard(cardId: card.id, dueDate: dueUtc);
    }

    // Previously reviewed cards must carry valid positive stability and
    // difficulty within FSRS bounds so Scheduler never hits null/invalid math.
    if (card.stability <= 0.0 || card.difficulty <= 0.0) {
      throw FsrsSchedulingException(
        'Card #${card.id} in state ${card.state.name} (reps=${card.reps}) '
        'is missing valid FSRS memory parameters '
        '(stability=${card.stability}, difficulty=${card.difficulty}).',
        code: FsrsErrorCode.invalidState,
      );
    }
    if (card.difficulty < fsrs.minDifficulty ||
        card.difficulty > fsrs.maxDifficulty) {
      throw FsrsSchedulingException(
        'Card #${card.id} difficulty (${card.difficulty}) must be in '
        '[${fsrs.minDifficulty}, ${fsrs.maxDifficulty}].',
        code: FsrsErrorCode.invalidState,
      );
    }

    final fsrsState = toFsrsState(card.state);
    final int? resolvedStep;

    switch (fsrsState) {
      case fsrs.State.review:
        resolvedStep = null;
      case fsrs.State.learning:
        resolvedStep = _resolveStep(
          explicitStep: currentStep,
          steps: learningSteps,
          dueUtc: dueUtc,
          lastReviewUtc: lastReviewUtc,
        );
      case fsrs.State.relearning:
        resolvedStep = _resolveStep(
          explicitStep: currentStep,
          steps: relearningSteps,
          dueUtc: dueUtc,
          lastReviewUtc: lastReviewUtc,
        );
    }

    return fsrs.Card(
      cardId: card.id,
      state: fsrsState,
      step: resolvedStep,
      stability: card.stability,
      difficulty: card.difficulty,
      due: dueUtc,
      lastReview: lastReviewUtc,
    );
  }

  /// Applies an updated [fsrs.Card] onto an existing [StudyCard] snapshot.
  static StudyCard applyFsrsCard({
    required StudyCard previousCard,
    required fsrs.Card scheduledCard,
    required int reps,
    required int lapses,
    required DateTime updatedAt,
  }) {
    final stability = scheduledCard.stability;
    final difficulty = scheduledCard.difficulty;
    if (stability == null ||
        stability.isNaN ||
        stability < 0 ||
        difficulty == null ||
        difficulty.isNaN ||
        difficulty < 0) {
      throw FsrsSchedulingException(
        'FSRS returned invalid memory parameters for card #${previousCard.id}.',
        code: FsrsErrorCode.invalidState,
      );
    }

    return previousCard.copyWith(
      dueDate: scheduledCard.due.toUtc(),
      stability: stability,
      difficulty: difficulty,
      reps: reps,
      lapses: lapses,
      state: fromFsrsState(scheduledCard.state),
      updatedAt: updatedAt.toUtc(),
    );
  }

  static int _resolveStep({
    required int? explicitStep,
    required List<Duration> steps,
    required DateTime dueUtc,
    required DateTime? lastReviewUtc,
  }) {
    if (steps.isEmpty) return 0;
    if (explicitStep != null) {
      return explicitStep.clamp(0, steps.length - 1);
    }
    if (lastReviewUtc != null && steps.length >= 2) {
      final lastScheduledInterval = dueUtc.difference(lastReviewUtc);
      if (lastScheduledInterval >= steps.last) {
        return steps.length - 1;
      }
    }
    return 0;
  }
}
