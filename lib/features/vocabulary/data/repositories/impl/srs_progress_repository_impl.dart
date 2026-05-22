import '../../datasources/srs_progress_local_datasource.dart';
import '../../models/srs_progress_model.dart';
import '../srs_progress_repository.dart';
import '../../../domain/services/srs_scheduler.dart';

class SrsProgressRepositoryImpl implements SrsProgressRepository {
  SrsProgressRepositoryImpl({required SrsProgressLocalDataSource dataSource})
    : _dataSource = dataSource;

  final SrsProgressLocalDataSource _dataSource;

  @override
  Future<SrsProgressModel?> getProgress(String vocabularyId) {
    return _dataSource.getProgress(vocabularyId);
  }

  @override
  Future<List<SrsProgressModel>> getAllProgress() {
    return _dataSource.getAllProgress();
  }

  @override
  Future<Map<String, SrsProgressModel>> getProgressMap() {
    return _dataSource.getProgressMap();
  }

  @override
  Future<List<SrsProgressModel>> getDueProgress(DateTime now) {
    return _dataSource.getDueProgress(now);
  }

  @override
  Future<int> getDueCount(DateTime now) {
    return _dataSource.getDueCount(now);
  }

  @override
  Future<SrsProgressModel> recordReview({
    required String vocabularyId,
    required SrsRating rating,
    String? level,
    String? wordType,
    DateTime? now,
  }) async {
    final current = await _dataSource.getProgress(vocabularyId);
    final updated = SrsScheduler.review(
      vocabularyId: vocabularyId,
      rating: rating,
      current: current,
      now: now,
      level: level,
      wordType: wordType,
    );
    await _dataSource.saveProgress(updated);
    return updated;
  }
}
