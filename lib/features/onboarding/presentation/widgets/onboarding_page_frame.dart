import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme.dart';

/// Responsive, overflow-safe frame used by each onboarding page.
///
/// Adapts gracefully to compact Android screens and larger viewports by
/// centering content while allowing vertical scrolling whenever height is tight.
class OnboardingPageFrame extends StatelessWidget {
  const OnboardingPageFrame({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.artwork,
    this.eyebrowColor,
    this.footerNote,
  });

  final String eyebrow;
  final String title;
  final String description;
  final Widget artwork;
  final Color? eyebrowColor;
  final Widget? footerNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final accent =
        eyebrowColor ??
        (theme.brightness == Brightness.dark
            ? AppColors.teal
            : AppColors.tealAccessibleLight);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 520;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: isCompact ? AppSpacing.sm : AppSpacing.md,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight -
                      (isCompact ? AppSpacing.lg : AppSpacing.xl))
                  .clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: isCompact ? 180.0 : 220.0,
                  ),
                  child: Center(child: artwork),
                ),
                SizedBox(height: isCompact ? AppSpacing.md : AppSpacing.xl),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: AppRadii.pillBorder,
                  ),
                  child: Text(
                    eyebrow.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: (isCompact
                          ? theme.textTheme.headlineMedium
                          : theme.textTheme.headlineLarge)
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: AppSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    description,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: brand.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
                if (footerNote != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  footerNote!,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
