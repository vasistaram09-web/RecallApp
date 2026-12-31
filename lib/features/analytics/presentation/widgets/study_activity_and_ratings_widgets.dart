import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/domain/dashboard_statistics.dart';
import '../../domain/analytics_models.dart';

/// Interactive FL Chart bar visualization of daily review activity.
class StudyActivityChartCard extends StatelessWidget {
  const StudyActivityChartCard({
    super.key,
    required this.series,
    required this.period,
  });

  final List<DailyReviewActivity> series;
  final AnalyticsPeriod period;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teal = isDark ? AppColors.teal : AppColors.tealAccessibleLight;
    final amber = isDark ? AppColors.amber : AppColors.amberAccessibleLight;

    final hasData = series.any((d) => d.reviewCount > 0);
    if (!hasData) {
      return AppSurfaceCard(
        padding: AppSpacing.cardPaddingLarge,
        borderRadius: AppRadii.lgBorder,
        child: Column(
          children: [
            Icon(Icons.bar_chart_rounded, size: 36, color: brand.textMuted),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'No review activity yet',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Complete a study session to see your daily review chart.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: brand.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    final maxCount = series.fold<int>(
      1,
      (prev, item) => item.reviewCount > prev ? item.reviewCount : prev,
    );
    final maxY = (maxCount <= 4 ? 5 : (maxCount * 1.2).ceil()).toDouble();
    final isDense = series.length > 10;

    return AppSurfaceCard(
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (period == AnalyticsPeriod.allTime)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                'Showing most recent 30 days • Overview totals include all time',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: brand.textMuted,
                ),
              ),
            ),
          SizedBox(
            height: 200,
            child: BarChart(
              duration: Duration.zero,
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                minY: 0,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: (maxY / 4).ceilToDouble().clamp(1, 1000),
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: brand.subtleBorder.withValues(alpha: 0.55),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) =>
                        isDark ? AppColors.darkSurfaceCard : AppColors.navy,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final day = series[group.x];
                      final label = DateFormat.MMMd().format(day.date);
                      return BarTooltipItem(
                        '$label\n${day.reviewCount} '
                        '${day.reviewCount == 1 ? 'review' : 'reviews'}',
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
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: (maxY / 4).ceilToDouble().clamp(1, 1000),
                      getTitlesWidget: (value, meta) {
                        if (value == meta.max && value % 1 != 0) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          value.toInt().toString(),
                          style: theme.textTheme.labelSmall?.tabular.copyWith(
                            color: brand.textMuted,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= series.length) {
                          return const SizedBox.shrink();
                        }
                        if (isDense &&
                            idx % 6 != 0 &&
                            idx != series.length - 1) {
                          return const SizedBox.shrink();
                        }
                        final day = series[idx];
                        final text = isDense
                            ? DateFormat('d').format(day.date)
                            : DateFormat.E().format(day.date).substring(0, 3);
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            text,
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
                  for (var i = 0; i < series.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: series[i].reviewCount.toDouble(),
                          width: isDense ? 5 : 18,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                          color: series[i].reviewCount == 0
                              ? brand.subtleBorder.withValues(alpha: 0.3)
                              : series[i].isToday
                              ? amber
                              : teal,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive FL Chart donut chart and legend for review ratings.
class RatingPerformanceCard extends StatelessWidget {
  const RatingPerformanceCard({super.key, required this.distribution});

  final RatingDistribution distribution;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final againColor = isDark
        ? AppColors.ratingAgainDark
        : AppColors.ratingAgainLight;
    final hardColor = isDark
        ? AppColors.ratingHardDark
        : AppColors.ratingHardLight;
    final goodColor = isDark
        ? AppColors.ratingGoodDark
        : AppColors.ratingGoodLight;
    final easyColor = isDark
        ? AppColors.ratingEasyDark
        : AppColors.ratingEasyLight;

    if (distribution.isEmpty) {
      return AppSurfaceCard(
        padding: AppSpacing.cardPaddingLarge,
        borderRadius: AppRadii.lgBorder,
        child: Column(
          children: [
            Icon(Icons.donut_large_rounded, size: 34, color: brand.textMuted),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'No ratings in this period',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Review ratings (Again, Hard, Good, Easy) will break down here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: brand.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    final segments = [
      (
        label: 'Again',
        count: distribution.againCount,
        percent: distribution.againPercent,
        color: againColor,
      ),
      (
        label: 'Hard',
        count: distribution.hardCount,
        percent: distribution.hardPercent,
        color: hardColor,
      ),
      (
        label: 'Good',
        count: distribution.goodCount,
        percent: distribution.goodPercent,
        color: goodColor,
      ),
      (
        label: 'Easy',
        count: distribution.easyCount,
        percent: distribution.easyPercent,
        color: easyColor,
      ),
    ];

    return AppSurfaceCard(
      padding: AppSpacing.cardPadding,
      borderRadius: AppRadii.lgBorder,
      child: Row(
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  duration: Duration.zero,
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 34,
                    sections: [
                      for (final seg in segments)
                        if (seg.count > 0)
                          PieChartSectionData(
                            value: seg.count.toDouble(),
                            color: seg.color,
                            showTitle: false,
                            radius: 20,
                          ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${distribution.total}',
                      style: theme.textTheme.titleMedium?.tabular.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'reviews',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: brand.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              children: [
                for (final seg in segments)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: seg.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            seg.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${seg.count}',
                          style: theme.textTheme.labelMedium?.tabular.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 42,
                          child: Text(
                            '${seg.percent.round()}%',
                            textAlign: TextAlign.right,
                            style: theme.textTheme.labelSmall?.tabular.copyWith(
                              color: brand.textMuted,
                            ),
                          ),
                        ),
                      ],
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
