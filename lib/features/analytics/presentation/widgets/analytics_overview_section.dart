import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/analytics_models.dart';

/// Header with title, subtitle, and reusable period selector (`7D`/`30D`/`All`).
class AnalyticsHeader extends StatelessWidget {
  const AnalyticsHeader({
    super.key,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });

  final AnalyticsPeriod selectedPeriod;
  final ValueChanged<AnalyticsPeriod> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analytics',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Understand your learning progress.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: brand.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<AnalyticsPeriod>(
            showSelectedIcon: false,
            segments: [
              for (final period in AnalyticsPeriod.values)
                ButtonSegment<AnalyticsPeriod>(
                  value: period,
                  label: Text(period.label),
                ),
            ],
            selected: {selectedPeriod},
            onSelectionChanged: (selection) => onPeriodChanged(selection.first),
          ),
        ),
      ],
    );
  }
}

/// Six-card overview grid showing real database statistics.
class AnalyticsOverviewGrid extends StatelessWidget {
  const AnalyticsOverviewGrid({super.key, required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    final avgFormatted = snapshot.hasAnyReviewsInPeriod
        ? snapshot.averageDailyReviews.toStringAsFixed(
            snapshot.averageDailyReviews >= 10 ? 0 : 1,
          )
        : '0';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatPill(
                value: '${snapshot.totalReviews}',
                label: 'Total Reviews',
                icon: Icons.history_rounded,
                accentColor: teal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatPill(
                value: '${snapshot.totalFlashcards}',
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
                value: '${snapshot.activeDecks}',
                label: 'Active Decks',
                icon: Icons.style_outlined,
                accentColor: teal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatPill(
                value: '${snapshot.currentStreak}d',
                label: 'Current Streak',
                icon: Icons.local_fire_department_rounded,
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
                value: avgFormatted,
                label: 'Avg Daily',
                icon: Icons.trending_up_rounded,
                accentColor: teal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatPill(
                value: '${snapshot.reviewsToday}',
                label: 'Today',
                icon: Icons.check_circle_outline_rounded,
                accentColor: amber,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
