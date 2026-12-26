import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/app.dart';
import 'package:flashflow/app/theme/theme.dart';
import 'package:flashflow/core/constants/app_constants.dart';
import 'package:flashflow/core/database/app_database.dart';
import 'package:flashflow/core/database/database_provider.dart';
import 'package:flashflow/features/onboarding/domain/onboarding_state.dart';
import 'package:flashflow/features/settings/data/drift_settings_repository.dart';

Future<AppDatabase> _createCompletedOnboardingDb() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final settings = DriftSettingsRepository(db.appSettingsDao);
  await settings.saveSetting(key: OnboardingKeys.completed, value: 'true');
  await settings.saveSetting(
    key: OnboardingKeys.version,
    value: OnboardingKeys.currentVersion.toString(),
  );
  return db;
}

void main() {
  testWidgets('App boots on Today tab and switches across all four tabs', (
    tester,
  ) async {
    final db = await _createCompletedOnboardingDb();
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const FlashFlowApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Initial route for returning user is Today
    expect(find.text(AppConstants.tagline), findsOneWidget);
    expect(find.text('Today at a Glance'), findsOneWidget);

    // Switch to Decks
    await tester.tap(find.text('Decks'));
    await tester.pumpAndSettle();
    expect(find.text('My Decks'), findsOneWidget);
    expect(find.text('No decks yet'), findsOneWidget);

    // Switch to Stats
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('Memory insights coming soon'), findsOneWidget);

    // Switch to Settings
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Theme Mode'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('ThemeMode defaults to system and updates from Settings', (
    tester,
  ) async {
    final db = await _createCompletedOnboardingDb();
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.system);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FlashFlowApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.light);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.system);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
