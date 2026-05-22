import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/srs_progress_model.dart';
import '../models/user_progress_model.dart';
import '../models/vocabulary_item_model.dart';
import 'srs_progress_provider.dart';
import 'vocabulary_provider.dart';

class WeakWordEntry {
  const WeakWordEntry({
    required this.item,
    required this.score,
    required this.mistakeCount,
    required this.hardCount,
    required this.reviewCount,
    required this.accuracy,
    this.userProgress,
    this.srsProgress,
  });

  final VocabularyItemModel item;
  final int score;
  final int mistakeCount;
  final int hardCount;
  final int reviewCount;
  final double? accuracy;
  final UserProgressModel? userProgress;
  final SrsProgressModel? srsProgress;

  bool get hasLowAccuracy => accuracy != null && accuracy! < 0.65;

  String get accuracyLabel {
    final value = accuracy;
    if (value == null) return 'New';
    return '${(value * 100).round()}%';
  }
}

final weakWordsProvider = FutureProvider.autoDispose<List<WeakWordEntry>>((
  ref,
) async {
  final userProgressBox = ref.read(userProgressBoxProvider);
  final srsProgressBox = ref.read(srsProgressBoxProvider);
  final vocabularyDataSource = ref.read(vocabularyLocalDataSourceProvider);

  final userProgressById = {
    for (final progress in userProgressBox.values)
      progress.vocabularyId: progress,
  };
  final srsProgressById = {
    for (final progress in srsProgressBox.values)
      progress.vocabularyId: progress,
  };
  final vocabularyIds = {...userProgressById.keys, ...srsProgressById.keys};
  final entries = <WeakWordEntry>[];

  for (final vocabularyId in vocabularyIds) {
    final userProgress = userProgressById[vocabularyId];
    final srsProgress = srsProgressById[vocabularyId];
    final score = _weaknessScore(userProgress, srsProgress);
    if (score <= 0) continue;

    final item = await vocabularyDataSource.getVocabularyById(vocabularyId);
    if (item == null) continue;

    entries.add(
      WeakWordEntry(
        item: item,
        score: score,
        mistakeCount: userProgress?.timesAnsweredIncorrectly ?? 0,
        hardCount: srsProgress?.hardCount ?? 0,
        reviewCount: max(
          srsProgress?.reviewCount ?? 0,
          (userProgress?.timesAnsweredCorrectly ?? 0) +
              (userProgress?.timesAnsweredIncorrectly ?? 0),
        ),
        accuracy: _accuracy(userProgress),
        userProgress: userProgress,
        srsProgress: srsProgress,
      ),
    );
  }

  entries.sort((a, b) {
    final scoreCompare = b.score.compareTo(a.score);
    if (scoreCompare != 0) return scoreCompare;
    return b.mistakeCount.compareTo(a.mistakeCount);
  });

  return entries;
});

final weakWordsCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final entries = await ref.watch(weakWordsProvider.future);
  return entries.length;
});

int _weaknessScore(
  UserProgressModel? userProgress,
  SrsProgressModel? srsProgress,
) {
  var score = 0;
  final incorrect = userProgress?.timesAnsweredIncorrectly ?? 0;
  final correct = userProgress?.timesAnsweredCorrectly ?? 0;
  final hardCount = srsProgress?.hardCount ?? 0;
  final easyCount = srsProgress?.easyCount ?? 0;
  final reviewCount = srsProgress?.reviewCount ?? 0;
  final accuracy = _accuracy(userProgress);

  score += incorrect * 3;
  score += hardCount * 2;

  if (accuracy != null && accuracy < 0.65) score += 4;
  if (srsProgress?.lastRating == 'hard') score += 3;
  if (reviewCount > 0 && (srsProgress?.srsLevel ?? 0) <= 1) score += 2;
  if (hardCount > easyCount && hardCount > 0) score += 2;
  if (incorrect == 0 && hardCount == 0 && correct > 0) score -= 2;

  return score;
}

double? _accuracy(UserProgressModel? userProgress) {
  if (userProgress == null) return null;

  final total =
      userProgress.timesAnsweredCorrectly +
      userProgress.timesAnsweredIncorrectly;
  if (total == 0) return null;

  return userProgress.timesAnsweredCorrectly / total;
}
