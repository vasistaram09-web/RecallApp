import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/dashboard_statistics.dart';

/// Personalized header showing a time-based greeting, optional user display
/// name, current date, streak badge, and quick links to Focus Mode & Settings.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key, required this.stats, this.now});

  final DashboardStatistics stats;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentTime = now ?? DateTime.now();
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('EEEE, MMM d').format(currentTime),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: brand.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dashboardGreeting(currentTime, userName: stats.userName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: brand.amberSoft,
            borderRadius: AppRadii.pillBorder,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.local_fire_department_rounded, size: 16, color: amber),
              const SizedBox(width: 3),
              Text(
                '${stats.currentStreak}d',
                style: theme.textTheme.labelMedium?.tabular.copyWith(
                  color: amber,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Focus Mode',
          onPressed: () => context.push(AppRoutes.focus),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => context.go(AppRoutes.settings),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );
  }
}

/// Hero daily study progress card with ring indicator, goal counts, and
/// prominent tagline.
class StudyProgressCard extends StatelessWidget {
  const StudyProgressCard({
    super.key,
    required this.stats,
    required this.onStartReview,
  });

  final DashboardStatistics stats;
  final VoidCallback onStartReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    final statusLabel = stats.isDailyGoalComplete
        ? 'DAILY GOAL COMPLETE'
        : stats.hasDueReviews
        ? 'READY FOR REVIEW'
        : 'ALL CAUGHT UP';

    final subtitleText = stats.isDailyGoalComplete
        ? 'You reached your daily target of ${stats.dailyGoal} reviews.'
        : stats.reviewedToday == 0
        ? 'Target: ${stats.dailyGoal} reviews today. Start a quick session.'
        : '${stats.remainingToday} more '
              '${stats.remainingToday == 1 ? 'review' : 'reviews'} to reach '
              'your daily goal.';

    return AppSurfaceCard(
      padding: AppSpacing.cardPaddingLarge,
      borderRadius: AppRadii.xlBorder,
      borderColor: AppColors.teal.withValues(alpha: 0.28),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [brand.heroGradientStart, brand.heroGradientEnd],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.16),
                        borderRadius: AppRadii.pillBorder,
                      ),
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.teal,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Remember More. Forget Less.',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitleText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFFB9C6D8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              ProgressRing(
                progress: stats.dailyProgress,
                size: 76,
                strokeWidth: 7,
                color: stats.isDailyGoalComplete
                    ? AppColors.amber
                    : AppColors.teal,
                trackColor: Colors.white.withValues(alpha: 0.14),
                center: Text(
                  '${stats.dailyProgressPercent}%',
                  style: theme.textTheme.labelMedium?.tabular.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppRadii.pillBorder,
            child: LinearProgressIndicator(
              value: stats.dailyProgress,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(
                stats.isDailyGoalComplete ? AppColors.amber : AppColors.teal,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text(
                '${stats.reviewedToday} / ${stats.dailyGoal} completed',
                style: theme.textTheme.labelSmall?.tabular.copyWith(
                  color: const Color(0xFFD5DFEC),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${stats.remainingToday} remaining',
                style: theme.textTheme.labelSmall?.tabular.copyWith(
                  color: const Color(0xFFB9C6D8),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onStartReview,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: AppColors.navy,
              minimumSize: const Size(double.infinity, 48),
            ),
            icon: Icon(
              stats.hasDueReviews
                  ? Icons.bolt_rounded
                  : stats.hasDecks
                  ? Icons.play_arrow_rounded
                  : Icons.add_rounded,
              size: 19,
            ),
            label: Text(
              stats.hasDueReviews
                  ? 'Start Review (${stats.totalPendingReviews})'
                  : stats.hasDecks
                  ? 'Explore Decks'
                  : 'Create First Deck',
            ),
          ),
        ],
      ),
    );
  }
}

/// Responsive overview grid showing total decks, total flashcards, reviewed
/// today, pending reviews, and total persisted reviews.
class LearningOverviewSection extends StatelessWidget {
  const LearningOverviewSection({super.key, required this.stats});

  final DashboardStatistics stats;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Today at a Glance',
          subtitle: 'Live summary from your local FlashFlow library',
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: StatPill(
                value: '${stats.totalDecks}',
                label: 'Total Decks',
                icon: Icons.style_outlined,
                accentColor: teal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatPill(
                value: '${stats.totalCards}',
                label: 'Flashcards',
                icon: Icons.layers_outlined,
                accentColor: amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: StatPill(
                value: '${stats.reviewedToday}',
                label: 'Reviewed Today',
                icon: Icons.check_circle_outline_rounded,
                accentColor: teal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatPill(
                value: '${stats.totalPendingReviews}',
                label: 'Pending',
                icon: Icons.schedule_rounded,
                accentColor: amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: StatPill(
                value: '${stats.totalReviews}',
                label: 'Total Reviews',
                icon: Icons.history_rounded,
                accentColor: teal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(
              child: StatPill(
                value: '—',
                label: 'Study Time',
                icon: Icons.timer_outlined,
                accentColor: AppColors.amber,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Due & overdue review breakdown powered directly by persisted FSRS due dates.
class DueReviewsCard extends StatelessWidget {
  const DueReviewsCard({
    super.key,
    required this.stats,
    required this.onStartReview,
  });

  final DashboardStatistics stats;
  final VoidCallback onStartReview;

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
              Icon(
                stats.hasDueReviews
                    ? Icons.bolt_rounded
                    : Icons.verified_outlined,
                color: stats.hasDueReviews ? amber : teal,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  stats.hasDueReviews
                      ? 'Due Reviews'
                      : 'Reviews are up to date',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (stats.primaryDueDeckName != null)
                Flexible(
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
                      stats.primaryDueDeckName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: teal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Overdue',
                  value: '${stats.overdueCards}',
                  color: stats.overdueCards > 0
                      ? theme.colorScheme.error
                      : brand.textMuted,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Due Today',
                  value: '${stats.dueToday}',
                  color: stats.dueToday > 0 ? amber : brand.textMuted,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Tomorrow',
                  value: '${stats.upcomingTomorrow}',
                  color: teal,
                ),
              ),
            ],
          ),
          if (stats.hasDueReviews) ...[
            const SizedBox(height: AppSpacing.sm + 2),
            FlashFlowPrimaryButton(
              label: 'Start Review',
              icon: Icons.play_arrow_rounded,
              onPressed: onStartReview,
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
