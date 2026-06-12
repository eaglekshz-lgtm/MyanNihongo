import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../constants/app_constants.dart';
import '../utils/logger.dart';

enum AppThemeMode {
  dark('Dark', 'Modern dark study workspace', ThemeMode.dark),
  light('Light', 'Warm light study workspace', ThemeMode.light);

  const AppThemeMode(this.label, this.description, this.materialThemeMode);

  final String label;
  final String description;
  final ThemeMode materialThemeMode;
}

final appThemeModeProvider =
    StateNotifierProvider<AppThemeModeNotifier, AppThemeMode>((ref) {
      return AppThemeModeNotifier(_preferencesBoxOrNull());
    });

class AppThemeModeNotifier extends StateNotifier<AppThemeMode> {
  AppThemeModeNotifier(this._preferencesBox)
    : super(_readSavedThemeMode(_preferencesBox));

  final Box<dynamic>? _preferencesBox;

  void setThemeMode(AppThemeMode mode) {
    if (state == mode) return;

    state = mode;

    final preferencesBox = _preferencesBox;
    if (preferencesBox == null) return;

    unawaited(
      preferencesBox.put(PreferenceKeys.themeMode, mode.name).catchError((
        Object error,
      ) {
        AppLogger.warning('Theme mode save error: $error', 'Theme');
      }),
    );
  }

  static AppThemeMode _readSavedThemeMode(Box<dynamic>? preferencesBox) {
    final savedValue = preferencesBox?.get(PreferenceKeys.themeMode);
    if (savedValue is String) {
      return AppThemeMode.values.firstWhere(
        (mode) => mode.name == savedValue,
        orElse: () => AppThemeMode.dark,
      );
    }

    final legacyDarkMode = preferencesBox?.get(PreferenceKeys.darkMode);
    if (legacyDarkMode is bool) {
      return legacyDarkMode ? AppThemeMode.dark : AppThemeMode.light;
    }

    return AppThemeMode.dark;
  }
}

Box<dynamic>? _preferencesBoxOrNull() {
  if (!Hive.isBoxOpen(AppConstants.appPreferencesBoxName)) return null;
  return Hive.box<dynamic>(AppConstants.appPreferencesBoxName);
}
