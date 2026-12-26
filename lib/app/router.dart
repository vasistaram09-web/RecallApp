import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/analytics/presentation/analytics_screen.dart';
import '../features/decks/presentation/decks_screen.dart';
import '../features/home/presentation/today_screen.dart';
import '../features/onboarding/data/onboarding_providers.dart';
import '../features/onboarding/presentation/launch_loading_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'app_shell.dart';

/// Centralized route paths and names for FlashFlow.
abstract final class AppRoutes {
  static const String launch = '/launch';
  static const String onboarding = '/onboarding';
  static const String today = '/today';
  static const String decks = '/decks';
  static const String stats = '/stats';
  static const String settings = '/settings';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Bridges Riverpod onboarding state changes to GoRouter's refresh listenable
/// so the router instance stays alive without recreating navigation state.
class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen(onboardingControllerProvider, (_, _) {
    refreshNotifier.notify();
  });

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.launch,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final onboardingAsync = ref.read(onboardingControllerProvider);
      final location = state.matchedLocation;
      final isOnLaunch = location == AppRoutes.launch;
      final isOnOnboarding = location == AppRoutes.onboarding;

      // Stay on the branded loading gate until onboarding status resolves
      // so neither Today nor Onboarding flashes prematurely.
      if (onboardingAsync.isLoading || onboardingAsync.hasError) {
        return isOnLaunch ? null : AppRoutes.launch;
      }

      final status = onboardingAsync.value;
      final completed = status?.shouldSkipOnboarding ?? false;

      if (!completed) {
        return isOnOnboarding ? null : AppRoutes.onboarding;
      }

      if (isOnLaunch || isOnOnboarding) {
        return AppRoutes.today;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.launch,
        name: 'launch',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: LaunchLoadingScreen()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: OnboardingScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                name: 'today',
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: TodayScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.decks,
                name: 'decks',
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: DecksScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.stats,
                name: 'stats',
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: AnalyticsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                name: 'settings',
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: SettingsScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});
