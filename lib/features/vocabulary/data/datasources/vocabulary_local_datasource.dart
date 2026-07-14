import 'dart:math';

import 'package:hive/hive.dart';
import '../models/vocabulary_item_model.dart';
import '../models/user_progress_model.dart';
import '../models/block_progress_model.dart';
import '../../../../core/utils/logger.dart';

/// Local data source for vocabulary items using Hive
class VocabularyLocalDataSource {
  final LazyBox<VocabularyItemModel> _vocabularyBox;
  final Box<UserProgressModel> _progressBox;
  final Box<BlockProgressModel> _blockProgressBox;
  final Box<dynamic> _appPreferencesBox;
  Future<Map<String, List<int>>>? _levelIndexRebuildFuture;
  Future<Map<String, int>>? _quizCountRebuildFuture;
  Future<Map<String, List<int>>>? _quizIndexRebuildFuture;

  static const String _levelIndexPrefix = 'vocabulary_level_index_';
  static const String _quizIndexPrefix = 'vocabulary_quiz_index_';
  static const String _quizCountPrefix = 'vocabulary_quiz_count_';
  static const String _quizCountsCompleteKey =
      'vocabulary_quiz_counts_complete';

  VocabularyLocalDataSource(
    this._vocabularyBox,
    this._progressBox,
    this._blockProgressBox,
    this._appPreferencesBox,
  );

  /// Get all vocabulary items
  Future<List<VocabularyItemModel>> getAllVocabulary() async {
    final items = <VocabularyItemModel>[];
    for (final key in _vocabularyBox.keys) {
      final item = await _vocabularyBox.get(key);
      if (item != null) {
        items.add(item);
      }
    }
    return items;
  }

  /// Get vocabulary items by level
  Future<List<VocabularyItemModel>> getVocabularyByLevel(String level) async {
    final normalizedLevel = level.toUpperCase();
    final ids = await _getOrBuildLevelIndex(normalizedLevel);
    return _itemsForIds(ids);
  }

  /// Get only a range of vocabulary items for a level.
  ///
  /// The range is resolved through a Hive-backed level index so callers do not
  /// need to materialize the whole level just to show one learning batch.
  Future<List<VocabularyItemModel>> getVocabularyByLevelRange(
    String level,
    int offset,
    int limit,
  ) async {
    if (limit <= 0) return [];

    final normalizedLevel = level.toUpperCase();
    final ids = await _getOrBuildLevelIndex(normalizedLevel);
    if (ids.isEmpty || offset >= ids.length) return [];

    final safeOffset = offset < 0 ? 0 : offset;
    final rangeIds = ids.skip(safeOffset).take(limit).toList();
    var items = await _itemsForIds(rangeIds);

    if (items.length == rangeIds.length) {
      return items;
    }

    // Repair stale index entries caused by old cache data or manual Hive edits.
    final rebuiltIds = await _rebuildLevelIndex(normalizedLevel);
    if (rebuiltIds.isEmpty || safeOffset >= rebuiltIds.length) return [];
    items = await _itemsForIds(rebuiltIds.skip(safeOffset).take(limit));
    return items;
  }

  /// Get locally cached count for a level without reading each object twice.
  Future<int> getCachedVocabularyCountByLevel(String level) async {
    final ids = await _getOrBuildLevelIndex(level.toUpperCase());
    return ids.length;
  }

  /// Read a stored level count synchronously when the level index is available.
  ///
  /// This is used by setup screens to paint level changes immediately without
  /// waiting for async cache repair or remote count fallbacks.
  int? getStoredVocabularyCountByLevel(String level) {
    return _readLevelIndex(level.toUpperCase())?.length;
  }

  /// Count locally cached quiz-capable vocabulary items.
  Future<int> getCachedQuizVocabularyCountByLevel(String? level) async {
    final normalizedLevel = level?.toUpperCase();

    if (normalizedLevel != null && normalizedLevel != 'ALL') {
      final cachedCount = _readQuizCount(normalizedLevel);
      if (cachedCount != null) return cachedCount;

      final counts = await _rebuildAllQuizCounts();
      final count = counts[normalizedLevel] ?? 0;
      if (!counts.containsKey(normalizedLevel)) {
        await _writeQuizCount(normalizedLevel, count);
      }
      return count;
    }

    final counts = await _getOrBuildAllQuizCounts();
    return counts.values.fold<int>(0, (sum, count) => sum + count);
  }

  /// Return a bounded random sample of locally cached quiz-capable items.
  ///
  /// Reservoir sampling keeps memory use capped by [limit], even if the local
  /// vocabulary cache grows significantly.
  Future<List<VocabularyItemModel>> getQuizVocabularyByLevel(
    String? level, {
    required int limit,
  }) async {
    if (limit <= 0) return [];

    final random = Random();
    final ids = await _getQuizVocabularyIds(level);
    if (ids.isEmpty) return [];

    final selectedIds = List<int>.from(ids)..shuffle(random);
    return _itemsForIds(selectedIds.take(limit));
  }

  /// Get a single vocabulary item by ID
  Future<VocabularyItemModel?> getVocabularyById(String id) async {
    return _vocabularyBox.get(int.tryParse(id) ?? id);
  }

  /// Save vocabulary items.
  /// Full-level refreshes replace the level; range fetches merge into cache.
  Future<void> saveVocabulary(
    List<VocabularyItemModel> items, {
    bool replaceLevel = true,
  }) async {
    if (items.isEmpty) return;

    // Get the tag from the first item (all items should have the same tag)
    final tag = items.first.tag.toUpperCase();
    final existingIds = replaceLevel
        ? await _rebuildLevelIndex(tag)
        : await _getOrBuildLevelIndex(tag);

    // Clear only existing items with the same tag to prevent duplicates
    if (replaceLevel && existingIds.isNotEmpty) {
      AppLogger.data(
        'Clearing ${existingIds.length} existing items with tag $tag',
        operation: 'DELETE',
      );
      await _vocabularyBox.deleteAll(existingIds);
    }

    // Now save the new items
    AppLogger.data(
      'Saving ${items.length} new items with tag $tag',
      operation: 'SAVE',
    );
    final map = {for (var item in items) item.id: item};
    await _vocabularyBox.putAll(map);
    final savedIds = replaceLevel
        ? items.map((item) => item.id)
        : {...existingIds, ...items.map((item) => item.id)};

    await _writeLevelIndex(tag, savedIds);
    final quizIds = await _quizIdsForIds(savedIds);
    await _writeQuizIndex(tag, quizIds);
    await _writeQuizCount(tag, quizIds.length);

    // Verify what was saved
    final savedCount = await getCachedVocabularyCountByLevel(tag);
    AppLogger.info(
      'Saved and verified: $savedCount items with tag $tag in Hive',
      'LocalDataSource',
    );
  }

  /// Get user progress for a vocabulary item
  Future<UserProgressModel?> getUserProgress(String vocabularyId) async {
    return _progressBox.get(vocabularyId);
  }

  /// Save user progress
  Future<void> saveUserProgress(UserProgressModel progress) async {
    await _progressBox.put(progress.vocabularyId, progress);
  }

  /// Get all user progress
  Future<List<UserProgressModel>> getAllProgress() async {
    return _progressBox.values.toList();
  }

  /// Clear all cached data
  Future<void> clearCache() async {
    await _vocabularyBox.clear();
    await _progressBox.clear();
    await _blockProgressBox.clear();
    final indexKeys = _appPreferencesBox.keys
        .where(
          (key) =>
              key is String &&
              (key.startsWith(_levelIndexPrefix) ||
                  key.startsWith(_quizIndexPrefix) ||
                  key.startsWith(_quizCountPrefix) ||
                  key == _quizCountsCompleteKey),
        )
        .toList();
    await _appPreferencesBox.deleteAll(indexKeys);
  }

  /// Get block progress
  Future<BlockProgressModel?> getBlockProgress(String blockId) async {
    return _blockProgressBox.get(blockId);
  }

  /// Save block progress
  Future<void> saveBlockProgress(BlockProgressModel progress) async {
    await _blockProgressBox.put(progress.blockId, progress);
  }

  /// Get all block progress
  Future<List<BlockProgressModel>> getAllBlockProgress() async {
    return _blockProgressBox.values.toList();
  }

  /// Get block progress for a specific level and word type
  Future<List<BlockProgressModel>> getBlockProgressByLevelAndType(
    String level,
    String? wordType,
  ) async {
    final type = wordType ?? 'all';
    return _blockProgressBox.values
        .where(
          (block) => block.level == level && (block.wordType ?? 'all') == type,
        )
        .toList();
  }

  String _levelIndexKey(String level) {
    return '$_levelIndexPrefix${level.toUpperCase()}';
  }

  String _quizCountKey(String level) {
    return '$_quizCountPrefix${level.toUpperCase()}';
  }

  String _quizIndexKey(String level) {
    return '$_quizIndexPrefix${level.toUpperCase()}';
  }

  List<int>? _readLevelIndex(String level) {
    final rawIndex = _appPreferencesBox.get(_levelIndexKey(level));
    if (rawIndex is! List) return null;

    final ids = <int>[];
    for (final value in rawIndex) {
      if (value is int) {
        ids.add(value);
      } else {
        final parsed = int.tryParse(value.toString());
        if (parsed != null) ids.add(parsed);
      }
    }
    return ids;
  }

  Future<void> _writeLevelIndex(String level, Iterable<int> ids) async {
    final uniqueIds = <int>[];
    final seenIds = <int>{};
    for (final id in ids) {
      if (seenIds.add(id)) uniqueIds.add(id);
    }
    await _appPreferencesBox.put(_levelIndexKey(level), uniqueIds);
  }

  List<int>? _readQuizIndex(String level) {
    final rawIndex = _appPreferencesBox.get(_quizIndexKey(level));
    if (rawIndex is! List) return null;

    final ids = <int>[];
    for (final value in rawIndex) {
      if (value is int) {
        ids.add(value);
      } else {
        final parsed = int.tryParse(value.toString());
        if (parsed != null) ids.add(parsed);
      }
    }
    ids.sort();
    return ids;
  }

  Future<void> _writeQuizIndex(String level, Iterable<int> ids) async {
    final sortedIds = ids.toSet().toList()..sort();
    await _appPreferencesBox.put(_quizIndexKey(level), sortedIds);
  }

  int? _readQuizCount(String level) {
    final rawCount = _appPreferencesBox.get(_quizCountKey(level));
    if (rawCount is int) return rawCount;
    if (rawCount is num) return rawCount.toInt();
    return int.tryParse(rawCount?.toString() ?? '');
  }

  Future<void> _writeQuizCount(String level, int count) async {
    await _appPreferencesBox.put(_quizCountKey(level), count);
  }

  Future<List<int>> _getOrBuildLevelIndex(String level) async {
    final cachedIndex = _readLevelIndex(level);
    if (cachedIndex != null) return cachedIndex;

    final normalizedLevel = level.toUpperCase();
    final indexes = await _rebuildAllLevelIndexes();
    final ids = indexes[normalizedLevel] ?? const <int>[];
    if (!indexes.containsKey(normalizedLevel)) {
      await _writeLevelIndex(normalizedLevel, ids);
    }
    return ids;
  }

  Future<List<int>> _rebuildLevelIndex(String level) async {
    final normalizedLevel = level.toUpperCase();
    final indexes = await _rebuildAllLevelIndexes();
    final ids = indexes[normalizedLevel] ?? const <int>[];
    if (!indexes.containsKey(normalizedLevel)) {
      await _writeLevelIndex(normalizedLevel, ids);
    }
    return ids;
  }

  Future<Map<String, List<int>>> _rebuildAllLevelIndexes() async {
    final activeRebuild = _levelIndexRebuildFuture;
    if (activeRebuild != null) return activeRebuild;

    final rebuild = _doRebuildAllLevelIndexes();
    _levelIndexRebuildFuture = rebuild;

    try {
      return await rebuild;
    } finally {
      if (identical(_levelIndexRebuildFuture, rebuild)) {
        _levelIndexRebuildFuture = null;
      }
    }
  }

  Future<Map<String, List<int>>> _doRebuildAllLevelIndexes() async {
    final indexes = <String, List<VocabularyItemModel>>{};
    for (final key in _vocabularyBox.keys) {
      final item = await _vocabularyBox.get(key);
      if (item == null) continue;

      final normalizedLevel = item.tag.toUpperCase();
      (indexes[normalizedLevel] ??= <VocabularyItemModel>[]).add(item);
    }

    final idIndexes = <String, List<int>>{};
    for (final entry in indexes.entries) {
      entry.value.sort(_compareVocabularyOrder);
      final ids = entry.value.map((item) => item.id).toList();
      idIndexes[entry.key] = ids;
      await _writeLevelIndex(entry.key, ids);
    }

    AppLogger.info(
      'Rebuilt ${indexes.length} vocabulary level indexes in one pass',
      'LocalDataSource',
    );

    return idIndexes;
  }

  int _compareVocabularyOrder(
    VocabularyItemModel left,
    VocabularyItemModel right,
  ) {
    final leftCategoryId = left.categoryId ?? 1 << 30;
    final rightCategoryId = right.categoryId ?? 1 << 30;
    final categoryComparison = leftCategoryId.compareTo(rightCategoryId);
    if (categoryComparison != 0) return categoryComparison;

    final leftRank = left.categoryRank ?? 1 << 30;
    final rightRank = right.categoryRank ?? 1 << 30;
    final rankComparison = leftRank.compareTo(rightRank);
    if (rankComparison != 0) return rankComparison;

    return left.id.compareTo(right.id);
  }

  Future<Map<String, int>> _getOrBuildAllQuizCounts() async {
    final hasCompleteCounts =
        _appPreferencesBox.get(_quizCountsCompleteKey) == true;
    if (!hasCompleteCounts) return _rebuildAllQuizCounts();

    final cachedCounts = <String, int>{};

    for (final key in _appPreferencesBox.keys) {
      if (key is! String || !key.startsWith(_quizCountPrefix)) continue;

      final level = key.substring(_quizCountPrefix.length).toUpperCase();
      final count = _readQuizCount(level);
      if (count == null) continue;

      cachedCounts[level] = count;
    }

    return cachedCounts;
  }

  Future<Map<String, int>> _rebuildAllQuizCounts() async {
    final activeRebuild = _quizCountRebuildFuture;
    if (activeRebuild != null) return activeRebuild;

    final rebuild = _rebuildAllQuizIndexes().then((indexes) {
      return {
        for (final entry in indexes.entries) entry.key: entry.value.length,
      };
    });
    _quizCountRebuildFuture = rebuild;

    try {
      return await rebuild;
    } finally {
      if (identical(_quizCountRebuildFuture, rebuild)) {
        _quizCountRebuildFuture = null;
      }
    }
  }

  Future<List<int>> _getQuizVocabularyIds(String? level) async {
    final normalizedLevel = level?.toUpperCase();

    if (normalizedLevel != null && normalizedLevel != 'ALL') {
      final cachedIndex = _readQuizIndex(normalizedLevel);
      if (cachedIndex != null) return cachedIndex;

      final indexes = await _rebuildAllQuizIndexes();
      final ids = indexes[normalizedLevel] ?? const <int>[];
      if (!indexes.containsKey(normalizedLevel)) {
        await _writeQuizIndex(normalizedLevel, ids);
        await _writeQuizCount(normalizedLevel, 0);
      }
      return ids;
    }

    final indexes = await _getOrBuildAllQuizIndexes();
    return indexes.values.expand((ids) => ids).toList(growable: false);
  }

  Future<Map<String, List<int>>> _getOrBuildAllQuizIndexes() async {
    final hasCompleteCounts =
        _appPreferencesBox.get(_quizCountsCompleteKey) == true;
    if (!hasCompleteCounts) return _rebuildAllQuizIndexes();

    final cachedIndexes = <String, List<int>>{};
    for (final key in _appPreferencesBox.keys) {
      if (key is! String || !key.startsWith(_quizIndexPrefix)) continue;

      final level = key.substring(_quizIndexPrefix.length).toUpperCase();
      final ids = _readQuizIndex(level);
      if (ids == null) continue;

      cachedIndexes[level] = ids;
    }

    if (cachedIndexes.isNotEmpty) return cachedIndexes;
    return _rebuildAllQuizIndexes();
  }

  Future<Map<String, List<int>>> _rebuildAllQuizIndexes() async {
    final activeRebuild = _quizIndexRebuildFuture;
    if (activeRebuild != null) return activeRebuild;

    final rebuild = _doRebuildAllQuizIndexes();
    _quizIndexRebuildFuture = rebuild;

    try {
      return await rebuild;
    } finally {
      if (identical(_quizIndexRebuildFuture, rebuild)) {
        _quizIndexRebuildFuture = null;
      }
    }
  }

  Future<Map<String, List<int>>> _doRebuildAllQuizIndexes() async {
    final indexes = <String, List<int>>{};
    for (final key in _vocabularyBox.keys) {
      final item = await _vocabularyBox.get(key);
      if (item?.quizzes == null) continue;

      final normalizedLevel = item!.tag.toUpperCase();
      (indexes[normalizedLevel] ??= <int>[]).add(item.id);
    }

    final staleIndexKeys = _appPreferencesBox.keys
        .where(
          (key) =>
              key is String &&
              (key.startsWith(_quizIndexPrefix) ||
                  key.startsWith(_quizCountPrefix)),
        )
        .toList();
    if (staleIndexKeys.isNotEmpty) {
      await _appPreferencesBox.deleteAll(staleIndexKeys);
    }

    for (final entry in indexes.entries) {
      entry.value.sort();
      await _writeQuizIndex(entry.key, entry.value);
      await _writeQuizCount(entry.key, entry.value.length);
    }
    await _appPreferencesBox.put(_quizCountsCompleteKey, true);

    AppLogger.info(
      'Rebuilt ${indexes.length} quiz-capable vocabulary indexes in one pass',
      'LocalDataSource',
    );

    return indexes;
  }

  Future<List<int>> _quizIdsForIds(Iterable<int> ids) async {
    final quizIds = <int>[];
    for (final id in ids) {
      final item = await _vocabularyBox.get(id);
      if (item?.quizzes != null) quizIds.add(id);
    }
    quizIds.sort();
    return quizIds;
  }

  Future<List<VocabularyItemModel>> _itemsForIds(Iterable<int> ids) async {
    final items = <VocabularyItemModel>[];
    for (final id in ids) {
      final item = await _vocabularyBox.get(id);
      if (item != null) {
        items.add(item);
      }
    }
    return items;
  }
}
