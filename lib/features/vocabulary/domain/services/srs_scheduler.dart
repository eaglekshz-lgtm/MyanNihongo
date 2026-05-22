import 'dart:math';

import '../../data/models/srs_progress_model.dart';

enum SrsRating {
  hard('hard'),
  easy('easy');

  const SrsRating(this.code);

  final String code;
}

class SrsScheduler {
  SrsScheduler._();

  static const List<int> easyIntervalsInDays = [1, 3, 7, 14, 30, 60, 120];
  static const Duration newHardDelay = Duration(minutes: 10);
  static const int maxSrsLevel = 7;

  static SrsProgressModel review({
    required String vocabularyId,
    required SrsRating rating,
    SrsProgressModel? current,
    DateTime? now,
    String? level,
    String? wordType,
  }) {
    final reviewedAt = now ?? DateTime.now();
    final progress =
        current ??
        SrsProgressModel.newWord(
          vocabularyId: vocabularyId,
          level: level,
          wordType: wordType,
          now: reviewedAt,
        );

    return switch (rating) {
      SrsRating.easy => _applyEasy(progress, reviewedAt, level, wordType),
      SrsRating.hard => _applyHard(progress, reviewedAt, level, wordType),
    };
  }

  static SrsProgressModel _applyEasy(
    SrsProgressModel progress,
    DateTime reviewedAt,
    String? level,
    String? wordType,
  ) {
    final nextLevel = min(progress.srsLevel + 1, maxSrsLevel);
    final intervalDays = easyIntervalsInDays[nextLevel - 1];

    return progress.copyWith(
      level: level,
      wordType: wordType,
      srsLevel: nextLevel,
      reviewCount: progress.reviewCount + 1,
      easyCount: progress.easyCount + 1,
      lastReviewedAt: reviewedAt,
      nextReviewAt: reviewedAt.add(Duration(days: intervalDays)),
      currentIntervalDays: intervalDays,
      lastRating: SrsRating.easy.code,
      updatedAt: reviewedAt,
    );
  }

  static SrsProgressModel _applyHard(
    SrsProgressModel progress,
    DateTime reviewedAt,
    String? level,
    String? wordType,
  ) {
    final nextLevel = max(progress.srsLevel - 1, 0);
    final delay = _hardDelay(progress);

    return progress.copyWith(
      level: level,
      wordType: wordType,
      srsLevel: nextLevel,
      reviewCount: progress.reviewCount + 1,
      hardCount: progress.hardCount + 1,
      lastReviewedAt: reviewedAt,
      nextReviewAt: reviewedAt.add(delay),
      currentIntervalDays: delay.inDays,
      lastRating: SrsRating.hard.code,
      updatedAt: reviewedAt,
    );
  }

  static Duration _hardDelay(SrsProgressModel progress) {
    if (progress.srsLevel <= 1) {
      return newHardDelay;
    }

    if (progress.srsLevel == 2) {
      return const Duration(days: 1);
    }

    final reducedDays = max(1, progress.currentIntervalDays ~/ 3);
    return Duration(days: reducedDays);
  }
}
