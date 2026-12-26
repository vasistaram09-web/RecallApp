import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/widgets.dart';
import '../features/analytics/presentation/analytics_screen.dart';
import '../features/cards/presentation/card_details_screen.dart';
import '../features/cards/presentation/card_form_screen.dart';
import '../features/cards/presentation/deck_cards_screen.dart';
import '../features/decks/presentation/deck_details_screen.dart';
import '../features/decks/presentation/deck_form_screen.dart';
import '../features/decks/presentation/decks_screen.dart';
import '../features/home/presentation/today_screen.dart';
import '../features/onboarding/data/onboarding_providers.dart';
import '../features/onboarding/presentation/launch_loading_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/study/domain/study_mode.dart';
import '../features/study/domain/study_session_state.dart';
import '../features/study/presentation/focus_mode_screen.dart';
import '../features/study/presentation/study_complete_screen.dart';
import '../features/study/presentation/study_session_screen.dart';
import 'app_shell.dart';

/// Centralized route paths and helpers for FlashFlow.
abstract final class AppRoutes {
  static const String launch = '/launch';
  static const String onboarding = '/onboarding';
  static const String today = '/today';
  static const String decks = '/decks';
  static const String deckCreate = '/decks/new';
  static const String deckDetails = '/decks/:deckId';
  static const String deckEdit = '/decks/:deckId/edit';
  static const String deckCards = '/decks/:deckId/cards';
  static const String cardCreate = '/decks/:deckId/cards/new';
  static const String cardDetails = '/decks/:deckId/cards/:cardId';
  static const String cardEdit = '/decks/:deckId/cards/:cardId/edit';
  static const String study = '/study/:deckId';
  static const String studyComplete = '/study/:deckId/complete';
  static const String focus = '/focus';
  static const String stats = '/stats';
  static const String settings = '/settings';

  static String deckDetailsPath(int deckId) => '/decks/$deckId';
  static String deckEditPath(int deckId) => '/decks/$deckId/edit';
  static String deckCardsPath(int deckId) => '/decks/$deckId/cards';
  static String cardCreatePath(int deckId) => '/decks/$deckId/cards/new';
  static String cardDetailsPath(int deckId, int cardId) =>
      '/decks/$deckId/cards/$cardId';
  static String cardEditPath(int deckId, int cardId) =>
      '/decks/$deckId/cards/$cardId/edit';
  static String studyPath(int deckId, {StudyMode mode = StudyMode.due}) =>
      '/study/$deckId?mode=${mode.name}';
  static String studyCompletePath(int deckId) => '/study/$deckId/complete';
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
      GoRoute(
        path: AppRoutes.focus,
        name: 'focus',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const FocusModeScreen(),
      ),
      GoRoute(
        path: AppRoutes.study,
        name: 'study',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final deckId = int.tryParse(state.pathParameters['deckId'] ?? '');
          if (deckId == null || deckId <= 0) {
            return const _InvalidDeckRouteScreen();
          }
          final mode = StudyMode.fromQueryParam(
            state.uri.queryParameters['mode'],
          );
          return StudySessionScreen(deckId: deckId, mode: mode);
        },
        routes: [
          GoRoute(
            path: 'complete',
            name: 'studyComplete',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) {
              final deckId = int.tryParse(state.pathParameters['deckId'] ?? '');
              if (deckId == null || deckId <= 0) {
                return const _InvalidDeckRouteScreen();
              }
              final summary = state.extra is StudySessionSummary
                  ? state.extra! as StudySessionSummary
                  : null;
              return StudyCompleteScreen(deckId: deckId, summary: summary);
            },
          ),
        ],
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
                routes: [
                  // Declared before `:deckId` so `/decks/new` never collides.
                  GoRoute(
                    path: 'new',
                    name: 'deckCreate',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const DeckFormScreen(),
                  ),
                  GoRoute(
                    path: ':deckId',
                    name: 'deckDetails',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) {
                      final deckId = int.tryParse(
                        state.pathParameters['deckId'] ?? '',
                      );
                      if (deckId == null || deckId <= 0) {
                        return const _InvalidDeckRouteScreen();
                      }
                      return DeckDetailsScreen(deckId: deckId);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        name: 'deckEdit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final deckId = int.tryParse(
                            state.pathParameters['deckId'] ?? '',
                          );
                          if (deckId == null || deckId <= 0) {
                            return const _InvalidDeckRouteScreen();
                          }
                          return DeckFormScreen(deckId: deckId);
                        },
                      ),
                      GoRoute(
                        path: 'cards',
                        name: 'deckCards',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final deckId = int.tryParse(
                            state.pathParameters['deckId'] ?? '',
                          );
                          if (deckId == null || deckId <= 0) {
                            return const _InvalidDeckRouteScreen();
                          }
                          return DeckCardsScreen(deckId: deckId);
                        },
                        routes: [
                          // Declared before `:cardId` so `/cards/new` never collides.
                          GoRoute(
                            path: 'new',
                            name: 'cardCreate',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final deckId = int.tryParse(
                                state.pathParameters['deckId'] ?? '',
                              );
                              if (deckId == null || deckId <= 0) {
                                return const _InvalidDeckRouteScreen();
                              }
                              return CardFormScreen(deckId: deckId);
                            },
                          ),
                          GoRoute(
                            path: ':cardId',
                            name: 'cardDetails',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) {
                              final deckId = int.tryParse(
                                state.pathParameters['deckId'] ?? '',
                              );
                              final cardId = int.tryParse(
                                state.pathParameters['cardId'] ?? '',
                              );
                              if (deckId == null || deckId <= 0) {
                                return const _InvalidDeckRouteScreen();
                              }
                              if (cardId == null || cardId <= 0) {
                                return _InvalidCardRouteScreen(deckId: deckId);
                              }
                              return CardDetailsScreen(
                                deckId: deckId,
                                cardId: cardId,
                              );
                            },
                            routes: [
                              GoRoute(
                                path: 'edit',
                                name: 'cardEdit',
                                parentNavigatorKey: _rootNavigatorKey,
                                builder: (context, state) {
                                  final deckId = int.tryParse(
                                    state.pathParameters['deckId'] ?? '',
                                  );
                                  final cardId = int.tryParse(
                                    state.pathParameters['cardId'] ?? '',
                                  );
                                  if (deckId == null || deckId <= 0) {
                                    return const _InvalidDeckRouteScreen();
                                  }
                                  if (cardId == null || cardId <= 0) {
                                    return _InvalidCardRouteScreen(
                                      deckId: deckId,
                                    );
                                  }
                                  return CardFormScreen(
                                    deckId: deckId,
                                    cardId: cardId,
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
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

class _InvalidDeckRouteScreen extends StatelessWidget {
  const _InvalidDeckRouteScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deck')),
      body: EmptyStateView(
        icon: Icons.folder_off_outlined,
        title: 'Invalid deck link',
        message: 'The requested deck could not be found.',
        actionLabel: 'Back to My Decks',
        onAction: () => context.go(AppRoutes.decks),
      ),
    );
  }
}

class _InvalidCardRouteScreen extends StatelessWidget {
  const _InvalidCardRouteScreen({required this.deckId});

  final int deckId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Card')),
      body: EmptyStateView(
        icon: Icons.note_outlined,
        title: 'Invalid card link',
        message: 'The requested flashcard could not be found.',
        actionLabel: 'Back to Cards',
        onAction: () => context.go(AppRoutes.deckCardsPath(deckId)),
      ),
    );
  }
}
