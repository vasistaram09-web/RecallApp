import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/app.dart';
import 'package:flashflow/app/theme/theme.dart';
import 'package:flashflow/core/constants/app_constants.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/onboarding/data/onboarding_providers.dart';
import 'package:flashflow/features/onboarding/domain/onboarding_state.dart';
import 'package:flashflow/features/onboarding/presentation/launch_loading_screen.dart';
import 'package:flashflow/features/onboarding/presentation/onboarding_screen.dart';
import 'package:flashflow/features/settings/data/drift_settings_repository.dart';

class _HangingOnboardingController extends OnboardingController {
  @override
  Future<OnboardingStatus> build() => Completer<OnboardingStatus>().future;
}

void main() {
  late AppDatabase db;
  late DriftSettingsRepository settings;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    settings = DriftSettingsRepository(db.appSettingsDao);
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestApp({
    ThemeMode themeMode = ThemeMode.system,
    AppDatabase? database,
  }) {
    final targetDb = database ?? db;
    return ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(targetDb)],
      child: _ThemeSeededApp(themeMode: themeMode),
    );
  }

  group('Onboarding routing & loading gate', () {
    testWidgets('shows LaunchLoadingScreen while onboarding status loads', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            onboardingControllerProvider.overrideWith(
              _HangingOnboardingController.new,
            ),
          ],
          child: const FlashFlowApp(),
        ),
      );
      await tester.pump();

      expect(find.byType(LaunchLoadingScreen), findsOneWidget);
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Today at a Glance'), findsNothing);
    });

    testWidgets('first launch routes directly to Onboarding', (tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text(AppConstants.tagline), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('Today at a Glance'), findsNothing);
    });

    testWidgets('returning user skips Onboarding and opens Today', (
      tester,
    ) async {
      await settings.saveSetting(key: OnboardingKeys.completed, value: 'true');
      await settings.saveSetting(
        key: OnboardingKeys.version,
        value: OnboardingKeys.currentVersion.toString(),
      );

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Today at a Glance'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });

    testWidgets('outdated onboarding_version re-presents Onboarding', (
      tester,
    ) async {
      await settings.saveSetting(key: OnboardingKeys.completed, value: 'true');
      await settings.saveSetting(key: OnboardingKeys.version, value: '0');

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
    });
  });

  group('Onboarding pages & navigation', () {
    testWidgets(
      'navigates all 4 pages with Next/Back, indicators, and Android back',
      (tester) async {
        await tester.pumpWidget(buildTestApp());
        await tester.pumpAndSettle();

        // Page 1: Welcome
        expect(find.text(AppConstants.tagline), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(find.bySemanticsLabel('Step 1 of 4'), findsOneWidget);
        expect(tester.getSize(find.byKey(const ValueKey('onboarding-dot-0'))).width, 34);

        // Advance to Page 2: Create Your Decks
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();
        expect(find.text('Programming'), findsOneWidget);
        expect(find.text('Mathematics'), findsOneWidget);
        expect(find.text('Vocabulary'), findsOneWidget);
        expect(find.bySemanticsLabel('Step 2 of 4'), findsOneWidget);
        expect(tester.getSize(find.byKey(const ValueKey('onboarding-dot-1'))).width, 34);

        // Android system back moves from Page 2 back to Page 1
        final popScopeFinder = find.byWidgetPredicate((w) => w is PopScope);
        expect((tester.widget(popScopeFinder) as PopScope).canPop, isFalse);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Get Started'), findsOneWidget);
        expect((tester.widget(popScopeFinder) as PopScope).canPop, isTrue);

        // Move forward to Page 3: Remember More
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Memory Retention'), findsOneWidget);
        expect(find.text('Review right before you forget'), findsOneWidget);
        expect(find.bySemanticsLabel('Step 3 of 4'), findsOneWidget);

        // Back button returns to Page 2
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Programming'), findsOneWidget);

        // Go to Page 3 -> Page 4: Smart Review
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Again'), findsOneWidget);
        expect(find.text('Hard'), findsOneWidget);
        expect(find.text('Good'), findsOneWidget);
        expect(find.text('Easy'), findsOneWidget);
        expect(find.text('Finish'), findsOneWidget);
        expect(find.text('Skip'), findsNothing);
        expect(find.bySemanticsLabel('Step 4 of 4'), findsOneWidget);
      },
    );

    testWidgets('Skip completes onboarding, persists keys, and enters Today', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Today at a Glance'), findsOneWidget);
      expect(await settings.readSetting(OnboardingKeys.completed), 'true');
      expect(
        await settings.readSetting(OnboardingKeys.version),
        OnboardingKeys.currentVersion.toString(),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });

    testWidgets('Finish persists completion and survives app restart', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      expect(find.text('Today at a Glance'), findsOneWidget);
      expect(await settings.readSetting(OnboardingKeys.completed), 'true');
      expect(
        await settings.readSetting(OnboardingKeys.version),
        OnboardingKeys.currentVersion.toString(),
      );

      // Simulate restart with a brand-new ProviderContainer on the same DB.
      final restartedContainer = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(restartedContainer.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: restartedContainer,
          child: const FlashFlowApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Today at a Glance'), findsOneWidget);

      // Verify safe reset for dev/testing re-opens Onboarding.
      await restartedContainer
          .read(onboardingControllerProvider.notifier)
          .resetOnboarding();
      await tester.pumpAndSettle();

      expect(await settings.readSetting(OnboardingKeys.completed), 'false');
      expect(await settings.readSetting(OnboardingKeys.version), '0');
      expect(find.byType(OnboardingScreen), findsOneWidget);
    });
  });

  group('Themes & responsive layout', () {
    testWidgets('renders cleanly in Light and Dark themes without exceptions', (
      tester,
    ) async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(buildTestApp(themeMode: mode));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('shows zero overflow across all 4 pages on a 320x568 screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}

class _ThemeSeededApp extends ConsumerStatefulWidget {
  const _ThemeSeededApp({required this.themeMode});

  final ThemeMode themeMode;

  @override
  ConsumerState<_ThemeSeededApp> createState() => _ThemeSeededAppState();
}

class _ThemeSeededAppState extends ConsumerState<_ThemeSeededApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(themeModeProvider.notifier).setThemeMode(widget.themeMode);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const FlashFlowApp();
  }
}
