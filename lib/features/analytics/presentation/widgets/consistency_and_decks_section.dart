import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/domain/dashboard_statistics.dart';
import '../../domain/analytics_models.dart';

/// Displays study consistency (streaks, active days, 7-day strip).
class StudyConsistencyCard extends StatelessWidget {
  const StudyConsistencyCard({super.key, required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    return AppSurfaceCard(
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _CompactMetric(
                  label: 'Current',
                  value: '${snapshot.currentStreak}d',
                  color: amber,
                ),
              ),
              Expanded(
                child: _CompactMetric(
                  label: 'Longest',
                  value: '${snapshot.longestStreak}d',
                  color: teal,
                ),
              ),
              Expanded(
                child: _CompactMetric(
                  label: 'Active Days',
                  value: '${snapshot.totalActiveStudyDays}',
                  color: teal,
                ),
              ),
            ],
          ),
          if (snapshot.weeklyConsistency.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final day in snapshot.weeklyConsistency)
                  Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: day.hasActivity
                              ? (day.isToday ? amber : teal)
                              : theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.6),
                          border: day.isToday
                              ? Border.all(
                                  color: day.hasActivity ? amber : teal,
                                  width: 2,
                                )
                              : null,
                        ),
                        child: day.hasActivity
                            ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: AppColors.navy,
                              )
                            : null,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat.E().format(day.date).substring(0, 1),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: day.isToday
                              ? theme.colorScheme.onSurface
                              : brand.textMuted,
                          fontWeight: day.isToday
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Per-deck performance list ordered by due cards, reviews, and name.
class DeckPerformanceSection extends StatelessWidget {
  const DeckPerformanceSection({super.key, required this.decks});

  final List<DeckPerformanceStat> decks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    if (decks.isEmpty) {
      return AppSurfaceCard(
        padding: AppSpacing.cardPaddingLarge,
        borderRadius: AppRadii.lgBorder,
        child: Center(
          child: Text(
            'Create a deck and review cards to see per-deck statistics.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: brand.textMuted),
          ),
        ),
      );
    }

    return AppSurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      borderRadius: AppRadii.lgBorder,
      child: Column(
        children: [
          for (var i = 0; i < decks.length; i++) ...[
            if (i > 0) Divider(color: brand.subtleBorder),
            InkWell(
              onTap: () =>
                  context.push(AppRoutes.deckDetailsPath(decks[i].deckId)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Color(decks[i].color),
                        borderRadius: AppRadii.pillBorder,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            decks[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${decks[i].totalCards} cards • '
                            '${decks[i].reviewStateCards} review • '
                            '${decks[i].cardsWithLapses} lapses',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: brand.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${decks[i].dueCards} due',
                          style: theme.textTheme.labelMedium?.tabular.copyWith(
                            color: decks[i].dueCards > 0
                                ? (theme.brightness == Brightness.dark
                                      ? AppColors.amber
                                      : AppColors.amberAccessibleLight)
                                : brand.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${decks[i].totalReviews} reviews',
                          style: theme.textTheme.labelSmall?.tabular.copyWith(
                            color: brand.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Recent learning activity grouped by day with rating counts.
class AnalyticsRecentActivitySection extends StatelessWidget {
  const AnalyticsRecentActivitySection({super.key, required this.activities});

  final List<DailyReviewActivity> activities;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;

    if (activities.isEmpty) {
      return AppSurfaceCard(
        padding: AppSpacing.cardPaddingLarge,
        borderRadius: AppRadii.lgBorder,
        child: Center(
          child: Text(
            'No recent learning activity in this period.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: brand.textMuted),
          ),
        ),
      );
    }

    return AppSurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      borderRadius: AppRadii.lgBorder,
      child: Column(
        children: [
          for (var i = 0; i < activities.length; i++) ...[
            if (i > 0) Divider(color: brand.subtleBorder),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activities[i].isToday
                              ? 'Today'
                              : DateFormat.yMMMd().format(activities[i].date),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Again ${activities[i].againCount} • '
                          'Hard ${activities[i].hardCount} • '
                          'Good ${activities[i].goodCount} • '
                          'Easy ${activities[i].easyCount}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: brand.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${activities[i].reviewCount}',
                    style: theme.textTheme.titleMedium?.tabular.copyWith(
                      color: teal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompactMetric extends StatelessWidget {
  const _CompactMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.tabular.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: FlashFlowTheme.of(context).textMuted,
          ),
        ),
      ],
    );
  }
}
