import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/study_card.dart';
import 'card_state_badge.dart';

/// Displays a flashcard row in the deck's card list with front content as
/// the primary title, a short back preview, current learning state, due info,
/// and quick Edit/Delete overflow actions.
class FlashcardListTile extends StatelessWidget {
  const FlashcardListTile({
    super.key,
    required this.card,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final StudyCard card;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final dueLabel = formatCardDueStatus(card.dueDate);
    final isDueNow = dueLabel == 'Due now' || dueLabel.startsWith('Overdue');
    final isDark = theme.brightness == Brightness.dark;
    final dueColor = isDueNow
        ? (isDark ? AppColors.amber : AppColors.amberAccessibleLight)
        : brand.textMuted;

    return AppSurfaceCard(
      onTap: onTap,
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      borderColor: brand.subtleBorder,
      semanticLabel:
          '${card.question}, ${cardStateLabel(card.state)}, $dueLabel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.question,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      card.answer,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: brand.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onEdit != null || onDelete != null) ...[
                const SizedBox(width: AppSpacing.xs),
                PopupMenuButton<String>(
                  tooltip: 'Card actions',
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: brand.textMuted,
                    size: 20,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit?.call();
                    } else if (value == 'delete') {
                      onDelete?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    if (onEdit != null)
                      const PopupMenuItem<String>(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: AppSpacing.xs),
                            Text('Edit card'),
                          ],
                        ),
                      ),
                    if (onDelete != null)
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: theme.colorScheme.error,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              'Delete card',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              CardStateBadge(state: card.state),
              const Spacer(),
              Icon(
                Icons.schedule_rounded,
                size: 14,
                color: dueColor,
              ),
              const SizedBox(width: 4),
              Text(
                dueLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: dueColor,
                  fontWeight: isDueNow ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
