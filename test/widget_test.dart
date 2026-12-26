import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/app.dart';
import 'package:flashflow/app/theme/theme.dart';
import 'package:flashflow/core/constants/app_constants.dart';

void main() {
  testWidgets('App boots on Today tab and switches across all four tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: FlashFlowApp()));
    await tester.pumpAndSettle();

    // Initial route is Today
    expect(find.text(AppConstants.tagline), findsOneWidget);
    expect(find.text('Today at a Glance'), findsOneWidget);

    // Switch to Decks
    await tester.tap(find.text('Decks'));
    await tester.pumpAndSettle();
    expect(find.text('Your decks will live here'), findsOneWidget);

    // Switch to Stats
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('Memory insights coming soon'), findsOneWidget);

    // Switch to Settings
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Theme Mode'), findsOneWidget);
  });

  testWidgets('ThemeMode defaults to system and updates from Settings', (
    tester,
  ) async {
    final container = ProviderContainer();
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
  });
}
