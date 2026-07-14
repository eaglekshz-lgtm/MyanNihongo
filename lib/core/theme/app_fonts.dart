import 'package:flutter/material.dart';

class AppFonts {
  const AppFonts._();

  static const String inter = 'Inter';
  static const String notoSansMyanmar = 'NotoSansMyanmar';
  static const String bizUDGothic = 'BIZUDGothic';
  static const String japaneseFallback = bizUDGothic;
  static const String myanmarFallback = notoSansMyanmar;

  static const List<String> fallback = [
    japaneseFallback,
    myanmarFallback,
    inter,
  ];

  static TextStyle interTextStyle({
    required double fontSize,
    required FontWeight fontWeight,
    Color? color,
    double letterSpacing = 0,
    double? height,
  }) {
    return TextStyle(
      fontFamily: inter,
      fontFamilyFallback: fallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextTheme interTextTheme(TextTheme base) {
    return base.apply(fontFamily: inter, fontFamilyFallback: fallback);
  }

  static TextStyle myanmarTextStyle({
    required double fontSize,
    required FontWeight fontWeight,
    Color? color,
    double letterSpacing = 0,
    double? height,
  }) {
    return TextStyle(
      fontFamily: myanmarFallback,
      fontFamilyFallback: fallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle japaneseTextStyle({
    required double fontSize,
    required FontWeight fontWeight,
    Color? color,
    double letterSpacing = 0,
    double? height,
  }) {
    return TextStyle(
      fontFamily: japaneseFallback,
      fontFamilyFallback: fallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}
