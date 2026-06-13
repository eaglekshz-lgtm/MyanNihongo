class VocabularyStudyFlow {
  VocabularyStudyFlow._();

  static const String review = 'review';
  static const String cards = 'cards';

  static String normalize(String? value) {
    return value == cards ? cards : review;
  }

  static bool isReview(String? value) => normalize(value) == review;

  static bool isCards(String? value) => normalize(value) == cards;

  static String title(String? value) {
    return isCards(value) ? 'Learn New Words' : 'Recall Practice';
  }

  static String modeLabel(String? value) {
    return isCards(value) ? 'Learn New Words' : 'Recall Practice';
  }

  static String blockId({
    required String level,
    required String? wordType,
    required int blockNumber,
    required String? studyFlow,
  }) {
    final type = wordType ?? 'all';
    final legacyId = '${level}_${type}_$blockNumber';
    return isCards(studyFlow) ? '${cards}_$legacyId' : legacyId;
  }

  static bool ownsBlockId(String blockId, String? studyFlow) {
    final isCardBlock = blockId.startsWith('${cards}_');
    return isCards(studyFlow) ? isCardBlock : !isCardBlock;
  }

  static String fromBlockId(String blockId) {
    return blockId.startsWith('${cards}_') ? cards : review;
  }
}
