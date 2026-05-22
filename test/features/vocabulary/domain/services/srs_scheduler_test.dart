import 'package:flutter_test/flutter_test.dart';
import 'package:myan_nihongo/features/vocabulary/data/models/srs_progress_model.dart';
import 'package:myan_nihongo/features/vocabulary/domain/services/srs_scheduler.dart';

void main() {
  group('SrsScheduler', () {
    test('easy on a new word schedules tomorrow at level 1', () {
      final now = DateTime(2026, 5, 12, 9);

      final progress = SrsScheduler.review(
        vocabularyId: '1',
        rating: SrsRating.easy,
        now: now,
        level: 'N5',
        wordType: 'noun',
      );

      expect(progress.srsLevel, 1);
      expect(progress.reviewCount, 1);
      expect(progress.easyCount, 1);
      expect(progress.hardCount, 0);
      expect(progress.currentIntervalDays, 1);
      expect(progress.nextReviewAt, now.add(const Duration(days: 1)));
      expect(progress.level, 'N5');
      expect(progress.wordType, 'noun');
    });

    test('repeated easy reviews follow beginner-friendly intervals', () {
      final now = DateTime(2026, 5, 12, 9);
      var progress = SrsProgressModel.newWord(vocabularyId: '1', now: now);

      final intervals = <int>[];
      for (var i = 0; i < 5; i++) {
        progress = SrsScheduler.review(
          vocabularyId: '1',
          rating: SrsRating.easy,
          current: progress,
          now: now,
        );
        intervals.add(progress.currentIntervalDays);
      }

      expect(intervals, [1, 3, 7, 14, 30]);
      expect(progress.srsLevel, 5);
    });

    test('hard on a new word schedules another review soon', () {
      final now = DateTime(2026, 5, 12, 9);

      final progress = SrsScheduler.review(
        vocabularyId: '1',
        rating: SrsRating.hard,
        now: now,
      );

      expect(progress.srsLevel, 0);
      expect(progress.reviewCount, 1);
      expect(progress.hardCount, 1);
      expect(progress.nextReviewAt, now.add(const Duration(minutes: 10)));
    });

    test('hard lowers mature words and shortens their interval', () {
      final now = DateTime(2026, 5, 12, 9);
      final current = SrsProgressModel.newWord(
        vocabularyId: '1',
        now: now.subtract(const Duration(days: 30)),
      ).copyWith(srsLevel: 5, currentIntervalDays: 30, nextReviewAt: now);

      final progress = SrsScheduler.review(
        vocabularyId: '1',
        rating: SrsRating.hard,
        current: current,
        now: now,
      );

      expect(progress.srsLevel, 4);
      expect(progress.currentIntervalDays, 10);
      expect(progress.nextReviewAt, now.add(const Duration(days: 10)));
    });
  });
}
