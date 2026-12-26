import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/widgets.dart';

/// Module 1 shell for the Today dashboard.
///
/// Live due queues, daily goal progress, and streaks connect in Modules 2–8.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const FlashFlowLogo(size: 34, showWordmark: true),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: brand.amberSoft,
                borderRadius: AppRadii.pillBorder,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 16,
                    color: theme.brightness == Brightness.dark
                        ? AppColors.amber
                        : AppColors.amberAccessibleLight,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '0d',
                    style: theme.textTheme.labelMedium?.tabular.copyWith(
                      color: theme.brightness == Brightness.dark
                          ? AppColors.amber
                          : AppColors.amberAccessibleLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            AppSurfaceCard(
              padding: AppSpacing.cardPaddingLarge,
              borderRadius: AppRadii.xlBorder,
              borderColor: AppColors.teal.withValues(alpha: 0.25),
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
                                'READY FOR FOCUS',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.teal,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              AppConstants.tagline,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Your offline-first spaced repetition workspace '
                              'is ready to build.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFFB9C6D8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      ProgressRing(
                        progress: 0,
                        size: 72,
                        strokeWidth: 7,
                        color: AppColors.teal,
                        trackColor: Colors.white.withValues(alpha: 0.12),
                        center: Text(
                          '0%',
                          style: theme.textTheme.labelMedium?.tabular.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: () => context.go(AppRoutes.decks),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: AppColors.navy,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    icon: const Icon(Icons.style_rounded, size: 19),
                    label: const Text('Explore Decks'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
              title: 'Today at a Glance',
              subtitle: 'Connects to Drift SQLite & FSRS in upcoming modules',
            ),
            const SizedBox(height: AppSpacing.sm),
            const Row(
              children: [
                Expanded(
                  child: StatPill(
                    value: '0',
                    label: 'Due Now',
                    icon: Icons.bolt_rounded,
                    accentColor: AppColors.teal,
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StatPill(
                    value: '0',
                    label: 'New Cards',
                    icon: Icons.auto_awesome_rounded,
                    accentColor: AppColors.amber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Row(
              children: [
                Expanded(
                  child: StatPill(
                    value: '0/${AppConstants.defaultDailyReviewGoal}',
                    label: 'Daily Goal',
                    icon: Icons.track_changes_rounded,
                    accentColor: AppColors.teal,
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StatPill(
                    value: '90%',
                    label: 'Target Ret.',
                    icon: Icons.psychology_rounded,
                    accentColor: AppColors.amber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppSurfaceCard(
              onTap: () => context.go(AppRoutes.settings),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: brand.tealSoft,
                      borderRadius: AppRadii.mdBorder,
                    ),
                    child: Icon(
                      Icons.palette_outlined,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Preview Light & Dark Themes',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Follows system appearance by default. Adjust '
                          'anytime in Settings.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: brand.textMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
