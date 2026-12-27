import 'package:material_ui/material_ui.dart';

/// Design tokens, fonts, and Lottie asset paths for CornerCut (`UI-FLOW.md` §2).
class AppTheme {
  const AppTheme._();

  // Colors
  static const Color bg = Color(0xFF171717);
  static const Color surface = Color(0xFF1E1F22);
  static const Color surfaceRaised = Color(0xFF2B2D31);
  static const Color textPrimary = Color(0xFFF5F3EE);
  static const Color textMuted = Color(0xFFB4B9C0);
  static const Color primary = Color(0xFF58CC02);
  static const Color primaryLedge = Color(0xFF46A302);
  static const Color secondaryLedge = Color(0xFF18191C);
  static const Color onPrimary = Color(0xFF17181C);
  static const Color streak = Color(0xFFFF7A45);
  static const Color inspection = Color(0xFFFBBF24);
  static const Color holding = Color(0xFFFF6B6B);
  static const Color ready = Color(0xFF58CC02);

  // Fonts
  static const String headingFontFamily = 'Nunito';
  static const String monoFontFamily = 'JetBrainsMono';
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  // Lottie assets
  static const String streakFlameLottie = 'assets/lottie/streak_flame.json';
  static const String newBestLottie = 'assets/lottie/new_best.json';
  static const String emptyStateLottie = 'assets/lottie/empty_state.json';

  // Type styles
  static const TextStyle timerStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 88,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle resultStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 64,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle heroStatStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 40,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle scrambleStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.5,
    color: textPrimary,
  );

  static const TextStyle monoBodyStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle titleStyle = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    color: textPrimary,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
    color: textPrimary,
  );

  static const TextStyle labelStyle = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
    color: textMuted,
  );

  // Spacing, radii, targets, motion
  static const double space8 = 8;
  static const double space16 = 16;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double screenPadding = 20;
  static const double cornerRadius = 16;
  static const double buttonLedge = 4;
  static const double minTouchTarget = 48;
  static const double mainButtonHeight = 56;
  static const Duration routeFadeDuration = Duration(milliseconds: 150);

  /// Always-dark Material theme built strictly from CornerCut Phase 1 tokens.
  static ThemeData get darkTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: headingFontFamily,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        onPrimary: onPrimary,
        secondary: streak,
        onSecondary: onPrimary,
        surface: surface,
        onSurface: textPrimary,
        surfaceContainerHighest: surfaceRaised,
        error: holding,
        onError: textPrimary,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: titleStyle,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cornerRadius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          textStyle: labelStyle.copyWith(color: textPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cornerRadius),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceRaised,
        contentTextStyle: bodyStyle,
        actionTextColor: primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cornerRadius),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: const TextTheme(
        headlineMedium: titleStyle,
        titleLarge: titleStyle,
        bodyLarge: bodyStyle,
        bodyMedium: bodyStyle,
        labelLarge: labelStyle,
        labelMedium: labelStyle,
      ),
    );
  }
}
