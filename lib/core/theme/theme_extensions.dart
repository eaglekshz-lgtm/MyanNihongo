import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Semantic colors that do not map cleanly to Material's ColorScheme roles.
///
/// Keep raw values centralized here or in AppColors. Feature code should prefer
/// ColorScheme for Material roles and this extension for app-specific concepts.
@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.fixedWhite,
    required this.fixedBlack,
    required this.success,
    required this.successMuted,
    required this.warning,
    required this.warningMuted,
    required this.info,
    required this.premiumInk,
    required this.premiumPanel,
    required this.premiumPanelElevated,
    required this.premiumPanelSoft,
    required this.premiumBorder,
    required this.premiumText,
    required this.premiumTextSoft,
    required this.premiumTextMuted,
  });

  static const light = AppThemeColors(
    fixedWhite: Color(0xFFFFFFFF),
    fixedBlack: Color(0xFF1C1916),
    success: AppColors.successGreen,
    successMuted: AppColors.educationBlueSoft,
    warning: AppColors.warningAmber,
    warningMuted: Color(0xFFFFF4E0),
    info: AppColors.educationBlue,
    premiumInk: Color(0xFFFFFFFF),
    premiumPanel: AppColors.warmSurface,
    premiumPanelElevated: AppColors.warmSurfaceHigh,
    premiumPanelSoft: AppColors.warmContainer,
    premiumBorder: AppColors.warmBorderVariant,
    premiumText: Color(0xFF1C1916),
    premiumTextSoft: AppColors.warmTextSecondary,
    premiumTextMuted: AppColors.warmTextTertiary,
  );

  static const premium = AppThemeColors(
    fixedWhite: Color(0xFFFFFFFF),
    fixedBlack: AppColors.pageBg,
    success: AppColors.successGreenDark,
    successMuted: AppColors.darkAccentContainer,
    warning: AppColors.warningAmber,
    warningMuted: Color(0xFF3B2A11),
    info: AppColors.darkAccentBlue,
    premiumInk: AppColors.pageBg,
    premiumPanel: AppColors.surfaceWhite,
    premiumPanelElevated: AppColors.surfaceLight,
    premiumPanelSoft: AppColors.surfaceLight,
    premiumBorder: AppColors.borderLight,
    premiumText: AppColors.textPrimary,
    premiumTextSoft: AppColors.textSecondary,
    premiumTextMuted: AppColors.textTertiary,
  );

  final Color fixedWhite;
  final Color fixedBlack;
  final Color success;
  final Color successMuted;
  final Color warning;
  final Color warningMuted;
  final Color info;
  final Color premiumInk;
  final Color premiumPanel;
  final Color premiumPanelElevated;
  final Color premiumPanelSoft;
  final Color premiumBorder;
  final Color premiumText;
  final Color premiumTextSoft;
  final Color premiumTextMuted;

  @override
  AppThemeColors copyWith({
    Color? fixedWhite,
    Color? fixedBlack,
    Color? success,
    Color? successMuted,
    Color? warning,
    Color? warningMuted,
    Color? info,
    Color? premiumInk,
    Color? premiumPanel,
    Color? premiumPanelElevated,
    Color? premiumPanelSoft,
    Color? premiumBorder,
    Color? premiumText,
    Color? premiumTextSoft,
    Color? premiumTextMuted,
  }) {
    return AppThemeColors(
      fixedWhite: fixedWhite ?? this.fixedWhite,
      fixedBlack: fixedBlack ?? this.fixedBlack,
      success: success ?? this.success,
      successMuted: successMuted ?? this.successMuted,
      warning: warning ?? this.warning,
      warningMuted: warningMuted ?? this.warningMuted,
      info: info ?? this.info,
      premiumInk: premiumInk ?? this.premiumInk,
      premiumPanel: premiumPanel ?? this.premiumPanel,
      premiumPanelElevated: premiumPanelElevated ?? this.premiumPanelElevated,
      premiumPanelSoft: premiumPanelSoft ?? this.premiumPanelSoft,
      premiumBorder: premiumBorder ?? this.premiumBorder,
      premiumText: premiumText ?? this.premiumText,
      premiumTextSoft: premiumTextSoft ?? this.premiumTextSoft,
      premiumTextMuted: premiumTextMuted ?? this.premiumTextMuted,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      fixedWhite: Color.lerp(fixedWhite, other.fixedWhite, t)!,
      fixedBlack: Color.lerp(fixedBlack, other.fixedBlack, t)!,
      success: Color.lerp(success, other.success, t)!,
      successMuted: Color.lerp(successMuted, other.successMuted, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningMuted: Color.lerp(warningMuted, other.warningMuted, t)!,
      info: Color.lerp(info, other.info, t)!,
      premiumInk: Color.lerp(premiumInk, other.premiumInk, t)!,
      premiumPanel: Color.lerp(premiumPanel, other.premiumPanel, t)!,
      premiumPanelElevated: Color.lerp(
        premiumPanelElevated,
        other.premiumPanelElevated,
        t,
      )!,
      premiumPanelSoft: Color.lerp(
        premiumPanelSoft,
        other.premiumPanelSoft,
        t,
      )!,
      premiumBorder: Color.lerp(premiumBorder, other.premiumBorder, t)!,
      premiumText: Color.lerp(premiumText, other.premiumText, t)!,
      premiumTextSoft: Color.lerp(premiumTextSoft, other.premiumTextSoft, t)!,
      premiumTextMuted: Color.lerp(
        premiumTextMuted,
        other.premiumTextMuted,
        t,
      )!,
    );
  }
}

extension AppThemeColorsContext on BuildContext {
  AppThemeColors get appColors =>
      Theme.of(this).extension<AppThemeColors>() ?? AppThemeColors.light;
}
