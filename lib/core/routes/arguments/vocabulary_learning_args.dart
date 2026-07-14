/// Arguments for VocabularyLearningPage
class VocabularyLearningArgs {
  final String level;
  final String? wordType;
  final List<int> wordIds;
  final List<int> categoryIds;
  final String learningMode;
  final int? startIndex;
  final int? batchSize;
  final bool returnHomeOnFinish;

  VocabularyLearningArgs({
    required this.level,
    this.wordType,
    List<int> wordIds = const [],
    List<int> categoryIds = const [],
    required this.learningMode,
    this.startIndex,
    this.batchSize,
    this.returnHomeOnFinish = false,
  }) : wordIds = List.unmodifiable(wordIds),
       categoryIds = List.unmodifiable(categoryIds);
}
