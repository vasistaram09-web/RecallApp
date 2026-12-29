import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../decks/data/decks_providers.dart';
import '../../../study/domain/study_mode.dart';
import '../../domain/dashboard_statistics.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_activity_widgets.dart';
import '../widgets/dashboard_overview_widgets.dart';
import '../widgets/my_decks_dashboard_section.dart';

/// Complete live FlashFlow Dashboard displaying greeting, daily progress,
/// overview metrics, due reviews, streaks, 7-day activity chart, decks,
/// recent study activity, and quick actions backed by real SQLite data.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  void _startReview(BuildContext context, DashboardStatistics stats) {
    if (stats.primaryDueDeckId != null) {
      context.push(
        AppRoutes.studyPath(stats.primaryDueDeckId!, mode: StudyMode.due),
      );
      return;
    }
    if (stats.primaryAnyDeckId != null) {
      context.push(
        AppRoutes.studyPath(stats.primaryAnyDeckId!, mode: StudyMode.all),
      );
      return;
    }
    context.push(AppRoutes.deckCreate);
  }

  void _addFlashcard(BuildContext context, DashboardStatistics stats) {
    if (stats.primaryAnyDeckId != null) {
      context.push(AppRoutes.cardCreatePath(stats.primaryAnyDeckId!));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Create a deck first to add flashcards.')),
      );
    context.push(AppRoutes.deckCreate);
  }

  void _startStudySession(BuildContext context, DashboardStatistics stats) {
    if (stats.primaryAnyDeckId != null) {
      context.push(
        AppRoutes.studyPath(stats.primaryAnyDeckId!, mode: StudyMode.all),
      );
      return;
    }
    context.push(AppRoutes.deckCreate);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statsAsync = ref.watch(dashboardStatisticsProvider);
    final decksAsync = ref.watch(decksWithStatsStreamProvider);

    return Scaffold(
      body: SafeArea(
        child: statsAsync.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
          error: (_, _) => EmptyStateView(
            icon: Icons.error_outline_rounded,
            title: 'Unable to load dashboard',
            message: 'Something went wrong while reading your learning data.',
            actionLabel: 'Retry',
            accentColor: theme.colorScheme.error,
            onAction: () {
              ref.invalidate(dashboardStatisticsProvider);
              ref.invalidate(decksWithStatsStreamProvider);
            },
          ),
          data: (stats) {
            final decks = decksAsync.value ?? const [];

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(dashboardStatisticsProvider);
                ref.invalidate(decksWithStatsStreamProvider);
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
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.xxl,
                        ),
                        children: [
                          DashboardHeader(stats: stats),
                          const SizedBox(height: AppSpacing.md),

                          StudyProgressCard(
                            stats: stats,
                            onStartReview: () => _startReview(context, stats),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          LearningOverviewSection(stats: stats),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(title: 'Quick Actions'),
                          const SizedBox(height: AppSpacing.sm),
                          DashboardQuickActions(
                            onStartReview: () => _startReview(context, stats),
                            onCreateDeck: () =>
                                context.push(AppRoutes.deckCreate),
                            onAddFlashcard: () => _addFlashcard(context, stats),
                            onStartStudySession: () =>
                                _startStudySession(context, stats),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          DueReviewsCard(
                            stats: stats,
                            onStartReview: () => _startReview(context, stats),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(title: 'Study Streak'),
                          const SizedBox(height: AppSpacing.sm),
                          StudyStreakCard(stats: stats),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(
                            title: 'Weekly Activity',
                            subtitle: 'Cards reviewed over the last 7 days',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          WeeklyActivityChart(
                            stats: stats,
                            onStartStudying: () =>
                                _startStudySession(context, stats),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          MyDecksDashboardSection(
                            decks: decks,
                            onCreateDeck: () =>
                                context.push(AppRoutes.deckCreate),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          const SectionHeader(title: 'Recent Activity'),
                          const SizedBox(height: AppSpacing.sm),
                          RecentActivitySection(
                            activities: stats.recentActivity,
                            onStartStudying: () =>
                                _startStudySession(context, stats),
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
