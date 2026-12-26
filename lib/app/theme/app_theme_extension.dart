import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Brand-specific theme extension carrying FlashFlow semantic colors
/// that don't map cleanly onto Material's default `ColorScheme`.
@immutable
class FlashFlowTheme extends ThemeExtension<FlashFlowTheme> {
  const FlashFlowTheme({
    required this.brandNavy,
    required this.brandTeal,
    required this.brandAmber,
    required this.cardSurface,
    required this.subtleBorder,
    required this.textSecondary,
    required this.textMuted,
    required this.tealSoft,
    required this.amberSoft,
    required this.ratingAgain,
    required this.ratingHard,
    required this.ratingGood,
    required this.ratingEasy,
    required this.heroGradientStart,
    required this.heroGradientEnd,
  });

  final Color brandNavy;
  final Color brandTeal;
  final Color brandAmber;
  final Color cardSurface;
  final Color subtleBorder;
  final Color textSecondary;
  final Color textMuted;
  final Color tealSoft;
  final Color amberSoft;
  final Color ratingAgain;
  final Color ratingHard;
  final Color ratingGood;
  final Color ratingEasy;
  final Color heroGradientStart;
  final Color heroGradientEnd;

  static const FlashFlowTheme light = FlashFlowTheme(
    brandNavy: AppColors.navy,
    brandTeal: AppColors.teal,
    brandAmber: AppColors.amber,
    cardSurface: AppColors.lightSurface,
    subtleBorder: AppColors.lightBorder,
    textSecondary: AppColors.lightTextSecondary,
    textMuted: AppColors.lightTextMuted,
    tealSoft: AppColors.tealContainerLight,
    amberSoft: AppColors.amberContainerLight,
    ratingAgain: AppColors.ratingAgainLight,
    ratingHard: AppColors.ratingHardLight,
    ratingGood: AppColors.ratingGoodLight,
    ratingEasy: AppColors.ratingEasyLight,
    heroGradientStart: AppColors.navy,
    heroGradientEnd: Color(0xFF1B2B44),
  );

  static const FlashFlowTheme dark = FlashFlowTheme(
    brandNavy: AppColors.navy,
    brandTeal: AppColors.teal,
    brandAmber: AppColors.amber,
    cardSurface: AppColors.darkSurfaceCard,
    subtleBorder: AppColors.darkBorder,
    textSecondary: AppColors.darkTextSecondary,
    textMuted: AppColors.darkTextMuted,
    tealSoft: AppColors.tealContainerDark,
    amberSoft: AppColors.amberContainerDark,
    ratingAgain: AppColors.ratingAgainDark,
    ratingHard: AppColors.ratingHardDark,
    ratingGood: AppColors.ratingGoodDark,
    ratingEasy: AppColors.ratingEasyDark,
    heroGradientStart: Color(0xFF16243A),
    heroGradientEnd: Color(0xFF0E1A2B),
  );

  static FlashFlowTheme of(BuildContext context) {
    final extension = Theme.of(context).extension<FlashFlowTheme>();
    assert(extension != null, 'FlashFlowTheme is missing from ThemeData.');
    return extension ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  FlashFlowTheme copyWith({
    Color? brandNavy,
    Color? brandTeal,
    Color? brandAmber,
    Color? cardSurface,
    Color? subtleBorder,
    Color? textSecondary,
    Color? textMuted,
    Color? tealSoft,
    Color? amberSoft,
    Color? ratingAgain,
    Color? ratingHard,
    Color? ratingGood,
    Color? ratingEasy,
    Color? heroGradientStart,
    Color? heroGradientEnd,
  }) {
    return FlashFlowTheme(
      brandNavy: brandNavy ?? this.brandNavy,
      brandTeal: brandTeal ?? this.brandTeal,
      brandAmber: brandAmber ?? this.brandAmber,
      cardSurface: cardSurface ?? this.cardSurface,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      tealSoft: tealSoft ?? this.tealSoft,
      amberSoft: amberSoft ?? this.amberSoft,
      ratingAgain: ratingAgain ?? this.ratingAgain,
      ratingHard: ratingHard ?? this.ratingHard,
      ratingGood: ratingGood ?? this.ratingGood,
      ratingEasy: ratingEasy ?? this.ratingEasy,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
    );
  }

  @override
  FlashFlowTheme lerp(ThemeExtension<FlashFlowTheme>? other, double t) {
    if (other is! FlashFlowTheme) return this;
    return FlashFlowTheme(
      brandNavy: Color.lerp(brandNavy, other.brandNavy, t)!,
      brandTeal: Color.lerp(brandTeal, other.brandTeal, t)!,
      brandAmber: Color.lerp(brandAmber, other.brandAmber, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      subtleBorder: Color.lerp(subtleBorder, other.subtleBorder, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      tealSoft: Color.lerp(tealSoft, other.tealSoft, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      ratingAgain: Color.lerp(ratingAgain, other.ratingAgain, t)!,
      ratingHard: Color.lerp(ratingHard, other.ratingHard, t)!,
      ratingGood: Color.lerp(ratingGood, other.ratingGood, t)!,
      ratingEasy: Color.lerp(ratingEasy, other.ratingEasy, t)!,
      heroGradientStart: Color.lerp(
        heroGradientStart,
        other.heroGradientStart,
        t,
      )!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
    );
  }
}
