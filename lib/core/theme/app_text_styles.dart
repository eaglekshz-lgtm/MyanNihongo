import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTextStyles {
  const AppTextStyles._();

  static final List<String> fontFallback = [
    GoogleFonts.notoSansJp().fontFamily!,
    GoogleFonts.notoSansMyanmar().fontFamily!,
    'Arial',
    'sans-serif',
  ];

  static TextStyle _inter({
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
    double letterSpacing = 0,
    double? height,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    ).copyWith(fontFamilyFallback: fontFallback);
  }

  static final TextStyle headingLarge = _inter(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 0,
    height: 1.2,
  );

  static final TextStyle titleMedium = _inter(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static final TextStyle bodyMedium = _inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static final TextStyle bodySmall = _inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static final TextStyle eyebrow = _inter(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: AppColors.textTertiary,
    letterSpacing: 0,
  );

  static final TextStyle kanjiDisplay = _inter(
    fontSize: 76,
    fontWeight: FontWeight.w300,
    color: AppColors.textPrimary,
    letterSpacing: 0,
  );

  static final TextStyle furigana = _inter(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textDisabled,
    letterSpacing: 0,
  );

  static final TextStyle meaningText = _inter(
    fontSize: 21,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
}
