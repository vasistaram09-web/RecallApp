import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/deck_summary.dart';

/// Compact date formatter for last-studied labels across Deck screens.
String formatLastStudied(DateTime? lastStudiedAt) {
  if (lastStudiedAt == null) return 'Not studied yet';
  final local = lastStudiedAt.toLocal();
  final now = DateTime.now();
  final difference = now.difference(local);

  if (difference.inMinutes < 1 && !difference.isNegative) {
    return 'Studied just now';
  }
  if (difference.inHours < 1 && !difference.isNegative) {
    return 'Studied ${difference.inMinutes}m ago';
  }
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return 'Studied today at ${DateFormat.Hm().format(local)}';
  }
  return 'Studied ${DateFormat.yMMMd().format(local)}';
}

/// Tactile deck card displaying real card counts, due count, and last-studied
/// metadata with quick Edit/Delete overflow actions.
class DeckCard extends StatelessWidget {
  const DeckCard({
    super.key,
    required this.summary,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.showMenu = true,
  });

  final DeckSummary summary;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final deck = summary.deck;
    final accent = Color(deck.color);
    final isDark = theme.brightness == Brightness.dark;
    final dueAccent = summary.dueCards > 0
        ? (isDark ? AppColors.amber : AppColors.amberAccessibleLight)
        : brand.textMuted;

    return AppSurfaceCard(
      onTap: onTap,
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      borderColor: brand.subtleBorder,
      semanticLabel: '${deck.name}, ${summary.totalCards} cards, '
          '${summary.dueCards} due',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Accent color medallion
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.18 : 0.14),
                  borderRadius: AppRadii.mdBorder,
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.42 : 0.32),
                  ),
                ),
                child: Icon(
                  Icons.style_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      deck.description.isEmpty
                          ? 'No description'
                          : deck.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: deck.description.isEmpty
                            ? brand.textMuted
                            : brand.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (showMenu && (onEdit != null || onDelete != null))
                PopupMenuButton<String>(
                  tooltip: 'Deck actions',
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
                            Text('Edit deck'),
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
                              'Delete deck',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Divider(color: brand.subtleBorder.withValues(alpha: 0.7)),
          const SizedBox(height: AppSpacing.xs + 2),
          Row(
            children: [
              _MiniMetric(
                label: summary.totalCards == 1 ? 'card' : 'cards',
                value: '${summary.totalCards}',
                color: isDark ? AppColors.teal : AppColors.tealAccessibleLight,
              ),
              const SizedBox(width: AppSpacing.sm),
              _MiniMetric(
                label: 'due',
                value: '${summary.dueCards}',
                color: dueAccent,
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  formatLastStudied(summary.lastStudiedAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: brand.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadii.pillBorder,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: theme.textTheme.labelSmall?.tabular.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
