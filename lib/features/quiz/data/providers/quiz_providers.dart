import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../vocabulary/data/models/vocabulary_item_model.dart';
import '../../../vocabulary/data/providers/vocabulary_provider.dart';

typedef QuizVocabularyRequest = ({String? level, int limit});

/// Provider for quiz-enabled vocabulary items
/// Uses autoDispose to clean up when widget is disposed
final quizVocabularyProvider = FutureProvider.family
    .autoDispose<List<VocabularyItemModel>, QuizVocabularyRequest>((
      ref,
      request,
    ) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return repository.getQuizVocabularyByLevel(
        request.level,
        limit: request.limit,
      );
    });
