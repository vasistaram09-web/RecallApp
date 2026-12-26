import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cards/data/cards_providers.dart';
import '../../decks/data/decks_providers.dart';
import '../data/study_providers.dart';
import '../domain/fsrs_exception.dart';
import '../domain/review_rating.dart';
import '../domain/scheduling_result.dart';
import '../domain/study_mode.dart';
import '../domain/study_session_state.dart';

/// Immutable family argument uniquely identifying a deck study session.
class StudySessionArgs {
  const StudySessionArgs({
    required this.deckId,
    this.mode = StudyMode.due,
  });

  final int deckId;
  final StudyMode mode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudySessionArgs &&
        other.deckId == deckId &&
        other.mode == mode;
  }

  @override
  int get hashCode => Object.hash(deckId, mode);
}

/// Manages the lifecycle, progress counters, answer reveal, and transactional
/// FSRS review submissions for a single deck study session.
class StudySessionController extends Notifier<StudySessionState> {
  StudySessionController(this.args);

  final StudySessionArgs args;
  bool _disposed = false;
  bool _submitting = false;

  @override
  StudySessionState build() {
    _disposed = false;
    _submitting = false;
    ref.onDispose(() {
      _disposed = true;
    });

    Future.microtask(loadSession);
    return StudySessionState(
      status: StudySessionStatus.loading,
      deckId: args.deckId,
      mode: args.mode,
    );
  }

  /// Loads the deck and eligible cards from SQLite without modifying any
  /// card's scheduling metadata.
  Future<void> loadSession() async {
    if (_disposed) return;

    state = StudySessionState(
      status: StudySessionStatus.loading,
      deckId: args.deckId,
      mode: args.mode,
    );

    try {
      final deck = await ref
          .read(deckRepositoryProvider)
          .getDeckById(args.deckId);
      if (_disposed) return;

      if (deck == null) {
        state = state.copyWith(
          status: StudySessionStatus.deckNotFound,
          clearErrorMessage: true,
        );
        return;
      }

      final allCards = await ref
          .read(cardRepositoryProvider)
          .getCardsByDeck(args.deckId);
      if (_disposed) return;

      final now = DateTime.now();
      final queue = selectCardsForStudy(allCards, args.mode, asOf: now);

      if (queue.isEmpty) {
        state = state.copyWith(
          status: StudySessionStatus.empty,
          deckName: deck.name,
          deckColor: deck.color,
          queue: const [],
          totalDeckCardCount: allCards.length,
          clearErrorMessage: true,
        );
        return;
      }

      state = StudySessionState(
        status: StudySessionStatus.active,
        deckId: deck.id,
        deckName: deck.name,
        deckColor: deck.color,
        mode: args.mode,
        queue: queue,
        currentIndex: 0,
        isAnswerRevealed: false,
        isSubmitting: false,
        totalDeckCardCount: allCards.length,
        startedAt: now,
        cardShownAt: now,
      );

      unawaited(_loadPreviewsForCurrentCard());
    } catch (_) {
      if (_disposed) return;
      state = state.copyWith(
        status: StudySessionStatus.error,
        errorMessage: 'Unable to load study session. Please try again.',
      );
    }
  }

  /// Reveals the answer for the current flashcard. Does not modify SQLite.
  void revealAnswer() {
    if (_disposed || state.status != StudySessionStatus.active) return;
    if (state.isAnswerRevealed || state.currentCard == null) return;
    state = state.copyWith(
      isAnswerRevealed: true,
      clearLastSubmissionError: true,
    );
  }

  /// Clears the most recent transient review submission error.
  void clearSubmissionError() {
    if (_disposed) return;
    state = state.copyWith(clearLastSubmissionError: true);
  }

  /// Submits [rating] for the current card via the existing transactional
  /// FSRS review service.
  ///
  /// Strictly ignores calls when:
  /// - the session is not active,
  /// - the answer has not been revealed yet, or
  /// - a submission is already in flight.
  Future<bool> submitRating(
    ReviewRating rating, {
    DateTime? reviewedAt,
  }) async {
    if (_disposed || _submitting || state.isSubmitting) return false;
    if (state.status != StudySessionStatus.active) return false;
    if (!state.isAnswerRevealed) return false;

    final card = state.currentCard;
    if (card == null) return false;

    _submitting = true;
    state = state.copyWith(
      isSubmitting: true,
      clearLastSubmissionError: true,
    );

    final now = reviewedAt ?? DateTime.now();
    final shownAt = state.cardShownAt;
    final durationMs = shownAt != null
        ? now.difference(shownAt).inMilliseconds.clamp(0, 3600000)
        : null;

    try {
      await ref
          .read(reviewSubmissionProvider.notifier)
          .submit(
            cardId: card.id,
            rating: rating,
            reviewedAt: now,
            reviewDurationMs: durationMs,
          );

      if (_disposed) return true;

      final nextReviewedCount = state.reviewedCount + 1;
      final nextAgain =
          state.againCount + (rating == ReviewRating.again ? 1 : 0);
      final nextHard = state.hardCount + (rating == ReviewRating.hard ? 1 : 0);
      final nextGood = state.goodCount + (rating == ReviewRating.good ? 1 : 0);
      final nextEasy = state.easyCount + (rating == ReviewRating.easy ? 1 : 0);
      final nextIndex = state.currentIndex + 1;

      if (nextIndex >= state.queue.length) {
        state = state.copyWith(
          status: StudySessionStatus.completed,
          isSubmitting: false,
          isAnswerRevealed: false,
          currentIndex: state.queue.length,
          reviewedCount: nextReviewedCount,
          againCount: nextAgain,
          hardCount: nextHard,
          goodCount: nextGood,
          easyCount: nextEasy,
          completedAt: now,
          clearRatingPreviews: true,
          clearLastSubmissionError: true,
        );
      } else {
        state = state.copyWith(
          status: StudySessionStatus.active,
          isSubmitting: false,
          isAnswerRevealed: false,
          currentIndex: nextIndex,
          reviewedCount: nextReviewedCount,
          againCount: nextAgain,
          hardCount: nextHard,
          goodCount: nextGood,
          easyCount: nextEasy,
          cardShownAt: DateTime.now(),
          clearRatingPreviews: true,
          clearLastSubmissionError: true,
        );
        unawaited(_loadPreviewsForCurrentCard());
      }

      return true;
    } on FsrsSchedulingException catch (error) {
      if (_disposed) return false;
      final message = switch (error.code) {
        FsrsErrorCode.cardNotFound =>
          'This flashcard was deleted. Reloading the session may help.',
        FsrsErrorCode.duplicateSubmission =>
          'Your previous rating is still saving. Please wait a moment.',
        _ => 'Could not save your review. Please try again.',
      };
      state = state.copyWith(
        isSubmitting: false,
        lastSubmissionError: message,
      );
      return false;
    } catch (_) {
      if (_disposed) return false;
      state = state.copyWith(
        isSubmitting: false,
        lastSubmissionError: 'Could not save your review. Please try again.',
      );
      return false;
    } finally {
      _submitting = false;
    }
  }

  /// Reloads the deck and queue cleanly to study again.
  Future<void> restartSession() => loadSession();

  Future<void> _loadPreviewsForCurrentCard() async {
    final card = state.currentCard;
    if (card == null || _disposed) return;

    try {
      final previews = await ref
          .read(studyReviewServiceProvider)
          .previewRatings(cardId: card.id);
      if (_disposed) return;
      // Only attach previews if we are still viewing the same card.
      if (state.currentCard?.id != card.id) return;
      state = state.copyWith(
        ratingPreviews: Map<ReviewRating, FsrsScheduleResult>.unmodifiable(
          previews,
        ),
      );
    } catch (_) {
      // Previews are informational; failure should never block studying.
    }
  }
}

final studySessionControllerProvider =
    NotifierProvider.autoDispose
        .family<StudySessionController, StudySessionState, StudySessionArgs>(
          StudySessionController.new,
        );
