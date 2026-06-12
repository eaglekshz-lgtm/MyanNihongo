import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';
import 'theme_extensions.dart';

/// Application theme configuration.
///
/// Color ownership rule:
/// - Hardcoded color values live in this file only.
/// - Screens and widgets should read colors from Theme.of(context).colorScheme.
/// - ColorSchemeExtension exists as a migration bridge for app-specific
///   semantic colors that do not have native Material 3 ColorScheme slots.
/// - The legacy AppTheme color constants remain temporarily so the existing app
///   keeps compiling while feature files are migrated one-by-one.
class AppTheme {
  // ============================================================
  // LIGHT THEME — raw palette values
  // ============================================================

  // Primary learner blue. Used for main actions, selected states, progress
  // fills, focused borders, and prominent vocabulary/quiz affordances.
  static const Color primaryColor = AppColors.educationBlue;

  // Positive/accomplishment states use the learner blue family so progress,
  // resume, and study encouragement stay inside the brand palette.
  static const Color successColor = AppColors.successGreen;

  // Destructive red. Used by ColorScheme.error for incorrect answers,
  // validation errors, destructive actions, and error feedback.
  static const Color errorColor = AppColors.errorRed;

  // Warning amber. Used for caution states and warm attention panels.
  static const Color warningColor = AppColors.warningAmber;

  // Informational accent used by notices and older learning card treatments
  // where the color should not imply a primary action.
  static const Color infoColor = AppColors.educationBlue;

  // ============================================================
  // DARK THEME — raw palette values
  // ============================================================

  // Dark scaffold black. Used by ColorScheme lowest containers, the dark
  // scaffold, fixed black, modal scrims, and high-contrast dark backgrounds.
  static const Color darkBackground = Color(0xFF0E1116);

  // Dark base surface. Used by ColorScheme.surface for cards, inputs, dialogs,
  // navigation, and most raised content over the black scaffold.
  static const Color darkSurface = Color(0xFF161B23);

  // First dark elevation. Used by surfaceContainerHigh and dark card gradients
  // for panels that need visible depth without becoming grey.
  static const Color darkSurfaceEl1 = Color(0xFF1B222D);

  // Second dark elevation. Used by surfaceContainerHighest for inner panels,
  // progress tracks, selected surfaces, and nested dark fills.
  static const Color darkSurfaceEl2 = Color(0xFF222B38);

  // Dark primary text. Used by ColorScheme.onSurface for headings, body text,
  // icons, and high-emphasis content on charcoal surfaces.
  static const Color darkTextPrimary = Color(0xFFFFFFFF);

  // Dark secondary text. Used by onSurfaceVariant for metadata, inactive
  // states, hint-adjacent text, and lower-emphasis icons.
  static const Color darkTextSecondary = Color(0xFFB3B3B3);

  // Dark tertiary text. Used by dark input hints where the existing UI wants a
  // quieter grey than onSurfaceVariant.
  static const Color darkTextTertiary = Color(0xFF737373);

  // Dark primary learner blue. Used by ColorScheme.primary for main actions, progress,
  // selected controls, and active learning accents in dark mode.
  static const Color darkPrimary = AppColors.educationBlue;

  // Muted dark primary container. Used by primaryContainer for active/selected
  // dark surfaces that should read blue without becoming luminous.
  static const Color darkPrimaryMuted = AppColors.educationBlueMuted;

  // Dark secondary sky accent. Used for secondary emphasis moments.
  static const Color darkSecondary = AppColors.educationBlueLight;

  // Dark tertiary amber highlight for progress warmth and study momentum.
  static const Color darkTertiary = AppColors.warningAmber;

  // Dark success/accomplishment blue. Used by success semantic colors and
  // completed states so positive feedback stays brand-aligned on dark surfaces.
  static const Color darkSuccess = AppColors.successGreenDark;

  // Dark muted success fill. Used by low-emphasis success containers and
  // correct-answer backgrounds in dark mode.
  static const Color darkSuccessMuted = Color(0xFF0F2A5F);

  // Dark error red. Used by ColorScheme.error for destructive and incorrect
  // states in dark mode.
  static const Color darkError = AppColors.errorRedDark;

  // Dark muted error fill. Used by errorContainer and low-emphasis incorrect
  // answer surfaces in dark mode.
  static const Color darkErrorMuted = Color(0xFF450A0A);

  // Dark warning amber. Used by warning semantic colors and matches tertiary so
  // caution states stay consistent with Material's warm accent role.
  static const Color darkWarning = AppColors.warningAmber;

  // Dark muted warning fill. Used by low-emphasis caution panels and warning
  // backgrounds in dark mode.
  static const Color darkWarningMuted = Color(0xFF451A03);

  // Dark informational sky blue. Used by info semantic colors where an
  // informational state needs to remain separate from primary action blue.
  static const Color darkInfo = AppColors.educationBlueLight;

  // Deep secondary container. Used by ColorScheme.secondaryContainer for muted
  // secondary surfaces where a full purple fill would be too strong.
  static const Color _darkSecondaryContainer = Color(0xFF1E335F);

  // Deep tertiary container. Used by ColorScheme.tertiaryContainer for muted
  // warm/purple supporting surfaces in dark mode.
  static const Color _darkTertiaryContainer = Color(0xFF3B2A11);

  // Strong dark outline. Used by ColorScheme.outline for input, chip, and
  // component borders that need a clear visible edge.
  static const Color _darkOutline = Color(0xFF2C3448);

  // Subtle dark outline. Used by outlineVariant for separators and low-emphasis
  // card borders.
  static const Color _darkOutlineVariant = Color(0xFF232B3A);

  // ============================================================
  // TEXT STYLES — Inter with Noto Sans JP for Japanese text
  // ============================================================
  static final String interFontFamily = GoogleFonts.inter().fontFamily!;
  static final String notoSansJpFontFamily =
      GoogleFonts.notoSansJp().fontFamily!;
  static final String notoSansMyanmarFontFamily =
      GoogleFonts.notoSansMyanmar().fontFamily!;
  static final List<String> appFontFallback = [
    notoSansJpFontFamily,
    notoSansMyanmarFontFamily,
    'Arial',
    'sans-serif',
  ];

  static final TextStyle headlineLarge = GoogleFonts.inter(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle headlineMedium = GoogleFonts.inter(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle titleLarge = GoogleFonts.inter(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle titleMedium = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle bodyLarge = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.5,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.5,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle bodySmall = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.5,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle labelLarge = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  ).copyWith(fontFamilyFallback: appFontFallback);

  static final TextStyle japaneseText = GoogleFonts.notoSansJp(
    fontSize: 24,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static final TextStyle japaneseMinchoText = GoogleFonts.notoSansJp(
    fontSize: 24,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static final TextStyle burmeseText = GoogleFonts.notoSansMyanmar(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static TextTheme _interTextTheme(TextTheme base) =>
      GoogleFonts.interTextTheme(
        base,
      ).apply(fontFamilyFallback: appFontFallback);

  static ThemeData get lightTheme {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.green,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.green,
          onPrimary: AppColors.textPrimaryInv,
          primaryContainer: AppColors.greenTint,
          onPrimaryContainer: AppColors.green,
          secondary: AppColors.orange,
          onSecondary: AppColors.textPrimaryInv,
          secondaryContainer: AppColors.orangeTint,
          onSecondaryContainer: AppColors.orange,
          tertiary: AppColors.amber,
          onTertiary: AppColors.textPrimary,
          tertiaryContainer: AppColors.surfaceLight,
          onTertiaryContainer: AppColors.textPrimary,
          error: AppColors.red,
          onError: AppColors.textPrimaryInv,
          errorContainer: AppColors.redTint,
          onErrorContainer: AppColors.red,
          surface: AppColors.surfaceWhite,
          onSurface: AppColors.textPrimary,
          surfaceContainerHighest: AppColors.surfaceLight,
          surfaceContainerHigh: AppColors.surfaceWhite,
          surfaceContainer: AppColors.surfaceWhite,
          surfaceContainerLow: AppColors.pageBg,
          surfaceContainerLowest: AppColors.pageBg,
          onSurfaceVariant: AppColors.textSecondary,
          outline: AppColors.borderLight,
          outlineVariant: AppColors.divider,
          shadow: AppColors.surfaceDark,
          scrim: AppColors.surfaceDark,
          inverseSurface: AppColors.surfaceDark,
          onInverseSurface: AppColors.textPrimaryInv,
          inversePrimary: AppColors.greenLight,
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.inter().fontFamily,
      colorScheme: colorScheme,
      extensions: const [AppThemeColors.light],
      dividerColor: AppColors.divider,
      splashColor: AppColors.green.withValues(alpha: 0.10),
      highlightColor: AppColors.green.withValues(alpha: 0.05),
      scaffoldBackgroundColor: AppColors.pageBg,
      textTheme: _interTextTheme(ThemeData.light().textTheme).apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: AppColors.surfaceWhite,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: AppTextStyles.titleMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderLight, width: 0.5),
        ),
        color: AppColors.surfaceWhite,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.surfaceDark,
          foregroundColor: AppColors.textPrimaryInv,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTextStyles.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.green,
          side: const BorderSide(color: AppColors.greenBorder),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTextStyles.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.green,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: AppTextStyles.bodyMedium,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceWhite,
        hintStyle: AppTextStyles.bodySmall,
        labelStyle: AppTextStyles.bodySmall,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.green, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textPrimaryInv,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.green,
        linearTrackColor: AppColors.borderLight,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 0.5,
        space: 0,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.pageBg,
        selectedItemColor: AppColors.green,
        unselectedItemColor: AppColors.textDisabled,
        selectedLabelStyle: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(fontSize: 10),
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }

  // ============================================================
  // PREMIUM SURFACE THEME — scoped study surfaces
  // ============================================================
  static const ColorScheme _premiumColorScheme = ColorScheme(
    brightness: Brightness.dark,

    // primary is the vivid dark-mode blue used for main actions, progress,
    // selected controls, focused borders, and prominent icons. It is brighter
    // than the light primary so the same brand role remains visible on black
    // and charcoal surfaces.
    primary: darkPrimary,

    onPrimary: AppColors.textPrimary,

    // primaryContainer is the deep muted blue used behind selected or active
    // primary content in dark mode. It keeps highlights visible without
    // flooding cards with bright blue.
    primaryContainer: darkPrimaryMuted,

    // onPrimaryContainer is the vivid primary blue for labels/icons placed on
    // the muted primary container, keeping selected states crisp.
    onPrimaryContainer: darkPrimary,

    // secondary is the soft purple used for secondary emphasis, including
    // bookmark accents, floating action buttons, and non-primary highlights.
    // It remains separate from primary so supporting actions do not compete
    // with the main blue action language.
    secondary: darkSecondary,

    onSecondary: AppColors.textPrimaryInv,

    // secondaryContainer is a deep warm container retained from the existing
    // dark palette. It is used for muted secondary surfaces where a full
    // purple fill would be too loud.
    secondaryContainer: _darkSecondaryContainer,

    // onSecondaryContainer uses the purple accent on muted secondary
    // backgrounds for readable chips, tags, and supporting labels.
    onSecondaryContainer: darkSecondary,

    // tertiary is the amber warning/accent color used for warm emphasis and
    // warning states. It maps to Material 3 tertiary because it is neither
    // the brand action blue nor the secondary purple.
    tertiary: darkTertiary,

    onTertiary: AppColors.textPrimaryInv,

    // tertiaryContainer is the existing deep purple-tinted container used for
    // low-emphasis tertiary surfaces in dark mode. Keeping this value avoids
    // changing the current premium dark visual balance.
    tertiaryContainer: _darkTertiaryContainer,

    // onTertiaryContainer uses amber on muted tertiary containers for warning
    // labels, icons, and future tertiary chip content.
    onTertiaryContainer: darkTertiary,

    // error is the vivid dark-mode red used for incorrect quiz answers,
    // destructive actions, and error snackbars. It is brighter than the light
    // red so it remains legible on black surfaces.
    error: darkError,

    onError: AppColors.textPrimaryInv,

    // errorContainer is the deep red muted background used for incorrect answer
    // fills and low-emphasis error panels.
    errorContainer: darkErrorMuted,

    // onErrorContainer is vivid red for text/icons on muted error surfaces.
    onErrorContainer: darkError,

    // surface is the solid warm panel used by cards, dialogs, inputs,
    // bottom navigation, list tiles, and most raised content.
    surface: darkSurface,

    // onSurface is the charcoal text color for primary text and icons.
    onSurface: darkTextPrimary,

    // surfaceContainerHighest is the nested elevated container color used for
    // progress tracks, inner panels, and high-emphasis dark fills.
    surfaceContainerHighest: darkSurfaceEl2,

    // surfaceContainerHigh is the first elevated card layer used by snackbars,
    // dialogs, chips, elevated learning cards, and selected option surfaces.
    surfaceContainerHigh: darkSurfaceEl1,

    // surfaceContainer is the normal dark card/input surface.
    surfaceContainer: darkSurface,

    surfaceContainerLow: Color(0xFF111111),
    surfaceContainerLowest: AppColors.pageBg,

    // onSurfaceVariant is the cool grey used for secondary text, hint labels,
    // inactive navigation items, supporting copy, and default icons.
    onSurfaceVariant: darkTextSecondary,

    // outline is the stronger GitHub-style border used for inputs, chip
    // borders, and visible component outlines.
    outline: _darkOutline,

    // outlineVariant is the subtler border/divider color used on cards and
    // separators where the UI needs depth without a high-contrast stroke.
    outlineVariant: _darkOutlineVariant,

    shadow: AppColors.pageBg,
    scrim: AppColors.pageBg,

    inverseSurface: AppColors.surfaceDark,
    onInverseSurface: AppColors.textPrimaryInv,

    inversePrimary: AppColors.educationBlueLight,
  );

  static const ColorScheme _premiumLightColorScheme = ColorScheme(
    brightness: Brightness.light,
    // ── Primary: cobalt blue — actions, selected states, progress fills ──────
    primary: AppColors.educationBlue,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: AppColors.educationBlueSoft,
    onPrimaryContainer: Color(0xFF2148B8),
    // ── Secondary: softer periwinkle blue for supporting affordances ─────────
    secondary: AppColors.educationBlueLight,
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFEEF3FF),
    onSecondaryContainer: Color(0xFF3150A7),
    // ── Tertiary: warm amber — streak and progress signals only ─────────────
    tertiary: AppColors.warningAmber,
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFF4E0),
    onTertiaryContainer: Color(0xFF7A5118),
    // ── Error ───────────────────────────────────────────────────────────────
    error: AppColors.errorRed,
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFEEF0),
    onErrorContainer: Color(0xFFE7354B),
    // ── Warm off-white surface stack ─────────────────────────────────────────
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

  static ThemeData get premiumLightTheme {
    const colorScheme = _premiumLightColorScheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [AppThemeColors.light],
      splashColor: colorScheme.primary.withValues(alpha: 0.08),
      highlightColor: colorScheme.primary.withValues(alpha: 0.04),
      scaffoldBackgroundColor: AppColors.warmScaffold,
      textTheme: _interTextTheme(ThemeData.light().textTheme).apply(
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
          fontWeight: FontWeight.w600,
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
        shadowColor: colorScheme.shadow.withValues(alpha: 0.08),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 1,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shadowColor: colorScheme.primary.withValues(alpha: 0.18),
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
          side: BorderSide(color: colorScheme.outline, width: 1.2),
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
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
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
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: bodyMedium.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: colorScheme.onInverseSurface,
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
        iconColor: colorScheme.onSurfaceVariant,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.primary.withValues(alpha: 0.08),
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
        backgroundColor: colorScheme.surface,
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

  static ThemeData get premiumTheme {
    const colorScheme = _premiumColorScheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [AppThemeColors.premium],
      splashColor: colorScheme.primary.withValues(alpha: 0.15),
      highlightColor: colorScheme.primary.withValues(alpha: 0.05),
      scaffoldBackgroundColor: colorScheme.surfaceContainerLowest,
      textTheme: _interTextTheme(ThemeData.dark().textTheme).apply(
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
          fontWeight: FontWeight.w600,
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
        shadowColor: colorScheme.shadow.withValues(alpha: 0.35),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 1,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shadowColor: colorScheme.primary.withValues(alpha: 0.28),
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
          side: BorderSide(color: colorScheme.primary, width: 1.5),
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
        hintStyle: const TextStyle(color: darkTextTertiary),
        labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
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
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: bodyMedium.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurface,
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
        iconColor: colorScheme.onSurfaceVariant,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.primary.withValues(alpha: 0.2),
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
        backgroundColor: colorScheme.surfaceContainerHigh,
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

  /// Legacy green alias now resolves to the light home-dot blue accent.
  Color get greenLight => AppColors.greenLight;

  /// Legacy green background alias now resolves to a muted blue surface.
  Color get greenDarkBg => AppColors.greenDarkBg;

  /// Dark grey surface color
  Color get surfaceDark => AppColors.surfaceDark;

  /// Transparent is derived from surface at 0% opacity so callers can express
  /// clear fills, borders, and gradient stops through ColorScheme without
  /// depending on Colors.transparent.
  Color get transparent => surface.withValues(alpha: 0);

  /// Neutral grey is Flutter's default Colors.grey shade. It appears in
  /// fallback empty/error states and stays exact for components that were not
  /// using the branded blue text palette.
  Color get neutralGrey => const Color(0xFF9E9E9E);

  /// Neutral 100 is the very light grey used for unselected option/card fills.
  /// It remains separate from surfaceContainerHighest because the app also has
  /// a blue-tinted container for vocabulary reading surfaces.
  Color get neutral100 => const Color(0xFFF5F5F5);

  /// Neutral 200 is used for subtle inactive icon backgrounds in selection
  /// controls. It keeps the original Flutter grey[200] value.
  Color get neutral200 => const Color(0xFFEEEEEE);

  /// Neutral 300 is used for default borders, disabled button backgrounds, and
  /// unselected option outlines in light-mode quiz/setup controls.
  Color get neutral300 => const Color(0xFFE0E0E0);

  /// Neutral 400 is used for disabled or empty-state icons where the previous
  /// design wanted a mid-light grey instead of branded blue.
  Color get neutral400 => const Color(0xFFBDBDBD);

  /// Neutral 500 is used for tertiary text and low-emphasis metadata that was
  /// previously Flutter grey[500].
  Color get neutral500 => const Color(0xFF9E9E9E);

  /// Neutral 600 is used for secondary body copy, helper text, and inactive
  /// option labels in legacy light surfaces.
  Color get neutral600 => const Color(0xFF757575);

  /// Neutral 700 is used for stronger secondary text in older learning-mode
  /// cards while staying below primary text emphasis.
  Color get neutral700 => const Color(0xFF616161);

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

  /// Home feature card border. Dark cards use a subtle white edge, while light
  /// cards tint the border with the feature accent color.
  Color homeFeatureBorder(Color accent) => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.05)
      : accent.withValues(alpha: 0.15);

  /// Legacy panel tint base. Existing GlassContainer call sites now render as
  /// solid surfaces without backdrop blur.
  Color get glassTintBase => surface;

  /// Legacy panel border for existing GlassContainer call sites.
  Color get glassBorder => outlineVariant;

  /// Legacy panel shadow alpha.
  double get glassShadowAlpha => 0.04;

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

  /// Recall card blur sigma. Kept at zero for solid card rendering.
  double get recallCardBlur => 0.0;

  /// Recall card tint opacity.
  double get recallCardTintOpacity =>
      brightness == Brightness.dark ? 0.18 : 1.0;

  /// Shared flashcard surface for absorb and recall learning cards. Light mode
  /// uses a soft warm surface instead of pure white so detail cards feel lighter
  /// and calmer against the learning page background.
  Color get learningFlashcardSurface =>
      brightness == Brightness.dark ? learningDarkSurface : surface;

  /// Main vocabulary word foreground on learning flashcards.
  Color get learningWordForeground =>
      brightness == Brightness.dark ? fixedWhite : fixedBlack;

  /// Invisible flashcard border for the current no-border card treatment.
  Color get learningFlashcardTransparentBorder => transparent;

  /// Shared flashcard border for absorb and recall learning cards.
  Color get learningFlashcardBorder => brightness == Brightness.dark
      ? learningDarkOutline
      : outlineVariant.withValues(alpha: 0.58);

  /// Shared bookmarked flashcard border.
  Color get learningFlashcardBookmarkBorder => brightness == Brightness.dark
      ? secondary.withValues(alpha: 0.72)
      : secondary.withValues(alpha: 0.62);

  /// Recall card border.
  Color get recallCardBorder => brightness == Brightness.dark
      ? fixedWhite.withValues(alpha: 0.22)
      : outlineVariant;

  /// Absorb card fill. Dark mode uses the custom learning navy surface; light
  /// mode keeps the primary container flashcard tint.
  Color get absorbCardSurface =>
      brightness == Brightness.dark ? learningDarkSurface : primaryContainer;

  /// Absorb card normal border. Bookmark borders are still supplied by callers
  /// through the secondary accent, while this covers the default state.
  Color get absorbCardBorder =>
      brightness == Brightness.dark ? learningDarkOutline : outlineVariant;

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

  /// Category badge fill used by recall cards.
  Color get categoryBadgeSurface => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.12)
      : primaryContainer;

  /// Category badge border used by recall cards.
  Color get categoryBadgeBorder => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.25)
      : outlineVariant;

  /// Category badge text color.
  Color get categoryBadgeForeground =>
      brightness == Brightness.dark ? primary : onPrimaryContainer;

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

  /// Hard swipe flash color.
  Color get learningHardFlash => brightness == Brightness.dark
      ? AppColors.errorRedDark
      : AppColors.errorRed;

  /// Easy swipe flash color.
  Color get learningEasyFlash => brightness == Brightness.dark
      ? AppColors.successGreenDark
      : AppColors.successGreen;

  /// Recall choice "Hard" action color.
  Color get learningRecallHard =>
      brightness == Brightness.dark ? const Color(0xFFC0564C) : bookmarkActive;

  /// Recall choice "Easy" action color.
  Color get learningRecallEasy => brightness == Brightness.dark
      ? AppColors.educationBlueLight
      : AppColors.successGreen;

  /// Bottom action bar background for learning screens.
  Color get learningActionBarSurface => brightness == Brightness.dark
      ? const Color(0xFF111111)
      : surfaceContainerLow;

  /// Bottom action bar and detail flashcard border for learning screens.
  Color get learningActionBarBorder =>
      brightness == Brightness.dark ? outlineVariant : AppColors.borderLight;

  /// Utility action foregrounds for the Listen, Write, and Example buttons.
  Color get learningListenActionForeground =>
      brightness == Brightness.dark ? learningDarkIconAccent : primary;

  Color get learningWriteActionForeground => brightness == Brightness.dark
      ? learningEasyFlash
      : AppColors.successGreen;

  Color get learningExampleActionForeground =>
      brightness == Brightness.dark ? AppColors.educationBlueLight : secondary;

  /// Utility action surfaces for compact learning controls.
  Color get learningListenActionSurface => brightness == Brightness.dark
      ? learningDarkIconFill
      : surfaceContainerHighest;

  Color get learningWriteActionSurface => brightness == Brightness.dark
      ? learningEasyFlash.withValues(alpha: 0.12)
      : surfaceContainerHighest;

  Color get learningExampleActionSurface => brightness == Brightness.dark
      ? primaryContainer
      : surfaceContainerHighest;

  /// Utility action borders for compact learning controls.
  Color get learningListenActionBorder => brightness == Brightness.dark
      ? learningDarkIconBorder
      : primary.withValues(alpha: 0.20);

  Color get learningWriteActionBorder => brightness == Brightness.dark
      ? learningEasyFlash.withValues(alpha: 0.24)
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
  Color get learningLevelPillSurface =>
      brightness == Brightness.dark ? AppColors.greenDarkBg : primaryContainer;

  /// Vocabulary progress level pill border.
  Color get learningLevelPillBorder => brightness == Brightness.dark
      ? AppColors.greenLight.withValues(alpha: 0.24)
      : primary.withValues(alpha: 0.24);

  /// Vocabulary progress level pill foreground.
  Color get learningLevelPillForeground =>
      brightness == Brightness.dark ? AppColors.greenLight : primary;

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
      ? const Color(0xFF1A1A1A).withValues(alpha: 0.30)
      : AppColors.educationBlue.withValues(alpha: 0.10);

  /// Completed batch border. Uses the home-dot blue family for completed
  /// vocabulary blocks.
  Color get batchCompletedOutline => brightness == Brightness.dark
      ? AppColors.educationBlueLight.withValues(alpha: 0.30)
      : AppColors.educationBlue.withValues(alpha: 0.42);

  /// Completed batch circle/pill background. Used for completed block numbers
  /// and completion-count chips.
  Color get batchCompletedContainer =>
      brightness == Brightness.dark ? const Color(0xFF1A1A1A) : surface;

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
      ? AppColors.green.withValues(alpha: 0.15)
      : primaryContainer;

  /// Active batch border. Used around available block cards to keep the
  /// previous periwinkle blue outline exactly.
  Color get batchActiveOutline => brightness == Brightness.dark
      ? AppColors.greenLight.withValues(alpha: 0.40)
      : primary.withValues(alpha: 0.42);

  /// Active batch circle background. Used behind unlocked block numbers.
  Color get batchActiveContainer =>
      brightness == Brightness.dark ? const Color(0xFF161616) : surface;

  /// Active batch foreground. Used for unlocked block numbers, icons, and
  /// progress percentages.
  Color get batchActiveForeground =>
      brightness == Brightness.dark ? AppColors.greenLight : primary;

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

  /// Learning card back gradient start. Preserves the older recall/flip card
  /// back gradient where it is still referenced.
  Color get learningCardBackStart => AppColors.educationBlueLight;

  /// Learning card back gradient end. Preserves the darker blue endpoint used
  /// by older recall/flip card backs.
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
  Color get learningDarkSurface => const Color(0xFF161616);

  /// Dark learning translation surface. Used inside each example sentence for
  /// the Burmese/English translation pill. This shade is intentionally bluer
  /// than the surrounding example card so the translation area reads as an
  /// interactive/supporting surface while keeping the same low-light tone.
  Color get learningDarkSurfaceAlt => const Color(0xFF1A1A1A);

  /// Dark learning elevated surface. Used by individual example sentence cards
  /// and small elevated learning panels. It is one step above the main card
  /// surface, matching the screenshot where examples sit as distinct nested
  /// panels without becoming bright grey boxes.
  Color get learningDarkElevated => const Color(0xFF161616);

  /// Dark learning primary container. Used by the N-level pill, example number
  /// badges, and blue-tinted learning controls. This color keeps the exact
  /// dark-blue badge family shown in the screenshot while mapping semantically
  /// to a primary container state rather than a one-off hardcoded chip color.
  Color get learningDarkPrimaryContainer => const Color(0xFF1A1A1A);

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
  Color get learningDarkIconFill => const Color(0xFF1A1A1A);

  /// Dark learning icon border. Used by the active speaker button border and
  /// level pill border. This saturated outline is what gives the controls their
  /// crisp blue edge in the screenshot.
  Color get learningDarkIconBorder => AppColors.educationBlue;

  /// Dark learning secondary icon fill. Used by inactive secondary icon
  /// buttons such as copy. The screenshot shows these controls as filled
  /// charcoal buttons, not transparent outlines, so this role gives secondary
  /// actions a solid muted surface.
  Color get learningDarkSecondaryIconFill => const Color(0xFF1A1A1A);

  /// Dark learning secondary icon border. Used by copy buttons in absorb cards.
  /// This blue-grey border is softer than the speaker border to communicate
  /// secondary action priority while still matching the visible rounded control.
  Color get learningDarkSecondaryIconBorder => AppColors.educationBlueMuted;

  /// Dark learning accent color. Used for the progress number, progress fill,
  /// "Example Sentences" title, speaker icons, and translation leading icon.
  /// It matches the earthy action color and keeps
  /// all active learning accents tied to one semantic learning role.
  Color get learningDarkIconAccent => AppColors.educationBlueLight;

  /// Dark learning progress track. Used by the thin progress bar track below
  /// the word count. The track is deliberately close to the card outline color
  /// so progress is visible but understated behind the bright fill.
  Color get learningDarkProgressTrack => const Color(0xFF222222);

  /// Dark learning muted foreground. Used by back/reset app-bar icons, copy
  /// icons, and low-emphasis controls on the learning screen. This grey-blue
  /// matches the screenshot's inactive icon treatment and avoids stark white
  /// for non-primary actions.
  Color get learningDarkMutedForeground => const Color(0xFFB3B3B3);

  /// Dark learning badge foreground. Used by the N-level pill and "Example 1"
  /// badges. It is a lighter companion to learningDarkPrimaryContainer so text
  /// remains readable while staying within the screenshot's blue badge palette.
  Color get learningDarkBadgeForeground => AppColors.educationBlueLight;

  /// Dark learning body foreground. Used by translated example text. The
  /// screenshot renders Burmese translations as muted blue-grey rather than
  /// pure white, which keeps them secondary to the Japanese sentence while
  /// preserving legibility on the blue translation surface.
  Color get learningDarkBodyForeground => const Color(0xFFB3B3B3);

  /// Dark stat surface.
  Color get statsDarkSurface => const Color(0xFF161616);

  /// Dark stat elevated surface.
  Color get statsDarkElevated => const Color(0xFF1A1A1A);

  /// Success maps correct answers, completed states, streak wins, and positive
  /// feedback. Material 3 does not provide a built-in success slot, so this
  /// extension keeps success semantic while still being read from ColorScheme.
  Color get success => brightness == Brightness.dark
      ? AppTheme.darkSuccess
      : AppTheme.successColor;

  /// Warning maps caution panels, medium quiz scores, no-vocabulary notices,
  /// and warm attention states. It aligns with tertiary in both themes.
  Color get warning => brightness == Brightness.dark
      ? AppTheme.darkWarning
      : AppTheme.warningColor;

  /// Info maps neutral informational badges and helper notices. It remains
  /// separate from primary so informational UI does not look like an action.
  Color get info =>
      brightness == Brightness.dark ? AppTheme.darkInfo : AppTheme.infoColor;

  /// Muted success is the low-emphasis correct-answer/background tint.
  Color get successMuted => brightness == Brightness.dark
      ? AppTheme.darkSuccessMuted
      : AppTheme.successColor.withValues(alpha: 0.1);

  /// Muted error is the low-emphasis incorrect-answer/error-panel tint.
  Color get errorMuted => brightness == Brightness.dark
      ? AppTheme.darkErrorMuted
      : AppTheme.errorColor.withValues(alpha: 0.1);

  /// Muted warning is the low-emphasis caution/background tint.
  Color get warningMuted => brightness == Brightness.dark
      ? AppTheme.darkWarningMuted
      : AppTheme.warningColor.withValues(alpha: 0.1);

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

  /// Whether quiz options use the light-mode leading letter circle treatment.
  bool get usesQuizOptionLetterCircle => brightness == Brightness.light;

  /// Quiz option panel tint.
  Color quizOptionTint({
    required bool hasAnswered,
    required bool isCorrect,
    required bool isSelected,
  }) {
    if (brightness == Brightness.light) {
      if (hasAnswered) {
        if (isCorrect) return success;
        if (isSelected) return error;
      }
      return surface;
    }

    if (hasAnswered) {
      if (isCorrect) return success;
      if (isSelected) return error;
    }
    if (isSelected) return primary;
    return fixedWhite;
  }

  /// Quiz option panel tint opacity.
  double quizOptionTintOpacity({
    required bool hasAnswered,
    required bool isCorrect,
    required bool isSelected,
  }) {
    if (brightness == Brightness.light) {
      return hasAnswered && (isCorrect || isSelected) ? 0.08 : 1.0;
    }

    if (hasAnswered) return 0.18;
    return isSelected ? 0.15 : 0.08;
  }

  /// Quiz option text color.
  Color quizOptionText({
    required bool hasAnswered,
    required bool isCorrect,
    required bool isSelected,
  }) {
    if (!hasAnswered) return onSurface;
    if (isCorrect) return success;
    if (isSelected) return error;
    return onSurface;
  }

  /// Quiz option leading letter circle surface.
  Color get quizOptionLetterCircleSurface => surface;

  /// Quiz option leading letter circle border.
  Color quizOptionLetterCircleBorder({
    required bool hasAnswered,
    required bool isCorrect,
    required bool isSelected,
  }) {
    if (hasAnswered && isCorrect) return success.withValues(alpha: 0.6);
    if (hasAnswered && isSelected) return error.withValues(alpha: 0.6);
    return primary.withValues(alpha: 0.4);
  }

  /// Quiz option leading letter color.
  Color quizOptionLetter({
    required bool hasAnswered,
    required bool isCorrect,
    required bool isSelected,
  }) {
    if (hasAnswered && isCorrect) return success;
    if (hasAnswered && isSelected) return error;
    return primary;
  }

  /// Quiz option idle trailing icon color.
  Color get quizOptionIdleIcon => brightness == Brightness.light
      ? primaryContainer
      : onSurface.withValues(alpha: 0.4);

  /// Quiz option trailing icon size.
  double get quizOptionIconSize => brightness == Brightness.light ? 24 : 28;

  /// Vocabulary quiz question card panel tint.
  Color get vocabularyQuizQuestionTint =>
      brightness == Brightness.light ? surface : primary;

  /// Vocabulary quiz question card panel tint opacity.
  double get vocabularyQuizQuestionTintOpacity =>
      brightness == Brightness.light ? 1.0 : 0.18;

  /// Vocabulary quiz question card border color.
  Color get vocabularyQuizQuestionBorder => brightness == Brightness.light
      ? primary.withValues(alpha: 0.1)
      : fixedWhite.withValues(alpha: 0.22);

  /// Vocabulary quiz main question foreground.
  Color get vocabularyQuizQuestionForeground =>
      brightness == Brightness.light ? primary : onSurface;

  /// Vocabulary quiz embedded meaning panel fill.
  Color get vocabularyQuizMeaningSurface => brightness == Brightness.light
      ? primary.withValues(alpha: 0.1)
      : surface.withValues(alpha: 0.4);

  /// Vocabulary quiz embedded meaning panel border.
  Border? get vocabularyQuizMeaningBorder => brightness == Brightness.light
      ? Border.all(color: primary.withValues(alpha: 0.2))
      : null;

  /// Vocabulary quiz English meaning foreground.
  Color get vocabularyQuizEnglishForeground => brightness == Brightness.light
      ? primary.withValues(alpha: 0.8)
      : onSurface.withValues(alpha: 0.8);
}

extension ThemeDataColorExtension on ThemeData {
  /// Quiz option border color. Uses ThemeData.dividerColor in dark mode to
  /// preserve the previous widget behavior exactly.
  Color quizOptionBorder({
    required bool hasAnswered,
    required bool isCorrect,
    required bool isSelected,
  }) {
    final cs = colorScheme;

    if (cs.brightness == Brightness.light) {
      if (!hasAnswered) {
        return isSelected ? cs.primary : cs.primaryContainer;
      }
      if (isCorrect) return cs.success.withValues(alpha: 0.4);
      if (isSelected) return cs.error.withValues(alpha: 0.4);
      return cs.primaryContainer;
    }

    if (!hasAnswered) {
      return isSelected ? cs.primary : dividerColor;
    }
    if (isCorrect) return cs.success;
    if (isSelected) return cs.error;
    return dividerColor;
  }
}
