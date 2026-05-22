import '../../domain/services/srs_scheduler.dart';
import '../models/srs_progress_model.dart';

abstract class SrsProgressRepository {
  Future<SrsProgressModel?> getProgress(String vocabularyId);

  Future<List<SrsProgressModel>> getAllProgress();

  Future<Map<String, SrsProgressModel>> getProgressMap();

  Future<List<SrsProgressModel>> getDueProgress(DateTime now);

  Future<int> getDueCount(DateTime now);

  Future<SrsProgressModel> recordReview({
    required String vocabularyId,
    required SrsRating rating,
    String? level,
    String? wordType,
    DateTime? now,
  });
}
