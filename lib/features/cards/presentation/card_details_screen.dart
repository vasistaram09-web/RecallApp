import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../decks/data/decks_providers.dart';
import '../data/cards_providers.dart';
import '../domain/study_card.dart';
import 'widgets/card_state_badge.dart';
import 'widgets/delete_card_dialog.dart';

/// Displays complete front and back content, deck association, current
/// learning state and due information, plus edit and delete actions.
class CardDetailsScreen extends ConsumerWidget {
  const CardDetailsScreen({
    super.key,
    required this.deckId,
    required this.cardId,
  });

  final int deckId;
  final int cardId;

  Future<void> _deleteCard(
    BuildContext context,
    WidgetRef ref,
    StudyCard card,
  ) async {
    final confirmed = await showDeleteCardDialog(context, card: card);
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(cardActionsProvider).deleteCard(card.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Flashcard deleted.')),
        );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.deckCardsPath(deckId));
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not delete flashcard. Please try again.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final cardAsync = ref.watch(cardByIdStreamProvider(cardId));
    final deckSummaryAsync = ref.watch(deckSummaryStreamProvider(deckId));

    return cardAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Card Details')),
        body: const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: const Text('Card Details')),
        body: EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load flashcard',
          message: 'Please try again in a moment.',
          actionLabel: 'Retry',
          accentColor: theme.colorScheme.error,
          onAction: () => ref.invalidate(cardByIdStreamProvider(cardId)),
        ),
      ),
      data: (card) {
        if (card == null || card.deckId != deckId) {
          return Scaffold(
            appBar: AppBar(title: const Text('Card Details')),
            body: EmptyStateView(
              icon: Icons.note_outlined,
              title: 'Flashcard not found',
              message:
                  'This flashcard does not exist or has already been deleted.',
              actionLabel: 'Back to Cards',
              onAction: () => context.go(AppRoutes.deckCardsPath(deckId)),
            ),
          );
        }

        final deck = deckSummaryAsync.value?.deck;
        final deckAccent = deck != null ? Color(deck.color) : AppColors.teal;
        final dueStatus = formatCardDueStatus(card.dueDate);
        final dueDateFormatted = DateFormat.yMMMd().format(
          card.dueDate.toLocal(),
        );
        final isDark = theme.brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Card Details'),
            actions: [
              IconButton(
                tooltip: 'Edit Card',
                onPressed: () =>
                    context.push(AppRoutes.cardEditPath(deckId, card.id)),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete Card',
                onPressed: () => _deleteCard(context, ref, card),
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
                // Deck association badge
                if (deck != null) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => context.go(AppRoutes.deckDetailsPath(deck.id)),
                      borderRadius: AppRadii.pillBorder,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs - 2,
                        ),
                        decoration: BoxDecoration(
                          color: deckAccent.withValues(alpha: 0.14),
                          borderRadius: AppRadii.pillBorder,
                          border: Border.all(
                            color: deckAccent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.style_rounded,
                              size: 15,
                              color: deckAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              deck.name,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: deckAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Front content card
                const SectionHeader(title: 'Front'),
                const SizedBox(height: AppSpacing.xs),
                AppSurfaceCard(
                  padding: AppSpacing.cardPaddingLarge,
                  borderRadius: AppRadii.xlBorder,
                  borderColor: deckAccent.withValues(
                    alpha: isDark ? 0.35 : 0.28,
                  ),
                  child: SelectableText(
                    card.question,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Back content card
                const SectionHeader(title: 'Back'),
                const SizedBox(height: AppSpacing.xs),
                AppSurfaceCard(
                  padding: AppSpacing.cardPaddingLarge,
                  borderRadius: AppRadii.xlBorder,
                  child: SelectableText(
                    card.answer,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: brand.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Learning status (human-readable only; no internal DB details)
                const SectionHeader(title: 'Learning Status'),
                const SizedBox(height: AppSpacing.xs),
                AppSurfaceCard(
                  padding: AppSpacing.cardPadding,
                  borderRadius: AppRadii.lgBorder,
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'State',
                        child: CardStateBadge(state: card.state),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Divider(color: brand.subtleBorder.withValues(alpha: 0.7)),
                      const SizedBox(height: AppSpacing.sm),
                      _DetailRow(
                        label: 'Schedule',
                        child: Text(
                          dueStatus,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Divider(color: brand.subtleBorder.withValues(alpha: 0.7)),
                      const SizedBox(height: AppSpacing.sm),
                      _DetailRow(
                        label: 'Due Date',
                        child: Text(
                          dueDateFormatted,
                          style: theme.textTheme.bodyMedium?.tabular.copyWith(
                            color: brand.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Explicit Edit & Delete buttons
                Row(
                  children: [
                    Expanded(
                      child: FlashFlowSecondaryButton(
                        label: 'Edit Card',
                        icon: Icons.edit_outlined,
                        onPressed: () => context.push(
                          AppRoutes.cardEditPath(deckId, card.id),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _deleteCard(context, ref, card),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: brand.textSecondary,
          ),
        ),
        const Spacer(),
        child,
      ],
    );
  }
}
