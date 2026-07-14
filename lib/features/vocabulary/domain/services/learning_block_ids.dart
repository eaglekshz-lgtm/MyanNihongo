class LearningBlockIds {
  LearningBlockIds._();

  static const String _prefix = 'cards';

  static String blockId({
    required String level,
    required String? wordType,
    required int blockNumber,
  }) {
    final type = wordType ?? 'all';
    return '${_prefix}_${level}_${type}_$blockNumber';
  }

  static bool ownsBlockId(String blockId) => blockId.startsWith('${_prefix}_');
}
