import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../study/domain/study_mode.dart';
import '../data/decks_providers.dart';
import '../domain/deck_summary.dart';
import 'widgets/deck_card.dart';
import 'widgets/delete_deck_dialog.dart';

/// Displays real SQLite card/review metrics, deck metadata, edit/delete actions,
/// and a clear entry point to upcoming study & flashcard management.
class DeckDetailsScreen extends ConsumerWidget {
  const DeckDetailsScreen({super.key, required this.deckId});

  final int deckId;

  Future<void> _deleteDeck(
    BuildContext context,
    WidgetRef ref,
    DeckSummary summary,
  ) async {
    final confirmed = await showDeleteDeckDialog(
      context,
      deck: summary.deck,
      cardCount: summary.totalCards,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(deckActionsProvider).deleteDeck(summary.deck.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${summary.deck.name}".')),
        );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.decks);
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not delete deck. Please try again.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final summaryAsync = ref.watch(deckSummaryStreamProvider(deckId));

    return summaryAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Deck')),
        body: const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: const Text('Deck')),
        body: EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load deck',
          message: 'Please try again in a moment.',
          actionLabel: 'Retry',
          accentColor: theme.colorScheme.error,
          onAction: () => ref.invalidate(deckSummaryStreamProvider(deckId)),
        ),
      ),
      data: (summary) {
        if (summary == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Deck')),
            body: EmptyStateView(
              icon: Icons.folder_off_outlined,
              title: 'Deck not found',
              message: 'This deck does not exist or has already been deleted.',
              actionLabel: 'Back to My Decks',
              onAction: () => context.go(AppRoutes.decks),
            ),
          );
        }

        final deck = summary.deck;
        final accent = Color(deck.color);
        final isDark = theme.brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Deck Details'),
            actions: [
              IconButton(
                tooltip: 'Edit Deck',
                onPressed: () =>
                    context.push(AppRoutes.deckEditPath(deck.id)),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete Deck',
                onPressed: () => _deleteDeck(context, ref, summary),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xxl,
              ),
              children: [
                // Hero header card
                AppSurfaceCard(
                  padding: AppSpacing.cardPaddingLarge,
                  borderRadius: AppRadii.xlBorder,
                  borderColor: accent.withValues(alpha: isDark ? 0.42 : 0.35),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      brand.heroGradientStart,
                      Color.lerp(brand.heroGradientEnd, accent, 0.22)!,
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.22),
                              borderRadius: AppRadii.lgBorder,
                              border: Border.all(
                                color: accent.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Icon(
                              Icons.style_rounded,
                              color: accent,
                              size: 27,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  deck.name,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(color: Colors.white),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatLastStudied(summary.lastStudiedAt),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFFC2CEE0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (deck.description.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          deck.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFFD5DFEC),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Real SQLite metrics
                const SectionHeader(title: 'Deck Overview'),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: StatPill(
                        value: '${summary.totalCards}',
                        label: 'Total Cards',
                        icon: Icons.layers_outlined,
                        accentColor: AppColors.teal,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: StatPill(
                        value: '${summary.dueCards}',
                        label: 'Due Now',
                        icon: Icons.schedule_rounded,
                        accentColor: AppColors.amber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: StatPill(
                        value: '${summary.newCards}',
                        label: 'New Cards',
                        icon: Icons.auto_awesome_outlined,
                        accentColor: accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: StatPill(
                        value: '${summary.reviewCount}',
                        label: 'Total Reviews',
                        icon: Icons.history_rounded,
                        accentColor: isDark
                            ? AppColors.teal
                            : AppColors.tealAccessibleLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Flashcard management & upcoming study entry point
                const SectionHeader(title: 'Flashcards & Study'),
                const SizedBox(height: AppSpacing.sm),
                AppSurfaceCard(
                  padding: AppSpacing.cardPaddingLarge,
                  child: Column(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: AppRadii.lgBorder,
                        ),
                        child: Icon(
                          Icons.library_books_outlined,
                          color: accent,
                          size: 27,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm + 2),
                      Text(
                        summary.totalCards == 0
                            ? 'Ready for your first flashcards'
                            : '${summary.dueCards} due of '
                                '${summary.totalCards} '
                                '${summary.totalCards == 1 ? 'card' : 'cards'}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        summary.totalCards == 0
                            ? 'Add flashcards to build this deck, then start a '
                                'focused review session.'
                            : 'Study due cards with spaced repetition or '
                                'practice all cards in this deck.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: brand.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FlashFlowPrimaryButton(
                        label: summary.dueCards > 0
                            ? 'Study Due Cards'
                            : 'Study Session',
                        icon: Icons.bolt_rounded,
                        onPressed: () => context.push(
                          AppRoutes.studyPath(deck.id, mode: StudyMode.due),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.play_lesson_outlined,
                            size: 19,
                          ),
                          label: const Text('Study All Cards'),
                          onPressed: () => context.push(
                            AppRoutes.studyPath(deck.id, mode: StudyMode.all),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: FlashFlowSecondaryButton(
                              label: 'View Cards',
                              icon: Icons.style_outlined,
                              onPressed: () => context.push(
                                AppRoutes.deckCardsPath(deck.id),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: FlashFlowSecondaryButton(
                              label: 'Add Card',
                              icon: Icons.add_rounded,
                              onPressed: () => context.push(
                                AppRoutes.cardCreatePath(deck.id),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Explicit Edit & Delete buttons
                Row(
                  children: [
                    Expanded(
                      child: FlashFlowSecondaryButton(
                        label: 'Edit Deck',
                        icon: Icons.edit_outlined,
                        onPressed: () =>
                            context.push(AppRoutes.deckEditPath(deck.id)),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _deleteDeck(context, ref, summary),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                          side: BorderSide(
                            color: theme.colorScheme.error.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                        ),
                        label: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
