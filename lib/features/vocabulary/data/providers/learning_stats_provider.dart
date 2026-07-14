import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import 'vocabulary_provider.dart';

class DailyLearningStats {
  const DailyLearningStats({
    required this.dailyGoalWords,
    required this.studiedToday,
    required this.trackedWords,
    required this.masteredWords,
  });

  final int dailyGoalWords;
  final int studiedToday;
  final int trackedWords;
  final int masteredWords;

  int get remainingWords {
    final remaining = dailyGoalWords - studiedToday;
    return remaining > 0 ? remaining : 0;
  }

  double get dailyProgress {
    if (dailyGoalWords <= 0) return 0;
    return (studiedToday / dailyGoalWords).clamp(0.0, 1.0);
  }

  bool get hasMetGoal => studiedToday >= dailyGoalWords;
}

final dailyLearningStatsProvider =
    FutureProvider.autoDispose<DailyLearningStats>((ref) async {
      ref.watch(userProgressWatchProvider);

      final prefs = ref.read(appPreferencesBoxProvider);
      final userProgressBox = ref.read(userProgressBoxProvider);
      final now = DateTime.now();

      final dailyGoal = _readDailyGoalWords(
        prefs.get(PreferenceKeys.dailyGoalWords),
      );
      final studiedTodayIds = <String>{};
      final trackedIds = <String>{};
      final masteredIds = <String>{};

      for (final progress in userProgressBox.values) {
        trackedIds.add(progress.vocabularyId);
        if (progress.isMastered) {
          masteredIds.add(progress.vocabularyId);
        }
        if (_isSameDay(progress.lastReviewed, now)) {
          studiedTodayIds.add(progress.vocabularyId);
        }
      }

      return DailyLearningStats(
        dailyGoalWords: dailyGoal,
        studiedToday: studiedTodayIds.length,
        trackedWords: trackedIds.length,
        masteredWords: masteredIds.length,
      );
    });

int _readDailyGoalWords(Object? value) {
  if (value is int && value > 0) return value;
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null && parsed > 0) return parsed;
  }
  return AppConstants.defaultDailyGoalWords;
}

bool _isSameDay(DateTime? date, DateTime now) {
  if (date == null) return false;
  return date.year == now.year &&
      date.month == now.month &&
      date.day == now.day;
}
