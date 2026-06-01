import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/services/srs_scheduler.dart';
import '../datasources/srs_progress_local_datasource.dart';
import '../models/srs_progress_model.dart';
import '../models/vocabulary_item_model.dart';
import '../repositories/impl/srs_progress_repository_impl.dart';
import '../repositories/srs_progress_repository.dart';
import 'vocabulary_provider.dart';

class SrsDueVocabularyEntry {
  const SrsDueVocabularyEntry({required this.item, required this.progress});

  final VocabularyItemModel item;
  final SrsProgressModel progress;
}

final srsProgressBoxProvider = Provider<Box<SrsProgressModel>>((ref) {
  return Hive.box<SrsProgressModel>(AppConstants.srsProgressBoxName);
});

/// Stream provider to watch SRS progress box changes reactively
final srsProgressWatchProvider = StreamProvider<void>((ref) {
  final box = ref.watch(srsProgressBoxProvider);
  return box.watch();
});

final srsProgressLocalDataSourceProvider = Provider<SrsProgressLocalDataSource>(
  (ref) {
    return SrsProgressLocalDataSource(ref.read(srsProgressBoxProvider));
  },
);

final srsProgressRepositoryProvider = Provider<SrsProgressRepository>((ref) {
  return SrsProgressRepositoryImpl(
    dataSource: ref.read(srsProgressLocalDataSourceProvider),
  );
});

final srsProgressMapProvider =
    FutureProvider.autoDispose<Map<String, SrsProgressModel>>((ref) async {
      return ref.read(srsProgressRepositoryProvider).getProgressMap();
    });

final srsDueCountProvider = FutureProvider.autoDispose<int>((ref) async {
  return ref.read(srsProgressRepositoryProvider).getDueCount(DateTime.now());
});

final srsDueVocabularyProvider =
    FutureProvider.autoDispose<List<SrsDueVocabularyEntry>>((ref) async {
      final repository = ref.read(srsProgressRepositoryProvider);
      final vocabularyDataSource = ref.read(vocabularyLocalDataSourceProvider);
      final dueProgress = await repository.getDueProgress(DateTime.now());
      final entries = <SrsDueVocabularyEntry>[];

      for (final progress in dueProgress) {
        final item = await vocabularyDataSource.getVocabularyById(
          progress.vocabularyId,
        );
        if (item != null) {
          entries.add(SrsDueVocabularyEntry(item: item, progress: progress));
        }
      }

      return entries;
    });

final srsProgressForVocabularyProvider = FutureProvider.family
    .autoDispose<SrsProgressModel?, String>((ref, vocabularyId) async {
      return ref.read(srsProgressRepositoryProvider).getProgress(vocabularyId);
    });

final srsReviewRecorderProvider = Provider<SrsReviewRecorder>((ref) {
  return SrsReviewRecorder(ref);
});

class SrsReviewRecorder {
  SrsReviewRecorder(this._ref);

  final Ref _ref;

  Future<SrsProgressModel> record({
    required String vocabularyId,
    required SrsRating rating,
    String? level,
    String? wordType,
  }) async {
    final updated = await _ref
        .read(srsProgressRepositoryProvider)
        .recordReview(
          vocabularyId: vocabularyId,
          rating: rating,
          level: level,
          wordType: wordType,
        );

    _ref.invalidate(srsProgressMapProvider);
    _ref.invalidate(srsDueCountProvider);
    _ref.invalidate(srsDueVocabularyProvider);
    _ref.invalidate(srsProgressForVocabularyProvider(vocabularyId));

    return updated;
  }
}
