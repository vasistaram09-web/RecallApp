import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/theme/theme.dart';
import 'package:flashflow/core/constants/app_constants.dart';
import 'package:flashflow/core/widgets/widgets.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('FlashFlowLogo renders wordmark and tagline when enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const FlashFlowLogo(
          showWordmark: true,
          showTagline: true,
        ),
      ),
    );

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.tagline), findsOneWidget);
  });

  testWidgets('FlashFlowPrimaryButton invokes callback and shows spinner', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      _wrap(
        FlashFlowPrimaryButton(
          label: 'Continue',
          onPressed: () => tapped++,
        ),
      ),
    );

    await tester.tap(find.text('Continue'));
    expect(tapped, 1);

    await tester.pumpWidget(
      _wrap(
        FlashFlowPrimaryButton(
          label: 'Continue',
          isLoading: true,
          onPressed: () => tapped++,
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('AppSurfaceCard triggers onTap callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AppSurfaceCard(
          onTap: () => tapped = true,
          child: const Text('Card body'),
        ),
      ),
    );

    await tester.tap(find.text('Card body'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets('EmptyStateView renders content and optional action', (
    tester,
  ) async {
    var acted = false;
    await tester.pumpWidget(
      _wrap(
        EmptyStateView(
          icon: Icons.style_outlined,
          title: 'No decks yet',
          message: 'Create your first deck to start learning.',
          actionLabel: 'Create Deck',
          onAction: () => acted = true,
        ),
      ),
    );

    expect(find.text('No decks yet'), findsOneWidget);
    await tester.tap(find.text('Create Deck'));
    expect(acted, isTrue);
  });
}
