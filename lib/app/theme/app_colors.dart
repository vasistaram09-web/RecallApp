import 'package:material_ui/material_ui.dart';

/// Raw brand and semantic color definitions for FlashFlow.
///
/// Prefer reading colors through `Theme.of(context).colorScheme` or
/// `FlashFlowTheme.of(context)` inside widgets so light/dark modes stay
/// consistent.
abstract final class AppColors {
  // Brand anchors
  static const Color navy = Color(0xFF101827);
  static const Color teal = Color(0xFF17B8A6);
  static const Color amber = Color(0xFFF4B860);

  // Accessible light-mode brand variants (AA contrast with white foreground)
  static const Color tealAccessibleLight = Color(0xFF0B7E72);
  static const Color tealContainerLight = Color(0xFFD8F5F1);
  static const Color amberAccessibleLight = Color(0xFF9A6211);
  static const Color amberContainerLight = Color(0xFFFDEFD8);

  // Dark-mode brand containers
  static const Color tealContainerDark = Color(0xFF0E3A36);
  static const Color amberContainerDark = Color(0xFF3E2D13);

  // Light surfaces & ink
  static const Color lightBackground = Color(0xFFF5F7FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainer = Color(0xFFEDF1F7);
  static const Color lightSurfaceContainerHigh = Color(0xFFE3E9F2);
  static const Color lightBorder = Color(0xFFD9E1EC);
  static const Color lightTextPrimary = navy;
  static const Color lightTextSecondary = Color(0xFF4F5E72);
  static const Color lightTextMuted = Color(0xFF738296);

  // Dark surfaces & ink (anchored to Navy #101827)
  static const Color darkBackground = Color(0xFF0B111C);
  static const Color darkSurface = navy;
  static const Color darkSurfaceCard = Color(0xFF151F30);
  static const Color darkSurfaceContainer = Color(0xFF1B273B);
  static const Color darkSurfaceContainerHigh = Color(0xFF23324B);
  static const Color darkBorder = Color(0xFF283851);
  static const Color darkTextPrimary = Color(0xFFF3F6FA);
  static const Color darkTextSecondary = Color(0xFFA9B7C9);
  static const Color darkTextMuted = Color(0xFF73849A);

  // FSRS rating & semantic colors
  static const Color errorLight = Color(0xFFC9343C);
  static const Color errorDark = Color(0xFFF2737A);
  static const Color ratingAgainLight = errorLight;
  static const Color ratingAgainDark = errorDark;
  static const Color ratingHardLight = Color(0xFFB87514);
  static const Color ratingHardDark = amber;
  static const Color ratingGoodLight = tealAccessibleLight;
  static const Color ratingGoodDark = teal;
  static const Color ratingEasyLight = Color(0xFF2563EB);
  static const Color ratingEasyDark = Color(0xFF60A5FA);

  // Deck accent palette for user customization
  static const List<Color> deckPalette = [
    teal,
    amber,
    Color(0xFF4F7DF3),
    Color(0xFF8B6CEF),
    Color(0xFFEC6A8D),
    Color(0xFF3CB371),
    Color(0xFF38BDF8),
    Color(0xFFFB7185),
  ];
}
