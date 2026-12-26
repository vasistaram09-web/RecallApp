import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/widgets.dart';
import '../data/onboarding_providers.dart';
import 'widgets/onboarding_illustrations.dart';
import 'widgets/onboarding_page_frame.dart';

/// Four-page first-launch onboarding flow for FlashFlow.
///
/// Completion is persisted via `SettingsRepository` (`onboarding_completed` and
/// `onboarding_version`). Android back button navigates to the previous page
/// before allowing app exit on Page 1.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _pageCount = 4;

  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isCompleting = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int page) async {
    final target = page.clamp(0, _pageCount - 1);
    if (target == _currentPage) return;
    await _pageController.animateToPage(
      target,
      duration: AppDurations.normal,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _complete() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      await ref
          .read(onboardingControllerProvider.notifier)
          .completeOnboarding();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save onboarding progress. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final isFirstPage = _currentPage == 0;
    final isLastPage = _currentPage == _pageCount - 1;
    final isDark = theme.brightness == Brightness.dark;
    final amberAccent = isDark ? AppColors.amber : AppColors.amberAccessibleLight;
    final tealAccent = isDark ? AppColors.teal : AppColors.tealAccessibleLight;

    return PopScope(
      canPop: isFirstPage,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isFirstPage) {
          _goToPage(_currentPage - 1);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Top bar: brand mark + Skip action
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.sm,
                  0,
                ),
                child: SizedBox(
                  height: AppConstants.minTouchTarget,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const FlashFlowLogo(size: 30, showWordmark: true),
                      if (!isLastPage)
                        TextButton(
                          onPressed: _isCompleting ? null : _complete,
                          child: const Text('Skip'),
                        )
                      else
                        const SizedBox(width: 64),
                    ],
                  ),
                ),
              ),

              // Main four-page carousel
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  children: [
                    const OnboardingPageFrame(
                      eyebrow: 'Welcome to FlashFlow',
                      title: AppConstants.tagline,
                      description:
                          'A calm, offline-first spaced repetition studio '
                          'designed to turn daily review into lasting mastery.',
                      artwork: WelcomeArtwork(),
                    ),
                    OnboardingPageFrame(
                      eyebrow: 'Create Your Decks',
                      eyebrowColor: amberAccent,
                      title: 'Organize every subject with clarity',
                      description:
                          'Group flashcards into focused decks like Programming, '
                          'Mathematics, and Vocabulary so study always feels '
                          'structured.',
                      artwork: const DecksShowcaseArtwork(),
                    ),
                    OnboardingPageFrame(
                      eyebrow: 'Remember More',
                      eyebrowColor: tealAccent,
                      title: 'Review right before you forget',
                      description:
                          'Spaced repetition brings each card back just as '
                          'memory begins to fade — boosting retention in a '
                          'fraction of the time.',
                      artwork: const ForgettingCurveArtwork(),
                    ),
                    OnboardingPageFrame(
                      eyebrow: 'Smart Review',
                      eyebrowColor: amberAccent,
                      title: 'Four ratings power your FSRS schedule',
                      description:
                          'Rate each card Again, Hard, Good, or Easy. FlashFlow’s '
                          'FSRS engine adapts stability and intervals to your '
                          'exact recall.',
                      artwork: const SmartRatingsArtwork(),
                    ),
                  ],
                ),
              ),

              // Bottom indicator + navigation controls
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: brand.subtleBorder.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _OnboardingPageIndicator(
                      count: _pageCount,
                      currentIndex: _currentPage,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (isFirstPage)
                      FlashFlowPrimaryButton(
                        label: 'Get Started',
                        icon: Icons.arrow_forward_rounded,
                        isLoading: _isCompleting,
                        onPressed: () => _goToPage(1),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: FlashFlowSecondaryButton(
                              label: 'Back',
                              icon: Icons.arrow_back_rounded,
                              onPressed: _isCompleting
                                  ? null
                                  : () => _goToPage(_currentPage - 1),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            flex: 3,
                            child: FlashFlowPrimaryButton(
                              label: isLastPage ? 'Finish' : 'Next',
                              icon: isLastPage
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              isLoading: _isCompleting,
                              onPressed: isLastPage
                                  ? _complete
                                  : () => _goToPage(_currentPage + 1),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPageIndicator extends StatelessWidget {
  const _OnboardingPageIndicator({
    required this.count,
    required this.currentIndex,
  });

  final int count;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = FlashFlowTheme.of(context);
    final activeColor = theme.brightness == Brightness.dark
        ? AppColors.teal
        : AppColors.tealAccessibleLight;

    return Semantics(
      label: 'Step ${currentIndex + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (index) {
          final isActive = index == currentIndex;
          return AnimatedContainer(
            key: ValueKey('onboarding-dot-$index'),
            duration: AppDurations.normal,
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive ? activeColor : brand.subtleBorder,
              borderRadius: AppRadii.pillBorder,
            ),
          );
        }),
      ),
    );
  }
}
