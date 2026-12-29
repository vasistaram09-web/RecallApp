import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../decks/domain/deck_summary.dart';
import '../../../decks/presentation/widgets/deck_card.dart';

/// Compact Dashboard deck showcase reusing Module 5's [DeckCard].
class MyDecksDashboardSection extends StatelessWidget {
  const MyDecksDashboardSection({
    super.key,
    required this.decks,
    required this.onCreateDeck,
  });

  final List<DeckSummary> decks;
  final VoidCallback onCreateDeck;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: SectionHeader(title: 'My Decks')),
            TextButton(
              onPressed: () => context.go(AppRoutes.decks),
              child: const Text('View All'),
            ),
            IconButton(
              tooltip: 'Create Deck',
              onPressed: onCreateDeck,
              icon: const Icon(Icons.add_rounded, size: 22),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (decks.isEmpty)
          AppSurfaceCard(
            padding: AppSpacing.cardPaddingLarge,
            borderRadius: AppRadii.lgBorder,
            child: Column(
              children: [
                Icon(Icons.style_outlined, size: 36, color: brand.textMuted),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'No decks yet',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Create your first deck to organize flashcards and start '
                  'building long-term memory.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: brand.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                FlashFlowPrimaryButton(
                  label: 'Create Deck',
                  icon: Icons.add_rounded,
                  onPressed: onCreateDeck,
                  expand: false,
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < decks.take(4).length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                DeckCard(
                  summary: decks[i],
                  showMenu: false,
                  onTap: () =>
                      context.push(AppRoutes.deckDetailsPath(decks[i].deck.id)),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
