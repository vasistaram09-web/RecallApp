import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/widgets.dart';
import '../data/onboarding_providers.dart';

/// Minimal branded launch gate shown while persisted onboarding state is loaded
/// from SQLite, preventing any visual flash of the wrong start screen.
class LaunchLoadingScreen extends ConsumerWidget {
  const LaunchLoadingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final onboardingState = ref.watch(onboardingControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FlashFlowLogo(size: 72),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppConstants.appName,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppConstants.tagline,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: brand.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (onboardingState.hasError) ...[
                  Text(
                    'Unable to read startup preferences.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FlashFlowPrimaryButton(
                    label: 'Retry',
                    icon: Icons.refresh_rounded,
                    expand: false,
                    onPressed: () {
                      ref.read(onboardingControllerProvider.notifier).retry();
                    },
                  ),
                ] else ...[
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: theme.brightness == Brightness.dark
                          ? AppColors.teal
                          : AppColors.tealAccessibleLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
