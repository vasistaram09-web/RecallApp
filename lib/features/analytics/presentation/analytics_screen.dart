import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'providers/analytics_providers.dart';
import 'widgets/analytics_overview_section.dart';
import 'widgets/consistency_and_decks_section.dart';
import 'widgets/memory_and_forecast_widgets.dart';
import 'widgets/study_activity_and_ratings_widgets.dart';

/// Complete Analytics & Progress screen backed by real Drift SQLite aggregates
/// and interactive FL Chart visualizations.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selectedPeriod = ref.watch(analyticsPeriodProvider);
    final snapshotAsync = ref.watch(analyticsSnapshotProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats'),
        actions: [
          IconButton(
            tooltip: 'Refresh analytics',
            onPressed: () => ref.invalidate(analyticsRawDataProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: snapshotAsync.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
          error: (_, _) => EmptyStateView(
            icon: Icons.error_outline_rounded,
            title: 'Unable to load analytics',
            message: 'Something went wrong while computing your progress.',
            actionLabel: 'Retry',
            accentColor: theme.colorScheme.error,
            onAction: () => ref.invalidate(analyticsRawDataProvider),
          ),
          data: (snapshot) {
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(analyticsRawDataProvider);
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = constraints.maxWidth > 760
                      ? 720.0
                      : double.infinity;

                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.xxl,
                        ),
                        children: [
                          AnalyticsHeader(
                            selectedPeriod: selectedPeriod,
                            onPeriodChanged: ref
                                .read(analyticsPeriodProvider.notifier)
                                .setPeriod,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(title: 'Overview'),
                          const SizedBox(height: AppSpacing.sm),
                          AnalyticsOverviewGrid(snapshot: snapshot),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(
                            title: 'Study Activity',
                            subtitle: 'Daily review counts',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          StudyActivityChartCard(
                            series: snapshot.activitySeries,
                            period: snapshot.period,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(
                            title: 'Review Performance',
                            subtitle: 'Rating distribution for selected period',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          RatingPerformanceCard(
                            distribution: snapshot.ratingDistribution,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(
                            title: 'Memory Insights',
                            subtitle: 'Aggregated FSRS card parameters',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          MemoryInsightsCard(insights: snapshot.memoryInsights),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(
                            title: 'Study Consistency',
                            subtitle: 'Streaks and last 7 days',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          StudyConsistencyCard(snapshot: snapshot),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(
                            title: 'Upcoming Workload Forecast',
                            subtitle: 'Estimated due cards for the next 7 days',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          WorkloadForecastCard(
                            forecast: snapshot.workloadForecast,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(title: 'Deck Performance'),
                          const SizedBox(height: AppSpacing.sm),
                          DeckPerformanceSection(decks: snapshot.deckStats),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(
                            title: 'Recent Learning Activity',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AnalyticsRecentActivitySection(
                            activities: snapshot.recentActivity,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
