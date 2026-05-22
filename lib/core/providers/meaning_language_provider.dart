import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../constants/app_constants.dart';
import '../utils/logger.dart';

/// Enum for meaning language preference
enum MeaningLanguage {
  burmese('Burmese'),
  english('English');

  final String label;
  const MeaningLanguage(this.label);
}

/// Provider for meaning language preference.
final meaningLanguageProvider =
    StateNotifierProvider<MeaningLanguageNotifier, MeaningLanguage>((ref) {
      return MeaningLanguageNotifier(_preferencesBoxOrNull());
    });

class MeaningLanguageNotifier extends StateNotifier<MeaningLanguage> {
  MeaningLanguageNotifier(this._preferencesBox)
    : super(_readSavedLanguage(_preferencesBox));

  final Box<dynamic>? _preferencesBox;

  void setLanguage(MeaningLanguage language) {
    if (state == language) return;

    state = language;

    final preferencesBox = _preferencesBox;
    if (preferencesBox == null) return;

    unawaited(
      preferencesBox
          .put(PreferenceKeys.meaningLanguage, language.name)
          .catchError((Object error) {
            AppLogger.warning(
              'Meaning language save error: $error',
              'MeaningLanguage',
            );
          }),
    );
  }

  static MeaningLanguage _readSavedLanguage(Box<dynamic>? preferencesBox) {
    final savedValue = preferencesBox?.get(PreferenceKeys.meaningLanguage);
    if (savedValue is! String) return MeaningLanguage.burmese;

    return MeaningLanguage.values.firstWhere(
      (language) => language.name == savedValue,
      orElse: () => MeaningLanguage.burmese,
    );
  }
}

Box<dynamic>? _preferencesBoxOrNull() {
  if (!Hive.isBoxOpen(AppConstants.appPreferencesBoxName)) return null;
  return Hive.box<dynamic>(AppConstants.appPreferencesBoxName);
}
