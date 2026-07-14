import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../constants/app_constants.dart';
import '../utils/logger.dart';

enum AppLanguage {
  english('English'),
  burmese('မြန်မာ');

  const AppLanguage(this.label);

  final String label;
}

final appLanguageProvider =
    StateNotifierProvider<AppLanguageNotifier, AppLanguage>((ref) {
      return AppLanguageNotifier(_preferencesBoxOrNull());
    });

class AppLanguageNotifier extends StateNotifier<AppLanguage> {
  AppLanguageNotifier(this._preferencesBox)
    : super(_readSavedLanguage(_preferencesBox));

  final Box<dynamic>? _preferencesBox;

  void setLanguage(AppLanguage language) {
    if (state == language) return;

    state = language;

    final preferencesBox = _preferencesBox;
    if (preferencesBox == null) return;

    unawaited(
      preferencesBox.put(PreferenceKeys.appLanguage, language.name).catchError((
        Object error,
      ) {
        AppLogger.warning('App language save error: $error', 'AppLanguage');
      }),
    );
  }

  void toggle() {
    setLanguage(
      state == AppLanguage.english ? AppLanguage.burmese : AppLanguage.english,
    );
  }

  static AppLanguage _readSavedLanguage(Box<dynamic>? preferencesBox) {
    final savedValue = preferencesBox?.get(PreferenceKeys.appLanguage);
    if (savedValue is String) {
      return AppLanguage.values.firstWhere(
        (language) => language.name == savedValue,
        orElse: () => AppLanguage.english,
      );
    }

    return AppLanguage.english;
  }
}

Box<dynamic>? _preferencesBoxOrNull() {
  if (!Hive.isBoxOpen(AppConstants.appPreferencesBoxName)) return null;
  return Hive.box<dynamic>(AppConstants.appPreferencesBoxName);
}
