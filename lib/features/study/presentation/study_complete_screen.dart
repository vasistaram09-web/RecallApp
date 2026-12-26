import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/study_mode.dart';
import '../domain/study_session_state.dart';

/// Displays an accurate summary produced exclusively from persisted reviews
/// submitted during the just-completed study session.
class StudyCompleteScreen extends StatelessWidget {
  const StudyCompleteScreen({
    super.key,
    required this.deckId,
    this.summary,
  });

  final int deckId;
  final StudySessionSummary? summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tealAccent = isDark
        ? AppColors.teal
        : AppColors.tealAccessibleLight;

    final data = summary;
    if (data == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Session Complete')),
        body: EmptyStateView(
          icon: Icons.check_circle_outline_rounded,
          title: 'Study session finished',
          message:
              'Head back to your deck to start a fresh session or return to '
              'Today.',
          actionLabel: 'Return to Deck',
          accentColor: tealAccent,
          onAction: () => context.go(AppRoutes.deckDetailsPath(deckId)),
        ),
      );
    }

    final percent = (data.completionProgress * 100).round();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Session Complete'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xxl,
          ),
          children: [
            // Hero summary card
            AppSurfaceCard(
              padding: AppSpacing.cardPaddingLarge,
              borderRadius: AppRadii.xlBorder,
              borderColor: tealAccent.withValues(alpha: isDark ? 0.42 : 0.30),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  brand.heroGradientStart,
                  brand.heroGradientEnd,
                ],
              ),
              child: Column(
                children: [
                  ProgressRing(
                    progress: data.completionProgress,
                    size: 96,
                    strokeWidth: 8,
                    color: AppColors.teal,
                    trackColor: Colors.white.withValues(alpha: 0.16),
                    center: Text(
                      '$percent%',
                      style: theme.textTheme.titleLarge?.tabular.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Great work!',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'You reviewed ${data.reviewedCount} '
                    '${data.reviewedCount == 1 ? 'card' : 'cards'} '
                    'in ${data.deckName.isEmpty ? 'this deck' : data.deckName}.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFD5DFEC),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Overview stats
            const SectionHeader(title: 'Session Summary'),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: StatPill(
                    value: '${data.reviewedCount}',
                    label: 'Reviewed',
                    icon: Icons.layers_outlined,
                    accentColor: tealAccent,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StatPill(
                    value: formatSessionDuration(data.duration),
                    label: 'Duration',
                    icon: Icons.timer_outlined,
                    accentColor: isDark
                        ? AppColors.amber
                        : AppColors.amberAccessibleLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Rating breakdown
            const SectionHeader(title: 'Rating Breakdown'),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _RatingCountTile(
                    label: 'Again',
                    count: data.againCount,
                    color: isDark
                        ? AppColors.ratingAgainDark
                        : AppColors.ratingAgainLight,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _RatingCountTile(
                    label: 'Hard',
                    count: data.hardCount,
                    color: isDark
                        ? AppColors.ratingHardDark
                        : AppColors.ratingHardLight,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _RatingCountTile(
                    label: 'Good',
                    count: data.goodCount,
                    color: isDark
                        ? AppColors.ratingGoodDark
                        : AppColors.ratingGoodLight,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _RatingCountTile(
                    label: 'Easy',
                    count: data.easyCount,
                    color: isDark
                        ? AppColors.ratingEasyDark
                        : AppColors.ratingEasyLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),

            // Actions
            FlashFlowPrimaryButton(
              label: 'Study Again',
              icon: Icons.replay_rounded,
              onPressed: () => context.go(
                AppRoutes.studyPath(
                  deckId,
                  mode: data.mode == StudyMode.due
                      ? StudyMode.due
                      : StudyMode.all,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: FlashFlowSecondaryButton(
                    label: 'Return to Deck',
                    onPressed: () =>
                        context.go(AppRoutes.deckDetailsPath(deckId)),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FlashFlowSecondaryButton(
                    label: 'Return to Today',
                    onPressed: () => context.go(AppRoutes.today),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingCountTile extends StatelessWidget {
  const _RatingCountTile({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.09),
        borderRadius: AppRadii.mdBorder,
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: theme.textTheme.titleLarge?.tabular.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: FlashFlowTheme.of(context).textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
