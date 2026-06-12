import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // ── Primary brand blue ──────────────────────────────────────────────────────
  static const Color educationBlue = Color(0xFF2B5BE0);
  static const Color educationBlueDark = Color(0xFF244CC8);
  static const Color educationBlueLight = Color(0xFF6F8CF0);
  static const Color educationBlueSoft = Color(0xFFEEF3FF);
  static const Color educationBlueMuted = Color(0xFF19346F);

  static const Color successGreen = educationBlue;
  static const Color successGreenDark = educationBlueLight;

  // ── Warm amber — streak / progress signals only ─────────────────────────────
  static const Color warningAmber = Color(0xFFC9922A);

  // ── Previous-card navigation (warm amber family) ────────────────────────────
  static const Color previousCardFill = Color(0x1AF5C842);
  static const Color previousCardBorder = Color(0xFFC9922A);
  static const Color previousCardText = Color(0xFF8A5B16);
  static const Color previousCardFillDark = Color(0x24FFD45A);
  static const Color previousCardBorderDark = Color(0x4DE6B052);
  static const Color previousCardTextDark = Color(0xFFE6B052);

  // ── Error red ───────────────────────────────────────────────────────────────
  static const Color errorRed = Color(0xFFE14D5A);
  static const Color errorRedDark = Color(0xFFFF7A86);

  // Legacy compatibility aliases
  static const Color mastercardRed = educationBlueDark;
  static const Color mastercardOrange = educationBlue;
  static const Color mastercardGold = educationBlueLight;

  // ── Dark theme surfaces (unchanged) ────────────────────────────────────────
  static const Color pageBg = Color(0xFF0E1116);
  static const Color surfaceDark = Color(0xFF0E1116);
  static const Color borderDark = Color(0xFF252D38);
  static const Color surfaceLight = Color(0xFF1F2733);
  static const Color surfaceWhite = Color(0xFF161B23);
  static const Color borderLight = Color(0xFF252D38);
  static const Color divider = Color(0xFF202733);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textPrimaryInv = Color(0xFF111827);
  static const Color textSecondary = Color(0xFFB3B3B3);
  static const Color textTertiary = Color(0xFF737373);
  static const Color textDisabled = Color(0xFF737373);
  static const Color textMutedDark = Color(0xFFB3B3B3);

  // ── Warm off-white light surfaces ──────────────────────────────────────────
  /// Page scaffold — warm off-white base, replaces cold #F8F9FA / #FFFFFF.
  static const Color warmScaffold = Color(0xFFFFFFFF);

  /// Primary card surface — pure white so cards pop against the warm scaffold.
  static const Color warmSurface = Color(0xFFF5F5F7);

  /// Elevated / nested surface — pure white for inner panels and dialogs.
  static const Color warmSurfaceHigh = Color(0xFFFFFFFF);

  /// Slightly tinted container for chips, inputs, and tag backgrounds.
  static const Color warmContainer = Color(0xFFEBEBEF);

  /// Subtle warm border for cards and inputs in light mode.
  static const Color warmBorder = Color(0xFFE5E5EA);

  /// Slightly deeper border variant for outlines.
  static const Color warmBorderVariant = Color(0xFFE5E5EA);

  /// Secondary text color for light warm surfaces.
  static const Color warmTextSecondary = Color(0xFF6B6860);

  /// Tertiary / hint text for light warm surfaces.
  static const Color warmTextTertiary = Color(0xFF9A9690);

  // ── Semantic aliases used throughout the app ────────────────────────────────
  static const Color green = educationBlue;
  static const Color greenLight = educationBlueLight;
  static const Color greenDarkBg = Color(0xFF162F67);
  static const Color greenTint = educationBlueSoft;
  static const Color greenBorder = educationBlueLight;

  static const Color amber = warningAmber;

  static const Color orange = educationBlueDark;
  static const Color orangeTint = Color(0xFFFFF6EA);
  static const Color red = errorRed;
  static const Color redTint = Color(0xFFFEE2E2);

  static const Color easyColor = educationBlueLight;
  static const Color easyBg = educationBlueSoft;
  static const Color easyBorder = educationBlueLight;
  static const Color hardColor = errorRed;
  static const Color hardBg = Color(0xFFFEE2E2);
  static const Color hardBorder = Color(0xFFFCA5A5);
}
