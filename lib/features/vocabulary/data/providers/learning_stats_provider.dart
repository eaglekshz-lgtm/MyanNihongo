import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import 'srs_progress_provider.dart';
import 'vocabulary_provider.dart';

class DailyLearningStats {
  const DailyLearningStats({
    required this.dailyGoalWords,
    required this.studiedToday,
    required this.trackedWords,
    required this.masteredWords,
    required this.dueReviewCount,
  });

  final int dailyGoalWords;
  final int studiedToday;
  final int trackedWords;
  final int masteredWords;
  final int dueReviewCount;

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
      ref.watch(srsProgressWatchProvider);

      final prefs = ref.read(appPreferencesBoxProvider);
      final userProgressBox = ref.read(userProgressBoxProvider);
      final srsProgressBox = ref.read(srsProgressBoxProvider);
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

      for (final progress in srsProgressBox.values) {
        trackedIds.add(progress.vocabularyId);
        if (progress.srsLevel >= 5) {
          masteredIds.add(progress.vocabularyId);
        }
        if (_isSameDay(progress.lastReviewedAt, now)) {
          studiedTodayIds.add(progress.vocabularyId);
        }
      }

      final dueReviewCount = srsProgressBox.values
          .where((progress) => progress.isDue(now))
          .length;

      return DailyLearningStats(
        dailyGoalWords: dailyGoal,
        studiedToday: studiedTodayIds.length,
        trackedWords: trackedIds.length,
        masteredWords: masteredIds.length,
        dueReviewCount: dueReviewCount,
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
