import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // ── Primary brand blue ──────────────────────────────────────────────────────
  static const Color educationBlue = Color(0xFF2B5BE0);
  static const Color educationBlueDark = Color(0xFF244CC8);
  static const Color educationBlueLight = Color(0xFF6F8CF0);
  static const Color educationBlueSoft = Color(0xFFEEF3FF);
  static const Color educationBlueMuted = Color(0xFF19346F);
  static const Color darkAccentBlue = Color(0xFF6382FB);
  static const Color darkAccentContainer = Color(0xFF20263C);

  static const Color successGreen = educationBlue;
  static const Color successGreenDark = darkAccentBlue;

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

  // ── Dark theme surfaces ───────────────────────────────────────────────────
  static const Color pageBg = Color(0xFF0A0D14);
  static const Color surfaceDark = Color(0xFF0A0D14);
  static const Color borderDark = Color(0xFF26282E);
  static const Color surfaceLight = Color(0xFF171922);
  static const Color surfaceWhite = Color(0xFF14161C);
  static const Color borderLight = Color(0xFF2F3039);
  static const Color divider = Color(0xFF26282E);
  static const Color textPrimary = Color(0xFFF4F5F7);
  static const Color textPrimaryInv = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF828796);
  static const Color textTertiary = Color(0xFF6E7482);
  static const Color textDisabled = Color(0xFF6E7482);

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

  // ── Soft semantic containers ──────────────────────────────────────────────
  static const Color warningMuted = Color(0xFF451A03);
  static const Color warningMutedLight = Color(0xFFFFF4E0);
  static const Color errorMuted = Color(0xFF450A0A);
  static const Color errorMutedLight = Color(0xFFFFEEF0);
  static const Color successMuted = Color(0xFF0F2A5F);
}
