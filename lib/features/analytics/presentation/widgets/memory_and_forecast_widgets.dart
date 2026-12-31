import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/analytics_models.dart';

/// Displays real FSRS memory metrics without fabricating a retention rate.
class MemoryInsightsCard extends StatelessWidget {
  const MemoryInsightsCard({super.key, required this.insights});

  final MemoryInsights insights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    final stabilityText = insights.hasTrackedMemory
        ? '${insights.averageStability.toStringAsFixed(1)}d'
        : '—';
    final difficultyText = insights.hasTrackedMemory
        ? insights.averageDifficulty.toStringAsFixed(1)
        : '—';

    final states = [
      (label: 'New', count: insights.newCount, color: teal),
      (label: 'Learning', count: insights.learningCount, color: amber),
      (
        label: 'Review',
        count: insights.reviewCount,
        color: isDark ? AppColors.ratingEasyDark : AppColors.ratingEasyLight,
      ),
      (
        label: 'Relearning',
        count: insights.relearningCount,
        color: theme.colorScheme.error,
      ),
    ];

    return AppSurfaceCard(
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _MemoryMetricTile(
                  label: 'Avg Stability',
                  value: stabilityText,
                  tooltip:
                      'Mean FSRS stability (days) across reviewed cards only. '
                      'Not a retention percentage.',
                  color: teal,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MemoryMetricTile(
                  label: 'Avg Difficulty',
                  value: difficultyText,
                  tooltip: 'Mean FSRS difficulty score (1–10) across reviewed cards.',
                  color: amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _MemoryMetricTile(
                  label: 'Total Reps',
                  value: '${insights.totalReps}',
                  tooltip:
                      'Total completed review repetitions across all cards.',
                  color: teal,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MemoryMetricTile(
                  label: 'Cards w/ Lapses',
                  value: '${insights.cardsWithLapses}',
                  tooltip: 'Number of cards forgotten at least once during Review state.',
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(color: brand.subtleBorder),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'FSRS Card States',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          for (final st in states) ...[
            Row(
              children: [
                SizedBox(
                  width: 82,
                  child: Text(
                    st.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: brand.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: AppRadii.pillBorder,
                    child: LinearProgressIndicator(
                      value: insights.totalCards > 0
                          ? st.count / insights.totalCards
                          : 0,
                      minHeight: 7,
                      backgroundColor: brand.subtleBorder.withValues(
                        alpha: 0.4,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(st.color),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${st.count}',
                    textAlign: TextAlign.right,
                    style: theme.textTheme.labelMedium?.tabular.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 4),
          Text(
            'Stability is measured in days by FSRS and reflects how slowly '
            'memory decays — it is not a retention percentage. New cards with '
            'zero stability are excluded from averages.',
            style: theme.textTheme.labelSmall?.copyWith(color: brand.textMuted),
          ),
        ],
      ),
    );
  }
}

class _MemoryMetricTile extends StatelessWidget {
  const _MemoryMetricTile({
    required this.label,
    required this.value,
    required this.tooltip,
    required this.color,
  });

  final String label;
  final String value;
  final String tooltip;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: AppRadii.mdBorder,
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.tabular.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: brand.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.info_outline_rounded,
                  size: 12,
                  color: brand.textMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Future-facing 7-day workload forecast based strictly on persisted due dates.
class WorkloadForecastCard extends StatelessWidget {
  const WorkloadForecastCard({super.key, required this.forecast});

  final UpcomingWorkloadForecast forecast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    final maxCount = forecast.next7Days.fold<int>(
      1,
      (prev, item) => item.dueCount > prev ? item.dueCount : prev,
    );
    final maxY = (maxCount <= 4 ? 5 : (maxCount * 1.2).ceil()).toDouble();

    return AppSurfaceCard(
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _ForecastPill(
                  label: 'Overdue',
                  value: '${forecast.overdueCount}',
                  color: forecast.overdueCount > 0
                      ? theme.colorScheme.error
                      : brand.textMuted,
                ),
              ),
              Expanded(
                child: _ForecastPill(
                  label: 'Today',
                  value: '${forecast.dueTodayCount}',
                  color: forecast.dueTodayCount > 0 ? amber : brand.textMuted,
                ),
              ),
              Expanded(
                child: _ForecastPill(
                  label: 'Tomorrow',
                  value: '${forecast.dueTomorrowCount}',
                  color: teal,
                ),
              ),
              Expanded(
                child: _ForecastPill(
                  label: 'Next 7d',
                  value: '${forecast.totalNext7Days}',
                  color: teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (!forecast.hasAnyWorkload)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  'No upcoming reviews scheduled in the next 7 days.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: brand.textMuted,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 160,
              child: BarChart(
                duration: Duration.zero,
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  minY: 0,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: (maxY / 4).ceilToDouble().clamp(
                      1,
                      1000,
                    ),
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: brand.subtleBorder.withValues(alpha: 0.5),
                      strokeWidth: 1,
                    ),
                  ),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) =>
                          isDark ? AppColors.darkSurfaceCard : AppColors.navy,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final day = forecast.next7Days[group.x];
                        final name = day.isToday
                            ? 'Today'
                            : day.isTomorrow
                            ? 'Tomorrow'
                            : DateFormat.MMMd().format(day.date);
                        return BarTooltipItem(
                          '$name\n${day.dueCount} due',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= forecast.next7Days.length) {
                            return const SizedBox.shrink();
                          }
                          final day = forecast.next7Days[idx];
                          final label = day.isToday
                              ? 'Now'
                              : DateFormat.E().format(day.date).substring(0, 3);
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: day.isToday
                                    ? theme.colorScheme.onSurface
                                    : brand.textMuted,
                                fontWeight: day.isToday
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                fontSize: 10,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < forecast.next7Days.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: forecast.next7Days[i].dueCount.toDouble(),
                            width: 18,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                            color: forecast.next7Days[i].dueCount == 0
                                ? brand.subtleBorder.withValues(alpha: 0.3)
                                : forecast.next7Days[i].isToday
                                ? amber
                                : teal,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Estimate based on currently scheduled due dates. Overdue cards '
            'are counted separately above.',
            style: theme.textTheme.labelSmall?.copyWith(color: brand.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ForecastPill extends StatelessWidget {
  const _ForecastPill({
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
