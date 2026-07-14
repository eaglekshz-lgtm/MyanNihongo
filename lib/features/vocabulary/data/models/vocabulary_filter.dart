class VocabularyFilter {
  final String level;
  final String? wordType;
  final List<int> wordIds;
  final List<int> categoryIds;

  VocabularyFilter({
    required this.level,
    this.wordType,
    List<int> wordIds = const [],
    List<int> categoryIds = const [],
  }) : wordIds = List.unmodifiable(wordIds),
       categoryIds = List.unmodifiable(categoryIds);

  bool get hasWordIdFilter => wordIds.isNotEmpty;
  bool get hasCategoryFilter => categoryIds.isNotEmpty;
  bool get hasRemoteFilter => hasWordIdFilter || hasCategoryFilter;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VocabularyFilter &&
        other.level == level &&
        other.wordType == wordType &&
        _intListsEqual(other.wordIds, wordIds) &&
        _intListsEqual(other.categoryIds, categoryIds);
  }

  @override
  int get hashCode => Object.hash(
    level,
    wordType,
    Object.hashAll(wordIds),
    Object.hashAll(categoryIds),
  );

  static bool _intListsEqual(List<int> left, List<int> right) {
    if (identical(left, right)) return true;
    if (left.length != right.length) return false;

    for (var i = 0; i < left.length; i++) {
      if (left[i] != right[i]) return false;
    }

    return true;
  }
}
