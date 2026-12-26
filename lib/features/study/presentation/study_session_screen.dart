import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/review_rating.dart';
import '../domain/study_card_view_model.dart';
import '../domain/study_mode.dart';
import '../domain/study_session_state.dart';
import '../providers/study_session_controller.dart';
import '../providers/voice_assistant_controller.dart';
import 'widgets/exit_study_dialog.dart';
import 'widgets/fsrs_rating_bar.dart';
import 'widgets/study_flashcard_view.dart';
import 'widgets/voice_controls_bar.dart';

/// Distraction-free full-screen study session backed by FlashFlow's existing
/// transactional FSRS review engine.
class StudySessionScreen extends ConsumerWidget {
  const StudySessionScreen({
    super.key,
    required this.deckId,
    this.mode = StudyMode.due,
  });

  final int deckId;
  final StudyMode mode;

  StudySessionArgs get _args => StudySessionArgs(deckId: deckId, mode: mode);

  Future<void> _handleExit(
    BuildContext context,
    WidgetRef ref,
    StudySessionState state,
  ) async {
    if (state.status == StudySessionStatus.active && state.remainingCount > 0) {
      final shouldExit = await showExitStudyDialog(
        context,
        reviewedCount: state.reviewedCount,
        remainingCount: state.remainingCount,
      );
      if (!shouldExit || !context.mounted) return;
    }

    // Stop any active speech or microphone listening without blocking exit.
    unawaited(ref.read(voiceAssistantControllerProvider.notifier).stopAll());
    if (!context.mounted) return;

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.deckDetailsPath(deckId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(studySessionControllerProvider(_args));
    final controller = ref.read(studySessionControllerProvider(_args).notifier);
    final voiceState = ref.watch(voiceAssistantControllerProvider);
    final voiceController = ref.read(voiceAssistantControllerProvider.notifier);

    ref.listen<StudySessionState>(
      studySessionControllerProvider(_args),
      (previous, next) {
        // Stop previous card's speech when advancing or finishing.
        if (previous?.currentCard?.id != next.currentCard?.id ||
            next.status == StudySessionStatus.completed) {
          voiceController.stopAll();
        }

        if (next.status == StudySessionStatus.completed &&
            previous?.status != StudySessionStatus.completed) {
          context.go(
            AppRoutes.studyCompletePath(deckId),
            extra: next.toSummary(),
          );
        }

        final err = next.lastSubmissionError;
        if (err != null && err != previous?.lastSubmissionError) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(err)),
            );
          controller.clearSubmissionError();
        }
      },
    );

    final accentColor = Color(state.deckColor);

    return PopScope(
      canPop: state.status != StudySessionStatus.active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleExit(context, ref, state);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Exit study session',
            onPressed: () => _handleExit(context, ref, state),
            icon: const Icon(Icons.close_rounded),
          ),
          title: Column(
            children: [
              Text(
                state.deckName.isEmpty ? 'Study Session' : state.deckName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (state.status == StudySessionStatus.active)
                Text(
                  '${mode.label} • Card ${state.displayCardNumber} of '
                  '${state.totalCards}',
                  style: theme.textTheme.labelSmall?.tabular.copyWith(
                    color: brand.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Focus Mode',
              onPressed: () => context.push(AppRoutes.focus),
              icon: const Icon(Icons.do_not_disturb_on_outlined, size: 20),
            ),
            if (state.status == StudySessionStatus.active)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: brand.tealSoft,
                      borderRadius: AppRadii.pillBorder,
                    ),
                    child: Text(
                      '${state.reviewedCount}/${state.totalCards}',
                      style: theme.textTheme.labelSmall?.tabular.copyWith(
                        color: isDark
                            ? AppColors.teal
                            : AppColors.tealAccessibleLight,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: switch (state.status) {
            StudySessionStatus.loading => const Center(
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            StudySessionStatus.deckNotFound => EmptyStateView(
              icon: Icons.folder_off_outlined,
              title: 'Deck not found',
              message: 'This deck does not exist or has already been deleted.',
              actionLabel: 'Back to My Decks',
              onAction: () => context.go(AppRoutes.decks),
            ),
            StudySessionStatus.error => EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Unable to start session',
              message:
                  state.errorMessage ?? 'Please try again in a moment.',
              actionLabel: 'Retry',
              accentColor: theme.colorScheme.error,
              onAction: controller.loadSession,
            ),
            StudySessionStatus.empty => _EmptyStudyView(
              deckId: deckId,
              deckName: state.deckName,
              mode: mode,
              isEmptyDeck: state.isEmptyDeck,
            ),
            StudySessionStatus.completed => const Center(
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            StudySessionStatus.active => _ActiveStudyBody(
              state: state,
              accentColor: accentColor,
              onReveal: controller.revealAnswer,
              onRate: (rating) => controller.submitRating(rating),
              voiceBar: VoiceControlsBar(
                state: voiceState,
                isAnswerRevealed: state.isAnswerRevealed,
                onReadQuestion: () {
                  final card = state.currentCard;
                  if (card != null) {
                    voiceController.speakQuestion(card.question);
                  }
                },
                onReadAnswer: () {
                  final card = state.currentCard;
                  if (card != null && state.isAnswerRevealed) {
                    voiceController.speakAnswer(card.answer);
                  }
                },
                onRepeat: () {
                  final card = state.currentCard;
                  if (card != null) {
                    final fallback = state.isAnswerRevealed
                        ? card.answer
                        : card.question;
                    voiceController.repeatLast(fallback);
                  }
                },
                onStopSpeaking: voiceController.stopSpeaking,
                onToggleListening: () {
                  final card = state.currentCard;
                  if (card == null) return;
                  if (voiceState.isListening) {
                    voiceController.stopListening();
                  } else {
                    voiceController.startListening(
                      isAnswerRevealed: state.isAnswerRevealed,
                      isCardRated: false,
                      onShowAnswer: controller.revealAnswer,
                      onRepeatQuestion: () =>
                          voiceController.speakQuestion(card.question),
                      onRepeatAnswer: () =>
                          voiceController.speakAnswer(card.answer),
                      onNextCard: () {},
                    );
                  }
                },
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _ActiveStudyBody extends StatelessWidget {
  const _ActiveStudyBody({
    required this.state,
    required this.accentColor,
    required this.onReveal,
    required this.onRate,
    this.voiceBar,
  });

  final StudySessionState state;
  final Color accentColor;
  final VoidCallback onReveal;
  final ValueChanged<ReviewRating> onRate;
  final Widget? voiceBar;

  @override
  Widget build(BuildContext context) {
    final card = state.currentCard;
    if (card == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        // Linear session progress indicator
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xxs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: ClipRRect(
            borderRadius: AppRadii.pillBorder,
            child: LinearProgressIndicator(
              value: state.progress,
              minHeight: 6,
              backgroundColor: brand.subtleBorder.withValues(alpha: 0.45),
              valueColor: AlwaysStoppedAnimation<Color>(
                isDark ? AppColors.teal : AppColors.tealAccessibleLight,
              ),
            ),
          ),
        ),

        // Scrollable flashcard content
        Expanded(
          child: StudyFlashcardView(
            content: StudyCardContent.fromCard(card),
            isAnswerRevealed: state.isAnswerRevealed,
            accentColor: accentColor,
          ),
        ),

        ?voiceBar,

        // Bottom dock: Show Answer -> 4 FSRS rating buttons
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(color: brand.subtleBorder.withValues(alpha: 0.7)),
            ),
          ),
          child: state.isAnswerRevealed
              ? FsrsRatingBar(
                  onRate: onRate,
                  isSubmitting: state.isSubmitting,
                  previews: state.ratingPreviews,
                )
              : FlashFlowPrimaryButton(
                  label: 'Show Answer',
                  icon: Icons.visibility_outlined,
                  onPressed: onReveal,
                ),
        ),
      ],
    );
  }
}

class _EmptyStudyView extends StatelessWidget {
  const _EmptyStudyView({
    required this.deckId,
    required this.deckName,
    required this.mode,
    required this.isEmptyDeck,
  });

  final int deckId;
  final String deckName;
  final StudyMode mode;
  final bool isEmptyDeck;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.teal : AppColors.tealAccessibleLight;

    if (isEmptyDeck) {
      return EmptyStateView(
        icon: Icons.note_add_outlined,
        title: 'No flashcards in this deck',
        message: 'Add flashcards to "$deckName" before starting a study session.',
        actionLabel: 'Add Card',
        accentColor: accent,
        onAction: () => context.push(AppRoutes.cardCreatePath(deckId)),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyStateView(
              icon: Icons.check_circle_outline_rounded,
              title: mode == StudyMode.due
                  ? 'All caught up!'
                  : 'No cards available',
              message: mode == StudyMode.due
                  ? 'There are no due cards in "$deckName" right now. '
                        'You can still review all cards to practice ahead.'
                  : 'No flashcards were found in "$deckName".',
              actionLabel: mode == StudyMode.due
                  ? 'Study All Cards'
                  : 'Back to Deck',
              accentColor: accent,
              onAction: () {
                if (mode == StudyMode.due) {
                  context.go(
                    AppRoutes.studyPath(deckId, mode: StudyMode.all),
                  );
                } else {
                  context.go(AppRoutes.deckDetailsPath(deckId));
                }
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => context.go(AppRoutes.deckDetailsPath(deckId)),
              child: const Text('Return to Deck'),
            ),
          ],
        ),
      ),
    );
  }
}
