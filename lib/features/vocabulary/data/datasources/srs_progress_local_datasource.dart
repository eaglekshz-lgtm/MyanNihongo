import 'package:hive/hive.dart';

import '../models/srs_progress_model.dart';

class SrsProgressLocalDataSource {
  SrsProgressLocalDataSource(this._box);

  final Box<SrsProgressModel> _box;

  Future<SrsProgressModel?> getProgress(String vocabularyId) async {
    return _box.get(vocabularyId);
  }

  Future<List<SrsProgressModel>> getAllProgress() async {
    return _box.values.toList();
  }

  Future<Map<String, SrsProgressModel>> getProgressMap() async {
    return {
      for (final progress in _box.values) progress.vocabularyId: progress,
    };
  }

  Future<List<SrsProgressModel>> getDueProgress(DateTime now) async {
    final due = _box.values.where((progress) => progress.isDue(now)).toList()
      ..sort((a, b) => a.nextReviewAt.compareTo(b.nextReviewAt));
    return due;
  }

  Future<int> getDueCount(DateTime now) async {
    return _box.values.where((progress) => progress.isDue(now)).length;
  }

  Future<void> saveProgress(SrsProgressModel progress) async {
    await _box.put(progress.vocabularyId, progress);
  }

  Future<void> clearAll() async {
    await _box.clear();
  }
}
