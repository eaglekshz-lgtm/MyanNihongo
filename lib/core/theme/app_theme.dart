import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';
import 'theme_extensions.dart';

/// Application theme configuration.
///
/// Color ownership rule:
/// - Hardcoded color values live in this file only.
/// - Screens and widgets should read colors from Theme.of(context).colorScheme.
/// - ColorSchemeExtension exists as a migration bridge for app-specific
///   semantic colors that do not have native Material 3 ColorScheme slots.
class AppTheme {
  // ============================================================
  // TEXT STYLES — bundled Inter with platform script fallbacks
  // ============================================================
  static const String interFontFamily = AppFonts.inter;
  static const String notoSansJpFontFamily = AppFonts.japaneseFallback;
  static const String notoSansMyanmarFontFamily = AppFonts.notoSansMyanmar;
  static const List<String> appFontFallback = AppFonts.fallback;

  static final TextStyle headlineLarge = AppFonts.interTextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
  );

  static final TextStyle headlineMedium = AppFonts.interTextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
  );

  static final TextStyle titleLarge = AppFonts.interTextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
  );

  static final TextStyle titleMedium = AppFonts.interTextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  );

  static final TextStyle bodyLarge = AppFonts.interTextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.5,
  );

  static final TextStyle bodyMedium = AppFonts.interTextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.5,
  );

  static final TextStyle bodySmall = AppFonts.interTextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.5,
  );

  static final TextStyle labelLarge = AppFonts.interTextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  );

  static final TextStyle japaneseText = AppFonts.japaneseTextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static final TextStyle japaneseMinchoText = AppFonts.japaneseTextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static final TextStyle burmeseText = AppFonts.myanmarTextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static TextTheme _interTextTheme(TextTheme base) =>
      AppFonts.interTextTheme(base);

  static const ColorScheme _premiumDarkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.darkAccentBlue,
    onPrimary: AppColors.textPrimaryInv,
    primaryContainer: AppColors.darkAccentContainer,
    onPrimaryContainer: AppColors.darkAccentBlue,
    secondary: AppColors.educationBlueLight,
    onSecondary: AppColors.textPrimaryInv,
    secondaryContainer: Color(0xFF1E335F),
    onSecondaryContainer: AppColors.educationBlueLight,
    tertiary: AppColors.warningAmber,
    onTertiary: AppColors.textPrimaryInv,
    tertiaryContainer: AppColors.warningMuted,
    onTertiaryContainer: AppColors.warningAmber,
    error: AppColors.errorRedDark,
    onError: AppColors.textPrimaryInv,
    errorContainer: AppColors.errorMuted,
    onErrorContainer: AppColors.errorRedDark,
    surface: Color(0xFF161B23),
    onSurface: Color(0xFFFFFFFF),
    surfaceContainerHighest: Color(0xFF222B38),
    surfaceContainerHigh: Color(0xFF1B222D),
    surfaceContainer: Color(0xFF161B23),
    surfaceContainerLow: AppColors.pageBg,
    surfaceContainerLowest: AppColors.pageBg,
    onSurfaceVariant: Color(0xFFB3B3B3),
    outline: Color(0xFF2C3448),
    outlineVariant: Color(0xFF232B3A),
    shadow: AppColors.pageBg,
    scrim: AppColors.pageBg,
    inverseSurface: AppColors.surfaceDark,
    onInverseSurface: AppColors.textPrimaryInv,
    inversePrimary: AppColors.darkAccentBlue,
  );

  static const ColorScheme _premiumLightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.educationBlue,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: AppColors.educationBlueSoft,
    onPrimaryContainer: Color(0xFF2148B8),
    secondary: AppColors.educationBlueLight,
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: AppColors.educationBlueSoft,
    onSecondaryContainer: Color(0xFF3150A7),
    tertiary: AppColors.warningAmber,
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: AppColors.warningMutedLight,
    onTertiaryContainer: Color(0xFF7A5118),
    error: AppColors.errorRed,
    onError: Color(0xFFFFFFFF),
    errorContainer: AppColors.errorMutedLight,
    onErrorContainer: AppColors.errorRed,
    surface: AppColors.warmSurface,
    onSurface: Color(0xFF1C1916),
    surfaceContainerHighest: AppColors.warmContainer,
    surfaceContainerHigh: AppColors.warmSurfaceHigh,
    surfaceContainer: AppColors.warmSurface,
    surfaceContainerLow: AppColors.warmScaffold,
    surfaceContainerLowest: AppColors.warmScaffold,
    onSurfaceVariant: AppColors.warmTextSecondary,
    outline: AppColors.warmBorder,
    outlineVariant: AppColors.warmBorderVariant,
    shadow: Color(0xFF1C1916),
    scrim: Color(0xFF1C1916),
    inverseSurface: Color(0xFF1C1916),
    onInverseSurface: Color(0xFFF5F3EF),
    inversePrimary: AppColors.educationBlueLight,
  );

  static ThemeData get premiumLightTheme => _buildPremiumTheme(
    colorScheme: _premiumLightScheme,
    brightness: Brightness.light,
    extensions: const [AppThemeColors.light],
    splashAlpha: 0.08,
    highlightAlpha: 0.04,
    cardShadowAlpha: 0.08,
    buttonShadowAlpha: 0.18,
    outlinedBorderColor: _premiumLightScheme.outline,
    outlinedBorderWidth: 1.2,
    focusedInputWidth: 1.5,
    hintColor: _premiumLightScheme.onSurfaceVariant,
    snackBarBackground: _premiumLightScheme.inverseSurface,
    snackBarForeground: _premiumLightScheme.onInverseSurface,
    chipSelectedAlpha: 0.08,
    dialogBackground: _premiumLightScheme.surface,
  );

  static ThemeData get premiumTheme => _buildPremiumTheme(
    colorScheme: _premiumDarkScheme,
    brightness: Brightness.dark,
    extensions: const [AppThemeColors.premium],
    splashAlpha: 0.15,
    highlightAlpha: 0.05,
    cardShadowAlpha: 0.35,
    buttonShadowAlpha: 0.28,
    outlinedBorderColor: _premiumDarkScheme.primary,
    outlinedBorderWidth: 1.5,
    focusedInputWidth: 2,
    hintColor: const Color(0xFF737373),
    snackBarBackground: _premiumDarkScheme.surfaceContainerHigh,
    snackBarForeground: _premiumDarkScheme.onSurface,
    chipSelectedAlpha: 0.20,
    dialogBackground: _premiumDarkScheme.surfaceContainerHigh,
  );

  static ThemeData _buildPremiumTheme({
    required ColorScheme colorScheme,
    required Brightness brightness,
    required List<ThemeExtension<dynamic>> extensions,
    required double splashAlpha,
    required double highlightAlpha,
    required double cardShadowAlpha,
    required double buttonShadowAlpha,
    required Color outlinedBorderColor,
    required double outlinedBorderWidth,
    required double focusedInputWidth,
    required Color hintColor,
    required Color snackBarBackground,
    required Color snackBarForeground,
    required double chipSelectedAlpha,
    required Color dialogBackground,
  }) {
    final baseTextTheme = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: extensions,
      splashColor: colorScheme.primary.withValues(alpha: splashAlpha),
      highlightColor: colorScheme.primary.withValues(alpha: highlightAlpha),
      scaffoldBackgroundColor: colorScheme.surfaceContainerLowest,
      textTheme: _interTextTheme(baseTextTheme).apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: colorScheme.surfaceContainerLowest,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: colorScheme.transparent,
        shadowColor: colorScheme.transparent,
        titleTextStyle: titleLarge.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurface,
        ),
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colorScheme.outlineVariant, width: 1),
        ),
        color: colorScheme.surface,
        surfaceTintColor: colorScheme.transparent,
        shadowColor: colorScheme.shadow.withValues(alpha: cardShadowAlpha),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 1,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shadowColor: colorScheme.primary.withValues(alpha: buttonShadowAlpha),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: titleMedium.copyWith(fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(
            color: outlinedBorderColor,
            width: outlinedBorderWidth,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: titleMedium.copyWith(fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        hintStyle: bodyMedium.copyWith(color: hintColor),
        labelStyle: bodyMedium.copyWith(color: colorScheme.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: focusedInputWidth,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: snackBarBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: bodyMedium.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: snackBarForeground,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHighest,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
      ),
      listTileTheme: ListTileThemeData(
        tileColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textColor: colorScheme.onSurface,
        titleTextStyle: bodyLarge.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w300,
        ),
        iconColor: colorScheme.onSurfaceVariant,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.primary.withValues(alpha: chipSelectedAlpha),
        labelStyle: bodyMedium.copyWith(color: colorScheme.onSurface),
        secondaryLabelStyle: bodyMedium.copyWith(color: colorScheme.primary),
        side: BorderSide(color: colorScheme.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: colorScheme.onSurfaceVariant,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dialogBackground,
        surfaceTintColor: colorScheme.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: titleMedium.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        contentTextStyle: bodyMedium.copyWith(
          fontSize: 14,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      iconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
      primaryIconTheme: IconThemeData(color: colorScheme.primary),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          labelLarge.copyWith(color: colorScheme.onSurface),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        selectedLabelTextStyle: labelLarge.copyWith(color: colorScheme.primary),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        unselectedLabelTextStyle: labelLarge.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

extension ColorSchemeExtension on ColorScheme {
  /// Fixed white is used for content that intentionally stays white in both
  /// themes, such as text/icons on gradients, decorative light overlays, and
  /// branded hero/banner elements. This preserves existing hardcoded white
  /// areas without tying them to theme brightness.
  Color get fixedWhite => const Color(0xFFFFFFFF);

  /// Fixed black is used for shadows and rare text/icon cases that were
  /// intentionally pure black in both themes. Most UI should prefer shadow,
  /// scrim, or onSurface; this keeps exact legacy black where needed.
  Color get fixedBlack => AppColors.pageBg;

  /// Transparent is derived from surface at 0% opacity so callers can express
  /// clear fills, borders, and gradient stops through ColorScheme without
  /// depending on Colors.transparent.
  Color get transparent => surface.withValues(alpha: 0);

  /// Neutral 100 is the very light grey used for unselected option/card fills.
  /// It remains separate from surfaceContainerHighest because the app also has
  /// a blue-tinted container for vocabulary reading surfaces.
  Color get neutral100 => const Color(0xFFF5F5F5);

  /// Neutral 300 is used for default borders, disabled button backgrounds, and
  /// unselected option outlines in light-mode quiz/setup controls.
  Color get neutral300 => const Color(0xFFE0E0E0);

  /// Neutral 400 is used for disabled or empty-state icons where the previous
  /// design wanted a mid-light grey instead of branded blue.
  Color get neutral400 => const Color(0xFFBDBDBD);

  /// Neutral 600 is used for secondary body copy, helper text, and inactive
  /// option labels in legacy light surfaces.
  Color get neutral600 => const Color(0xFF757575);

  /// Neutral 800 is used for high-emphasis fallback titles on light surfaces
  /// where the previous UI intentionally used dark grey rather than blue.
  Color get neutral800 => const Color(0xFF424242);

  /// Home scaffold surface. Keeps the home page black in dark mode and the
  /// soft blue-tinted base in light mode.
  Color get homeScaffold =>
      brightness == Brightness.dark ? AppColors.pageBg : softBlueSurface;

  /// Home hero gradient colors. Dark mode uses the existing purple-to-black
  /// header, while light mode keeps the bright blue-to-soft-blue stack.
  List<Color> get homeGradientColors => brightness == Brightness.dark
      ? [AppColors.pageBg, surface]
      : [homePrimary, homeSecondary, softBlueSurface];

  /// Home hero gradient stops. Preserves the two-stop dark fade and three-stop
  /// light fade used by the current home page.
  List<double> get homeGradientStops =>
      brightness == Brightness.dark ? [0.0, 1.0] : [0.0, 0.6, 1.0];

  /// Home section icon backing. Keeps the dark translucent white treatment and
  /// the light blue-tinted treatment for the start-learning marker.
  Color get homeSectionIconSurface => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.10)
      : homePrimary.withValues(alpha: 0.10);

  /// Home feature card surface. Feature cards use a custom near-black panel in
  /// dark mode and the standard surface in light mode.
  Color get homeFeatureSurface =>
      brightness == Brightness.dark ? darkFeatureSurface : surface;

  /// Mesh background is now solid; ambient orb alpha stays disabled.
  double get meshPrimaryOrbAlpha => 0.0;

  /// Mesh secondary primary-orb alpha for the smaller lower-left glow.
  double get meshPrimaryOrbSecondaryAlpha => 0.0;

  /// Mesh secondary accent alpha for the center ambient glow.
  double get meshSecondaryOrbAlpha => 0.0;

  /// Mesh scrim alpha. Dark mesh keeps the readability scrim; light mode stays
  /// exactly solid by returning zero.
  double get meshScrimAlpha => 0.0;

  /// Shared card border for learning progress panels.
  Color get learningPanelBorder =>
      brightness == Brightness.dark ? outlineVariant : transparent;

  /// Shared card shadow alpha for learning progress panels.
  double get learningPanelShadowAlpha => 0.04;

  /// Configuration card shadow alpha used by setup sections.
  double get configSectionShadowAlpha => 0.04;

  /// Bottom start/action bar shadow alpha used by learning and quiz setup
  /// bottom controls.
  double get bottomActionBarShadowAlpha => 0.04;

  /// Quiz result bottom panel tint opacity.
  double get quizResultBottomTintOpacity =>
      brightness == Brightness.dark ? 0.22 : 0.38;

  /// Meaning-language card shadow alpha used by setup sections.
  double get meaningLanguageShadowAlpha => 0.03;

  /// Shared flashcard surface for absorb and reveal learning cards. Light mode
  /// uses a soft warm surface instead of pure white so detail cards feel lighter
  /// and calmer against the learning page background.
  Color get learningFlashcardSurface =>
      brightness == Brightness.dark ? learningDarkSurface : surface;

  /// Main vocabulary word foreground on learning flashcards.
  Color get learningWordForeground =>
      brightness == Brightness.dark ? fixedWhite : fixedBlack;

  /// Shared flashcard border for absorb and reveal learning cards.
  Color get learningFlashcardBorder => brightness == Brightness.dark
      ? learningDarkOutline
      : outlineVariant.withValues(alpha: 0.58);

  /// Study-mode part-of-speech badge fill.
  Color get studyBadgeSurface =>
      brightness == Brightness.dark ? primaryContainer : secondaryContainer;

  /// Study-mode part-of-speech badge border.
  Color get studyBadgeBorder => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.25)
      : outlineVariant;

  /// Study-mode part-of-speech badge foreground.
  Color get studyBadgeForeground =>
      brightness == Brightness.dark ? primary : onPrimaryContainer;

  /// Study-mode reading pill fallback fill. It is null in dark mode because the
  /// dark design uses a gradient instead of a flat color.
  Color? get studyReadingSurface =>
      brightness == Brightness.dark ? null : surfaceContainerHighest;

  /// Study-mode reading pill gradient. Light mode returns null to preserve its
  /// original flat surface.
  LinearGradient? get studyReadingGradient => brightness == Brightness.dark
      ? LinearGradient(
          colors: [primaryContainer, primaryContainer.withValues(alpha: 0.80)],
        )
      : null;

  /// Study-mode reading pill border.
  Color get studyReadingBorder => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.20)
      : outlineVariant;

  /// Study-mode divider flat color. Dark mode uses the gradient divider instead
  /// of this flat color.
  Color? get studyDividerColor =>
      brightness == Brightness.dark ? null : outlineVariant;

  /// Study-mode divider gradient.
  LinearGradient? get studyDividerGradient => brightness == Brightness.dark
      ? LinearGradient(
          colors: [transparent, primary.withValues(alpha: 0.30), transparent],
        )
      : null;

  /// Study-mode meaning label side rules.
  Color get studyMeaningRule => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.30)
      : outlineVariant;

  /// Study-mode meaning label foreground.
  Color get studyMeaningForeground =>
      brightness == Brightness.dark ? primary.withValues(alpha: 0.70) : primary;

  /// Example-sentences title foreground.
  Color get exampleTitleForeground =>
      brightness == Brightness.dark ? learningDarkIconAccent : primary;

  /// Example sentence card fill.
  Color get exampleCardSurface =>
      brightness == Brightness.dark ? learningDarkElevated : surface;

  /// Example sentence card border.
  Color get exampleCardBorder => brightness == Brightness.dark
      ? learningDarkOutlineAlt
      : primary.withValues(alpha: 0.15);

  /// Example badge fill.
  Color get exampleBadgeSurface => brightness == Brightness.dark
      ? learningDarkPrimaryContainer
      : secondaryContainer;

  /// Example badge foreground.
  Color get exampleBadgeForeground => brightness == Brightness.dark
      ? learningDarkBadgeForeground
      : onPrimaryContainer;

  /// Example Japanese sentence foreground.
  Color get exampleJapaneseForeground =>
      brightness == Brightness.dark ? fixedWhite : onSurface;

  /// Example speaker button fill.
  Color get exampleSpeakerSurface => brightness == Brightness.dark
      ? learningDarkIconFill
      : primary.withValues(alpha: 0.15);

  /// Example speaker button border.
  Color get exampleSpeakerBorder => brightness == Brightness.dark
      ? learningDarkIconBorder
      : primary.withValues(alpha: 0.30);

  /// Example speaker icon foreground.
  Color get exampleSpeakerForeground =>
      brightness == Brightness.dark ? learningDarkIconAccent : primary;

  /// Example copy button fill.
  Color get exampleCopySurface => brightness == Brightness.dark
      ? learningDarkSecondaryIconFill
      : transparent;

  /// Example copy button border.
  Color get exampleCopyBorder => brightness == Brightness.dark
      ? learningDarkSecondaryIconBorder
      : secondary.withValues(alpha: 0.30);

  /// Example copy icon foreground.
  Color get exampleCopyForeground =>
      brightness == Brightness.dark ? learningDarkMutedForeground : secondary;

  /// Example translation box fill.
  Color get exampleTranslationSurface =>
      brightness == Brightness.dark ? learningDarkSurfaceAlt : surface;

  /// Example translation box border.
  Color get exampleTranslationBorder => brightness == Brightness.dark
      ? learningDarkTranslationOutline
      : outlineVariant;

  /// Example translation leading icon foreground.
  Color get exampleTranslationIcon =>
      brightness == Brightness.dark ? learningDarkIconAccent : primary;

  /// Example translation body foreground.
  Color get exampleTranslationBody =>
      brightness == Brightness.dark ? learningDarkBodyForeground : onSurface;

  /// Learning action-bar surface.
  Color get learningControlsSurface => brightness == Brightness.dark
      ? surfaceContainerHigh
      : fixedWhite.withValues(alpha: 0.80);

  /// Learning action-bar top divider.
  Color get learningControlsBorder => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.08)
      : fixedBlack.withValues(alpha: 0.05);

  /// Disabled learning button background.
  Color get learningDisabledBackground =>
      brightness == Brightness.dark ? surfaceContainerHighest : neutral100;

  /// Disabled learning button foreground.
  Color get learningDisabledForeground => brightness == Brightness.dark
      ? onSurface.withValues(alpha: 0.30)
      : neutral400;

  /// Disabled learning button border.
  Color get learningDisabledBorder => brightness == Brightness.dark
      ? outline.withValues(alpha: 0.20)
      : neutral300;

  /// Inactive bookmark button foreground.
  Color get learningInactiveBookmarkForeground => brightness == Brightness.dark
      ? onSurface.withValues(alpha: 0.50)
      : neutral600;

  /// Inactive bookmark button border.
  Color get learningInactiveBookmarkBorder => brightness == Brightness.dark
      ? outline.withValues(alpha: 0.20)
      : neutral400.withValues(alpha: 0.30);

  /// Reading pill fill for Burmese/English card backs.
  Color get readingPillSurface => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.15)
      : primary.withValues(alpha: 0.06);

  /// Reading pill border for Burmese/English card backs.
  Color get readingPillBorder => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.25)
      : primary.withValues(alpha: 0.20);

  /// Vocabulary learning app-bar foreground.
  Color get learningAppBarForeground =>
      brightness == Brightness.dark ? fixedWhite : fixedBlack;

  /// Vocabulary learning app-bar icon foreground.
  Color get learningAppBarIcon =>
      brightness == Brightness.dark ? learningDarkMutedForeground : fixedBlack;

  /// Vocabulary learning scaffold surface.
  Color get learningScaffold =>
      brightness == Brightness.dark ? learningDeepScaffold : surface;

  /// Vocabulary learning page background.
  Color get learningPageScaffold =>
      brightness == Brightness.dark ? learningDeepScaffold : lightLearningPage;

  /// Whether the learning screen should use the ambient mesh background.
  bool get usesLearningMesh => false;

  /// Bottom action bar background for learning screens.
  Color get learningActionBarSurface =>
      brightness == Brightness.dark ? AppColors.pageBg : surfaceContainerLow;

  /// Bottom action bar and detail flashcard border for learning screens.
  Color get learningActionBarBorder =>
      brightness == Brightness.dark ? outlineVariant : AppColors.borderLight;

  /// Utility action foregrounds for the Listen, Write, and Example buttons.
  Color get learningListenActionForeground =>
      brightness == Brightness.dark ? learningDarkIconAccent : primary;

  Color get learningWriteActionForeground => brightness == Brightness.dark
      ? AppColors.successGreenDark
      : AppColors.successGreen;

  Color get learningExampleActionForeground =>
      brightness == Brightness.dark ? AppColors.educationBlueLight : secondary;

  /// Utility action surfaces for compact learning controls.
  Color get learningListenActionSurface => brightness == Brightness.dark
      ? learningDarkIconFill
      : surfaceContainerHighest;

  Color get learningWriteActionSurface => brightness == Brightness.dark
      ? AppColors.successGreenDark.withValues(alpha: 0.12)
      : surfaceContainerHighest;

  Color get learningExampleActionSurface => brightness == Brightness.dark
      ? primaryContainer
      : surfaceContainerHighest;

  /// Utility action borders for compact learning controls.
  Color get learningListenActionBorder => brightness == Brightness.dark
      ? learningDarkIconBorder
      : primary.withValues(alpha: 0.20);

  Color get learningWriteActionBorder => brightness == Brightness.dark
      ? AppColors.successGreenDark.withValues(alpha: 0.24)
      : AppColors.educationBlue.withValues(alpha: 0.24);

  Color get learningExampleActionBorder => brightness == Brightness.dark
      ? AppColors.educationBlueLight.withValues(alpha: 0.24)
      : secondary.withValues(alpha: 0.24);

  /// Learning swipe primary lift shadow alpha.
  double get learningSwipeLiftShadowAlpha => 0.06;

  /// Learning swipe active-color shadow alpha multiplier.
  double get learningSwipeActiveShadowAlpha => 0.05;

  /// Learning swipe next-card primary slot shadow alpha.
  double get learningSwipeSlotPrimaryShadowAlpha => 0.05;

  /// Learning swipe next-card secondary slot shadow alpha.
  double get learningSwipeSlotSecondaryShadowAlpha => 0.03;

  /// Empty card-stack slot fill.
  Color get learningSwipeEmptySlotSurface =>
      brightness == Brightness.dark ? surfaceContainerLowest : lightStackSlot;

  /// Learning swipe directional overlay alpha multiplier.
  double get learningSwipeOverlayAlpha =>
      brightness == Brightness.dark ? 0.06 : 0.04;

  /// Muted difficulty label foreground in the learning progress header.
  Color get learningDifficultyMutedForeground => brightness == Brightness.dark
      ? onSurface.withValues(alpha: 0.25)
      : onSurface.withValues(alpha: 0.22);

  /// Vocabulary progress header number font size.
  double get learningProgressNumberFontSize =>
      brightness == Brightness.dark ? 20 : 15;

  /// Vocabulary progress header number font weight.
  FontWeight get learningProgressNumberFontWeight =>
      brightness == Brightness.dark ? FontWeight.w700 : FontWeight.w600;

  /// Vocabulary progress header foreground.
  Color get learningProgressForeground =>
      brightness == Brightness.dark ? learningDarkIconAccent : onSurface;

  /// Vocabulary progress current-index foreground.
  Color get learningProgressCurrentForeground =>
      brightness == Brightness.dark ? learningDarkIconAccent : primary;

  /// Vocabulary progress current-index font size.
  double? get learningProgressCurrentFontSize =>
      brightness == Brightness.dark ? null : 16;

  /// Vocabulary progress level pill fill.
  Color get learningLevelPillSurface => brightness == Brightness.dark
      ? AppColors.darkAccentContainer
      : primaryContainer;

  /// Vocabulary progress level pill border.
  Color get learningLevelPillBorder => brightness == Brightness.dark
      ? AppColors.educationBlueLight.withValues(alpha: 0.24)
      : primary.withValues(alpha: 0.24);

  /// Vocabulary progress level pill foreground.
  Color get learningLevelPillForeground =>
      brightness == Brightness.dark ? AppColors.educationBlueLight : primary;

  /// Vocabulary progress track.
  Color get learningProgressTrack => brightness == Brightness.dark
      ? learningDarkProgressTrack
      : surfaceContainerHighest;

  /// Vocabulary progress fill.
  Color learningProgressFill(bool highlightSuccess) =>
      brightness == Brightness.dark
      ? learningDarkIconAccent
      : (highlightSuccess ? AppColors.educationBlueLight : primary);

  /// Vocabulary progress glow.
  List<BoxShadow>? get learningProgressGlow => brightness == Brightness.dark
      ? [
          BoxShadow(
            color: learningDarkIconAccent.withValues(alpha: 0.60),
            blurRadius: 8,
            offset: const Offset(0, 0),
          ),
        ]
      : null;

  /// Batch back button surface.
  Color get batchBackButtonSurface => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.10)
      : fixedBlack.withValues(alpha: 0.05);

  /// Locked batch snackbar foreground.
  Color get batchLockedSnackForeground =>
      brightness == Brightness.dark ? fixedWhite : fixedBlack;

  /// Locked batch snackbar background.
  Color get batchLockedSnackBackground =>
      brightness == Brightness.dark ? learningDarkElevated : fixedWhite;

  /// Locked batch range pill fill.
  Color get batchLockedRangeSurface =>
      brightness == Brightness.dark ? neutral800 : batchLockedContainer;

  /// Locked batch range pill text.
  Color get batchLockedRangeForeground =>
      brightness == Brightness.dark ? neutral400 : batchLockedText;

  /// Batch top-banner gradient.
  List<Color> get batchBannerGradientColors => brightness == Brightness.dark
      ? [primary.withValues(alpha: 0.80), primary.withValues(alpha: 0.40)]
      : [bannerGradientStart, bannerGradientEnd];

  /// Locked batch background in light mode. Batch selection uses this for
  /// locked blocks so unavailable content looks quiet, flat, and separate from
  /// active/completed vocabulary blocks.
  Color get batchLockedSurface => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.05)
      : surfaceContainerHigh;

  /// Locked batch border/status fill. Used by locked block borders, badges, and
  /// progress range pills to preserve the original cool grey inactive styling.
  Color get batchLockedContainer => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.10)
      : surfaceContainerHighest;

  /// Locked batch icon/text background. Gives locked block numbers a muted
  /// circular fill distinct from the card surface.
  Color get batchLockedCircle => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.10)
      : outlineVariant;

  /// Locked batch primary text. This is the darker grey label used for locked
  /// block titles in light mode and the matching muted grey in dark mode.
  Color get batchLockedTitle =>
      brightness == Brightness.dark ? neutral400 : onSurfaceVariant;

  /// Locked batch secondary text. Used for locked block numbers, subtitles, and
  /// range pills so inactive metadata stays visibly subdued.
  Color get batchLockedText =>
      brightness == Brightness.dark ? neutral600 : onSurfaceVariant;

  /// Completed batch surface. Used for completed block cards; the dark value is
  /// intentionally alpha-blended to keep completion visible without overpowering
  /// the dark grid.
  Color get batchCompletedSurface => brightness == Brightness.dark
      ? AppColors.surfaceWhite.withValues(alpha: 0.30)
      : AppColors.educationBlue.withValues(alpha: 0.10);

  /// Completed batch border. Uses the home-dot blue family for completed
  /// vocabulary blocks.
  Color get batchCompletedOutline => brightness == Brightness.dark
      ? AppColors.educationBlueLight.withValues(alpha: 0.30)
      : AppColors.educationBlue.withValues(alpha: 0.42);

  /// Completed batch circle/pill background. Used for completed block numbers
  /// and completion-count chips.
  Color get batchCompletedContainer =>
      brightness == Brightness.dark ? AppColors.surfaceWhite : surface;

  /// Completed batch foreground. Used for completed block numbers and text on
  /// completed chips while staying in the blue brand family.
  Color get batchCompletedForeground => brightness == Brightness.dark
      ? AppColors.educationBlueLight
      : AppColors.educationBlue;

  /// Completed batch badge fill. Used by the small check badge on completed
  /// blocks; it remains stronger than the card container.
  Color get batchCompletedBadge =>
      brightness == Brightness.dark ? AppColors.educationBlueLight : success;

  /// Active batch surface. Used for unlocked but incomplete block cards and
  /// keeps the original pale blue progress-selection treatment.
  Color get batchActiveSurface => brightness == Brightness.dark
      ? AppColors.educationBlue.withValues(alpha: 0.15)
      : primaryContainer;

  /// Active batch border. Used around available block cards to keep the
  /// previous periwinkle blue outline exactly.
  Color get batchActiveOutline => brightness == Brightness.dark
      ? AppColors.educationBlueLight.withValues(alpha: 0.40)
      : primary.withValues(alpha: 0.42);

  /// Active batch circle background. Used behind unlocked block numbers.
  Color get batchActiveContainer =>
      brightness == Brightness.dark ? AppColors.surfaceWhite : surface;

  /// Active batch foreground. Used for unlocked block numbers, icons, and
  /// progress percentages.
  Color get batchActiveForeground =>
      brightness == Brightness.dark ? AppColors.educationBlueLight : primary;

  /// Brand banner gradient start. Used by level and batch selection hero cards
  /// where the original design used a saturated indigo gradient rather than
  /// the standard primary blue.
  Color get bannerGradientStart => AppColors.educationBlueDark;

  /// Brand banner gradient end. Used with bannerGradientStart for the existing
  /// indigo-to-periwinkle header gradients.
  Color get bannerGradientEnd => AppColors.educationBlue;

  /// Soft banner/card background. Used by home panels that need a pale blue
  /// surface.
  Color get softBlueSurface =>
      brightness == Brightness.dark ? AppColors.pageBg : surfaceContainerLow;

  /// Dark feature card surface. Used by the legacy home feature card where the
  /// design called for a near-black #1A1A1F card instead of the global dark
  /// surface layer.
  Color get darkFeatureSurface => AppColors.surfaceWhite;

  /// Deep learning scaffold. Used on the vocabulary learning page behind the
  /// progress header, flipped vocabulary card, and bottom controls. The
  /// screenshot uses an almost-black navy rather than pure black, so this keeps
  /// the learning experience deep and calm while preserving the blue undertone
  /// that lets the card borders remain visible.
  Color get learningDeepScaffold => AppColors.pageBg;

  /// Secondary strong blue. Used where the UI needs a stronger endpoint than
  /// ColorScheme.secondary.
  Color get secondaryStrong => AppColors.educationBlueDark;

  /// Amber accent. Used by home streak/stat highlights that previously used
  /// #FFC107, which is brighter than the global warning amber.
  Color get amberAccent => AppColors.warningAmber;

  /// Home primary accent. Used by home feature panels that need the core
  /// primary action shade.
  Color get homePrimary => AppColors.educationBlue;

  /// Home secondary accent. Used in the home gradient pair with homePrimary.
  Color get homeSecondary => AppColors.educationBlueDark;

  /// Home deep purple accent. Used as the second custom home card accent.
  Color get homePurple => AppColors.educationBlueLight;

  /// Bookmark active red. Used on the bookmarked vocabulary page for active
  /// bookmark icons and chips; it is slightly different from ColorScheme.error
  /// and therefore stays as its own semantic role.
  Color get bookmarkActive =>
      brightness == Brightness.dark ? AppColors.educationBlueLight : secondary;

  /// Streak gradient start. Used by streak cards to preserve the existing warm
  /// orange achievement treatment.
  Color get streakGradientStart => AppColors.educationBlue;

  /// Streak gradient end. Used with streakGradientStart for streak cards.
  Color get streakGradientEnd => AppColors.educationBlueLight;

  /// JLPT N5 accent. Used by level chips and vocabulary learning level badges
  /// for beginner-level states.
  Color get jlptN5 => AppColors.educationBlueLight;

  /// JLPT N4 accent. Used by level chips and default JLPT badge fallbacks for
  /// blue states.
  Color get jlptN4 => AppColors.educationBlue;

  /// JLPT N3 accent. Used by level chips for amber mid-level states.
  Color get jlptN3 => AppColors.educationBlueLight;

  /// JLPT N2 accent. Used by level chips for the salmon advanced-level state.
  Color get jlptN2 => AppColors.warningAmber;

  /// JLPT N1 accent. Used by level chips and category accents for the purple
  /// highest-level state.
  Color get jlptN1 => brightness == Brightness.dark
      ? AppColors.educationBlueLight
      : AppColors.educationBlueDark;

  /// Statistics success accent for progress metrics.
  Color get statsSuccess => AppColors.educationBlueLight;

  /// Statistics purple accent.
  Color get statsPurple => AppColors.educationBlueDark;

  /// Statistics orange accent.
  Color get statsOrange => AppColors.educationBlueLight;

  /// Legacy level blue. Used by older JLPT level cards that used #4361EE as
  /// their N5/N4-style primary accent.
  Color get legacyLevelBlue => AppColors.educationBlue;

  /// Legacy level green alias. Used by older JLPT level cards for success/easy
  /// level accents, now mapped to blue.
  Color get legacyLevelGreen => AppColors.educationBlueLight;

  /// Legacy level teal. Used by older level cards for informational JLPT
  /// accents.
  Color get legacyLevelTeal => AppColors.educationBlueLight;

  /// Legacy level orange. Used by older level cards for warm JLPT accents.
  Color get legacyLevelOrange => AppColors.warningAmber;

  /// Legacy level red. Used by older level cards for hard/advanced JLPT accents.
  Color get legacyLevelRed => AppColors.errorRed;

  /// Deep purple accent. Used by category selection for the advanced purple
  /// category chip that previously referenced Colors.deepPurpleAccent.
  Color get deepPurpleAccent => AppColors.educationBlueDark;

  /// Teal accent. Used by category selection where the original category chip
  /// used Flutter's teal material color.
  Color get tealAccent => AppColors.educationBlueLight;

  /// Learning card gradient start. Used by vocabulary learning cards and
  /// reusable card components for the existing bright cyan-blue face gradient.
  Color get learningCardGradientStart => AppColors.educationBlue;

  /// Learning card gradient end. Used with learningCardGradientStart for card
  /// faces, and matches the app's informational blue.
  Color get learningCardGradientEnd => AppColors.educationBlueDark;

  /// Learning card back gradient start. Preserves the older reveal/flip card
  /// back gradient where it is still referenced.
  Color get learningCardBackStart => AppColors.educationBlueLight;

  /// Learning card back gradient end. Preserves the darker blue endpoint used
  /// by older reveal/flip card backs.
  Color get learningCardBackEnd => AppColors.educationBlue;

  /// Light learning page background used behind vocabulary flashcards.
  /// Warm off-white matches the global scaffold tone.
  Color get lightLearningPage => AppColors.warmScaffold;

  /// Light empty stack slot shown when there is no next vocabulary card.
  Color get lightStackSlot => AppColors.warmContainer;

  /// Dark learning surface. Used by the large flipped vocabulary card that
  /// contains "Example Sentences". The selected shade matches the screenshot's
  /// raised navy panel: lighter than the scaffold, darker than the nested
  /// example cards, and quiet enough for the bright blue title to stand out.
  Color get learningDarkSurface => AppColors.surfaceWhite;

  /// Dark learning translation surface. Used inside each example sentence for
  /// the Burmese/English translation pill. This shade is intentionally bluer
  /// than the surrounding example card so the translation area reads as an
  /// interactive/supporting surface while keeping the same low-light tone.
  Color get learningDarkSurfaceAlt => AppColors.surfaceWhite;

  /// Dark learning elevated surface. Used by individual example sentence cards
  /// and small elevated learning panels. It is one step above the main card
  /// surface, matching the screenshot where examples sit as distinct nested
  /// panels without becoming bright grey boxes.
  Color get learningDarkElevated => AppColors.surfaceWhite;

  /// Dark learning primary container. Used by the N-level pill, example number
  /// badges, and blue-tinted learning controls. This color keeps the exact
  /// dark-blue badge family shown in the screenshot while mapping semantically
  /// to a primary container state rather than a one-off hardcoded chip color.
  Color get learningDarkPrimaryContainer => AppColors.surfaceWhite;

  /// Dark learning outline. Used by the outer learning card border. The value
  /// is a low-contrast blue-grey chosen so the big card edge remains visible on
  /// the near-black scaffold without creating a heavy frame.
  Color get learningDarkOutline => AppColors.educationBlueMuted;

  /// Dark learning elevated outline. Used by example sentence card borders. It
  /// is slightly brighter than learningDarkOutline because nested cards need a
  /// clearer edge against the dark learning surface.
  Color get learningDarkOutlineAlt => AppColors.educationBlueDark;

  /// Dark learning translation outline. Used by translation boxes inside
  /// example cards. The screenshot gives these boxes a more saturated blue
  /// border, so this role preserves that emphasis while keeping it separate
  /// from general card outlines.
  Color get learningDarkTranslationOutline => AppColors.educationBlue;

  /// Dark learning icon fill. Used by the active speaker button background in
  /// example sentence rows. It shares the badge's blue family but is tuned
  /// darker so the bright speaker icon remains the focal point.
  Color get learningDarkIconFill => AppColors.surfaceWhite;

  /// Dark learning icon border. Used by the active speaker button border and
  /// level pill border. This saturated outline is what gives the controls their
  /// crisp blue edge in the screenshot.
  Color get learningDarkIconBorder => AppColors.educationBlue;

  /// Dark learning secondary icon fill. Used by inactive secondary icon
  /// buttons such as copy. The screenshot shows these controls as filled
  /// charcoal buttons, not transparent outlines, so this role gives secondary
  /// actions a solid muted surface.
  Color get learningDarkSecondaryIconFill => AppColors.surfaceWhite;

  /// Dark learning secondary icon border. Used by copy buttons in absorb cards.
  /// This blue-grey border is softer than the speaker border to communicate
  /// secondary action priority while still matching the visible rounded control.
  Color get learningDarkSecondaryIconBorder => AppColors.educationBlueMuted;

  /// Dark learning accent color. Used for the progress number, progress fill,
  /// "Example Sentences" title, speaker icons, and translation leading icon.
  /// It matches the earthy action color and keeps
  /// all active learning accents tied to one semantic learning role.
  Color get learningDarkIconAccent => AppColors.darkAccentBlue;

  /// Dark learning progress track. Used by the thin progress bar track below
  /// the word count. The track is deliberately close to the card outline color
  /// so progress is visible but understated behind the bright fill.
  Color get learningDarkProgressTrack => AppColors.borderDark;

  /// Dark learning muted foreground. Used by back/reset app-bar icons, copy
  /// icons, and low-emphasis controls on the learning screen. This grey-blue
  /// matches the screenshot's inactive icon treatment and avoids stark white
  /// for non-primary actions.
  Color get learningDarkMutedForeground => const Color(0xFFB3B3B3);

  /// Dark learning badge foreground. Used by the N-level pill and "Example 1"
  /// badges. It is a lighter companion to learningDarkPrimaryContainer so text
  /// remains readable while staying within the screenshot's blue badge palette.
  Color get learningDarkBadgeForeground => AppColors.darkAccentBlue;

  /// Dark learning body foreground. Used by translated example text. The
  /// screenshot renders Burmese translations as muted blue-grey rather than
  /// pure white, which keeps them secondary to the Japanese sentence while
  /// preserving legibility on the blue translation surface.
  Color get learningDarkBodyForeground => const Color(0xFFB3B3B3);

  /// Dark stat surface.
  Color get statsDarkSurface => AppColors.surfaceWhite;

  /// Dark stat elevated surface.
  Color get statsDarkElevated => AppColors.surfaceWhite;

  /// Success maps correct answers, completed states, streak wins, and positive
  /// feedback. Material 3 does not provide a built-in success slot, so this
  /// extension keeps success semantic while still being read from ColorScheme.
  Color get success => brightness == Brightness.dark
      ? AppColors.successGreenDark
      : AppColors.successGreen;

  /// Warning maps caution panels, medium quiz scores, no-vocabulary notices,
  /// and warm attention states. It aligns with tertiary in both themes.
  Color get warning => AppColors.warningAmber;

  /// Info maps neutral informational badges and helper notices. It remains
  /// separate from primary so informational UI does not look like an action.
  Color get info => brightness == Brightness.dark
      ? AppColors.educationBlueLight
      : AppColors.educationBlue;

  /// Muted success is the low-emphasis correct-answer/background tint.
  Color get successMuted => brightness == Brightness.dark
      ? AppColors.successMuted
      : AppColors.successGreen.withValues(alpha: 0.1);

  /// Muted error is the low-emphasis incorrect-answer/error-panel tint.
  Color get errorMuted => brightness == Brightness.dark
      ? AppColors.errorMuted
      : AppColors.errorRed.withValues(alpha: 0.1);

  /// Muted warning is the low-emphasis caution/background tint.
  Color get warningMuted => brightness == Brightness.dark
      ? AppColors.warningMuted
      : AppColors.warningAmber.withValues(alpha: 0.1);

  /// Previous card navigation fill.
  Color get previousCardFill => brightness == Brightness.dark
      ? AppColors.previousCardFillDark
      : AppColors.previousCardFill;

  /// Previous card navigation border.
  Color get previousCardBorder => brightness == Brightness.dark
      ? AppColors.previousCardBorderDark
      : AppColors.previousCardBorder;

  /// Previous card navigation text and icon color.
  Color get previousCardText => brightness == Brightness.dark
      ? AppColors.previousCardTextDark
      : AppColors.previousCardText;

  /// Quiz progress track color.
  Color get quizProgressTrack => brightness == Brightness.light
      ? primary.withValues(alpha: 0.15)
      : surfaceContainerHighest;
}
