import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/dashboard_statistics.dart';

/// Displays current & longest study streaks, today's completion state, and a
/// compact 7-day completion strip derived strictly from persisted review logs.
class StudyStreakCard extends StatelessWidget {
  const StudyStreakCard({super.key, required this.stats});

  final DashboardStatistics stats;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: brand.amberSoft,
                  borderRadius: AppRadii.mdBorder,
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: amber,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stats.currentStreak == 0
                          ? 'No active streak yet'
                          : '${stats.currentStreak}-day study streak',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      stats.longestStreak == 0
                          ? 'Complete a review today to start your streak.'
                          : 'Longest streak: ${stats.longestStreak} '
                                '${stats.longestStreak == 1 ? 'day' : 'days'}'
                                ' • ${stats.studiedToday ? 'Studied today' : 'Not studied yet today'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: brand.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (stats.weeklyActivity.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final day in stats.weeklyActivity)
                  Column(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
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
                                size: 16,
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

/// Lightweight responsive 7-day bar chart displaying real cards reviewed per
/// day, highlighting today clearly.
class WeeklyActivityChart extends StatelessWidget {
  const WeeklyActivityChart({
    super.key,
    required this.stats,
    this.onStartStudying,
  });

  final DashboardStatistics stats;
  final VoidCallback? onStartStudying;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    if (!stats.hasWeeklyActivity) {
      return AppSurfaceCard(
        padding: AppSpacing.cardPaddingLarge,
        borderRadius: AppRadii.lgBorder,
        child: Column(
          children: [
            Icon(Icons.bar_chart_rounded, size: 36, color: brand.textMuted),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'No activity this week',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Complete a review session to see your 7-day progress here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: brand.textMuted,
              ),
            ),
            if (onStartStudying != null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: onStartStudying,
                child: const Text('Start Studying'),
              ),
            ],
          ],
        ),
      );
    }

    final maxCount = stats.weeklyActivity.fold<int>(
      1,
      (prev, d) => d.reviewCount > prev ? d.reviewCount : prev,
    );

    return AppSurfaceCard(
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in stats.weeklyActivity)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            day.reviewCount > 0 ? '${day.reviewCount}' : '',
                            style: theme.textTheme.labelSmall?.tabular.copyWith(
                              color: day.isToday ? amber : brand.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Flexible(
                            child: FractionallySizedBox(
                              heightFactor: day.reviewCount > 0
                                  ? (day.reviewCount / maxCount).clamp(
                                      0.12,
                                      1.0,
                                    )
                                  : 0.06,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: day.reviewCount == 0
                                      ? brand.subtleBorder.withValues(
                                          alpha: 0.55,
                                        )
                                      : day.isToday
                                      ? amber
                                      : teal,
                                  borderRadius: AppRadii.smBorder,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat.E().format(day.date).substring(0, 3),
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
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Recent study activity feed grouped by actual persisted review dates.
class RecentActivitySection extends StatelessWidget {
  const RecentActivitySection({
    super.key,
    required this.activities,
    this.onStartStudying,
  });

  final List<DailyReviewActivity> activities;
  final VoidCallback? onStartStudying;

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
        child: Column(
          children: [
            Icon(Icons.history_rounded, size: 32, color: brand.textMuted),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'No study history yet',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Your recent review days will appear here once you complete a '
              'flashcard review.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: brand.textMuted,
              ),
            ),
            if (onStartStudying != null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: onStartStudying,
                child: const Text('Start First Session'),
              ),
            ],
          ],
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
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: brand.tealSoft,
                      borderRadius: AppRadii.smBorder,
                    ),
                    child: Icon(Icons.task_alt_rounded, size: 18, color: teal),
                  ),
                  const SizedBox(width: AppSpacing.sm),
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
                          '${activities[i].goodCount + activities[i].easyCount} recalled • '
                          '${activities[i].againCount} again • '
                          '${activities[i].hardCount} hard',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: brand.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${activities[i].reviewCount} '
                    '${activities[i].reviewCount == 1 ? 'card' : 'cards'}',
                    style: theme.textTheme.labelLarge?.tabular.copyWith(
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

/// Quick action grid connecting directly to existing FlashFlow screens.
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({
    super.key,
    required this.onStartReview,
    required this.onCreateDeck,
    required this.onAddFlashcard,
    required this.onStartStudySession,
  });

  final VoidCallback onStartReview;
  final VoidCallback onCreateDeck;
  final VoidCallback onAddFlashcard;
  final VoidCallback onStartStudySession;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.bolt_rounded,
                label: 'Start Review',
                color: teal,
                onTap: onStartReview,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.create_new_folder_outlined,
                label: 'Create Deck',
                color: amber,
                onTap: onCreateDeck,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.note_add_outlined,
                label: 'Add Flashcard',
                color: teal,
                onTap: onAddFlashcard,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.play_lesson_outlined,
                label: 'Study Session',
                color: amber,
                onTap: onStartStudySession,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm + 2,
      ),
      borderRadius: AppRadii.mdBorder,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: AppRadii.smBorder,
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
