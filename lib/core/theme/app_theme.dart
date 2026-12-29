import 'package:material_ui/material_ui.dart';

/// Design tokens, fonts, and Lottie asset paths for CornerCut.
///
/// Aesthetic: high-end digital chronometer crossed with a private arena.
/// Always dark, layered by value + 1 px hairline borders, zero pure black/white.
class AppTheme {
  const AppTheme._();

  // Core surface hierarchy
  static const Color bg = Color(0xFF0B0C0F); // Void
  static const Color surface = Color(0xFF14161B); // Base panel
  static const Color surfaceRaised = Color(0xFF1C1F26); // Raised card
  static const Color elevated = Color(0xFF252A33); // Interactive control

  // Structural hairline borders (elevation without drop shadows)
  static const Color border = Color(0xFF252A33);
  static const Color borderStrong = Color(0xFF323845);

  // Typography inks (warm off-white + cool slate)
  static const Color textPrimary = Color(0xFFF4F1EA);
  static const Color textMuted = Color(0xFF8B929E);
  static const Color textTertiary = Color(0xFF7A8290);

  // Semantic emotional temperatures
  static const Color primary = Color(0xFF00E5A0); // Electric mint: go / ready / win
  static const Color primaryLedge = Color(0xFF00B87A);
  static const Color mintWash = Color(0xFF0E2A22);

  static const Color duel = Color(0xFFFF4D6A); // Hot coral: duel / holding / loss / DNF
  static const Color duelLedge = Color(0xFFC7334D);
  static const Color coralWash = Color(0xFF2B141A);
  static const Color holding = duel;

  static const Color streak = Color(0xFFFF8A3D); // Molten amber-orange: momentum
  static const Color streakLedge = Color(0xFFCC6724);
  static const Color amberWash = Color(0xFF2A1D13);

  static const Color inspection = Color(0xFFF5C518); // Clean amber: inspection / +2
  static const Color inspectionLedge = Color(0xFFC99E0D);
  static const Color inspectWash = Color(0xFF26200D);

  static const Color ready = primary;
  static const Color secondaryLedge = Color(0xFF121419);
  static const Color onPrimary = Color(0xFF0B0C0F);
  static const Color onSemantic = Color(0xFF0B0C0F);

  // Fonts (bundled OFL assets)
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
    fontSize: 96,
    fontWeight: FontWeight.w600,
    letterSpacing: -2.4,
    height: 1.0,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle resultStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 68,
    fontWeight: FontWeight.w600,
    letterSpacing: -2.0,
    height: 1.0,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle heroStatStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 44,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.1,
    height: 1.05,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle statValueStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    height: 1.1,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle scrambleStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    height: 1.55,
    color: textPrimary,
  );

  static const TextStyle monoBodyStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    height: 1.2,
    color: textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle monoDeltaStyle = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.2,
    color: textMuted,
    fontFeatures: tabularFigures,
  );

  static const TextStyle titleStyle = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: -0.45,
    height: 1.2,
    color: textPrimary,
  );

  static const TextStyle sectionLabelStyle = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: 0.9,
    height: 1.2,
    color: textMuted,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: -0.1,
    height: 1.35,
    color: textPrimary,
  );

  static const TextStyle labelStyle = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
    height: 1.3,
    color: textMuted,
  );

  // Spacing, radii, targets, motion
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double screenPadding = 20;

  static const double cornerRadius = 14; // Cards & panels
  static const double buttonRadius = 12; // Buttons & segments
  static const double chipRadius = 8; // Tags & pills
  static const double sheetRadius = 20; // Bottom sheets
  static const double buttonLedge = 3; // Crisp mechanical press travel
  static const double minTouchTarget = 48;
  static const double mainButtonHeight = 56;

  // Signature motion language
  static const Curve motionEaseOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve motionSnap = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve motionRelaxed = Cubic(0.32, 0.0, 0.24, 1.0);
  static const Duration routeFadeDuration = Duration(milliseconds: 150);
  static const Duration microDuration = Duration(milliseconds: 220);
  static const Duration chromeExitDuration = Duration(milliseconds: 180);
  static const Duration chromeEnterDuration = Duration(milliseconds: 320);
  static const Duration heroRevealDuration = Duration(milliseconds: 420);

  /// Always-dark Material theme built strictly from CornerCut tokens.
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
        onSecondary: onSemantic,
        surface: surface,
        onSurface: textPrimary,
        surfaceContainerHighest: surfaceRaised,
        outline: border,
        outlineVariant: borderStrong,
        error: duel,
        onError: onSemantic,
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
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return onPrimary;
          }
          return textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return elevated;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return borderStrong;
        }),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textMuted,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          textStyle: labelStyle.copyWith(
            color: textPrimary,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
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
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          side: const BorderSide(color: borderStrong, width: 1),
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
