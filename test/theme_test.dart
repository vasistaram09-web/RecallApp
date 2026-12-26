import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flashflow/app/theme/theme.dart';

void main() {
  group('AppTheme', () {
    test('configures light theme with FlashFlow brand extension', () {
      final theme = AppTheme.light;
      final brand = theme.extension<FlashFlowTheme>();

      expect(theme.brightness, Brightness.light);
      expect(theme.useMaterial3, isTrue);
      expect(brand, isNotNull);
      expect(brand!.brandNavy, AppColors.navy);
      expect(brand.brandTeal, AppColors.teal);
      expect(brand.brandAmber, AppColors.amber);
    });

    test('configures dark theme anchored to FlashFlow navy', () {
      final theme = AppTheme.dark;
      final brand = theme.extension<FlashFlowTheme>();

      expect(theme.brightness, Brightness.dark);
      expect(theme.useMaterial3, isTrue);
      expect(brand, isNotNull);
      expect(brand!.brandNavy, AppColors.navy);
      expect(brand.brandTeal, AppColors.teal);
      expect(brand.brandAmber, AppColors.amber);
      expect(theme.navigationBarTheme.backgroundColor, AppColors.navy);
    });

    test('FlashFlowTheme lerp interpolates smoothly', () {
      final mid = FlashFlowTheme.light.lerp(FlashFlowTheme.dark, 0.5);
      expect(mid.cardSurface, isNot(equals(FlashFlowTheme.light.cardSurface)));
      expect(mid.cardSurface, isNot(equals(FlashFlowTheme.dark.cardSurface)));
    });
  });
}
