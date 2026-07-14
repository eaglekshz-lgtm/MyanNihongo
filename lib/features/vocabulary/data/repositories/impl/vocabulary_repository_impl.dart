import 'dart:math';

import '../vocabulary_repository.dart';
import '../../models/vocabulary_item_model.dart';
import '../../models/vocabulary_filter.dart';
import '../../models/user_progress_model.dart';
import '../../models/block_progress_model.dart';
import '../../models/system_update_model.dart';
import '../../datasources/vocabulary_local_datasource.dart';
import '../../datasources/vocabulary_remote_datasource.dart';
import '../../datasources/system_update_datasource.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/utils/logger.dart';

enum _LevelSyncStatus { updated, skipped, cacheFallback, failed }

class _LevelSyncOutcome {
  const _LevelSyncOutcome(this.level, this.status);

  final String level;
  final _LevelSyncStatus status;
}

/// Implementation of VocabularyRepository
/// Handles data fetching with remote/cache fallback behavior
/// Now includes system update checking to avoid unnecessary fetches
class VocabularyRepositoryImpl implements VocabularyRepository {
  final VocabularyLocalDataSource _localDataSource;
  final VocabularyRemoteDataSource _remoteDataSource;
  final SystemUpdateDataSource? _systemUpdateDataSource;

  VocabularyRepositoryImpl({
    required VocabularyLocalDataSource localDataSource,
    required VocabularyRemoteDataSource remoteDataSource,
    SystemUpdateDataSource? systemUpdateDataSource,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource,
       _systemUpdateDataSource = systemUpdateDataSource;

  @override
  Future<VocabularySyncResult> syncVocabularyIfNeeded({
    bool force = false,
  }) async {
    final updatedLevels = <String>[];
    final skippedLevels = <String>[];
    final cacheFallbackLevels = <String>[];
    final failedLevels = <String>[];

    for (final level in AppConstants.jlptLevels) {
      final outcome = await _syncVocabularyLevelIfNeeded(level, force: force);

      switch (outcome.status) {
        case _LevelSyncStatus.updated:
          updatedLevels.add(outcome.level);
          break;
        case _LevelSyncStatus.skipped:
          skippedLevels.add(outcome.level);
          break;
        case _LevelSyncStatus.cacheFallback:
          cacheFallbackLevels.add(outcome.level);
          break;
        case _LevelSyncStatus.failed:
          failedLevels.add(outcome.level);
          break;
      }
    }

    return VocabularySyncResult(
      updatedLevels: updatedLevels,
      skippedLevels: skippedLevels,
      cacheFallbackLevels: cacheFallbackLevels,
      failedLevels: failedLevels,
    );
  }

  Future<_LevelSyncOutcome> _syncVocabularyLevelIfNeeded(
    String level, {
    required bool force,
  }) async {
    final normalizedLevel = _normalizeLevel(level);
    final cachedCount = await _localDataSource.getCachedVocabularyCountByLevel(
      normalizedLevel,
    );

    var shouldFetch = force || cachedCount == 0;
    SystemUpdateModel? serverUpdate;

    if (!shouldFetch && _systemUpdateDataSource != null) {
      try {
        serverUpdate = await _systemUpdateDataSource.getSystemUpdateByTag(
          normalizedLevel,
        );

        if (serverUpdate == null) {
          AppLogger.info(
            'No update record for $normalizedLevel, keeping local cache',
            'VocabRepository',
          );
          return _LevelSyncOutcome(normalizedLevel, _LevelSyncStatus.skipped);
        }

        final localUpdate = await _systemUpdateDataSource.getLocalSystemUpdate(
          normalizedLevel,
        );
        shouldFetch =
            localUpdate == null ||
            serverUpdate.needsUpdate(localUpdate.lastUpdatedAt);
      } catch (e) {
        AppLogger.warning(
          'Update check failed for $normalizedLevel, using cache if available: $e',
          'VocabRepository',
        );
        if (cachedCount > 0) {
          return _LevelSyncOutcome(
            normalizedLevel,
            _LevelSyncStatus.cacheFallback,
          );
        }
        shouldFetch = true;
      }
    }

    if (!shouldFetch) {
      return _LevelSyncOutcome(normalizedLevel, _LevelSyncStatus.skipped);
    }

    try {
      await _fetchAndReplaceLevel(normalizedLevel, serverUpdate: serverUpdate);
      return _LevelSyncOutcome(normalizedLevel, _LevelSyncStatus.updated);
    } catch (e) {
      AppLogger.warning(
        'Vocabulary sync failed for $normalizedLevel: $e',
        'VocabRepository',
      );
      return _LevelSyncOutcome(
        normalizedLevel,
        cachedCount > 0
            ? _LevelSyncStatus.cacheFallback
            : _LevelSyncStatus.failed,
      );
    }
  }

  Future<List<VocabularyItemModel>> _fetchAndReplaceLevel(
    String level, {
    SystemUpdateModel? serverUpdate,
  }) async {
    final normalizedLevel = _normalizeLevel(level);
    final vocabularyFromApi = await _remoteDataSource.getVocabularyByLevel(
      normalizedLevel,
    );

    if (vocabularyFromApi.isEmpty) {
      throw Exception('API returned empty list for $normalizedLevel');
    }

    AppLogger.data(
      'Saving ${vocabularyFromApi.length} $normalizedLevel items from API to cache',
      operation: 'SAVE',
    );
    await _localDataSource.saveVocabulary(vocabularyFromApi);
    await _saveSystemUpdateAfterFetch(normalizedLevel, serverUpdate);
    return vocabularyFromApi;
  }

  Future<void> _saveSystemUpdateAfterFetch(
    String level,
    SystemUpdateModel? serverUpdate,
  ) async {
    final systemUpdateDataSource = _systemUpdateDataSource;
    if (systemUpdateDataSource == null) return;

    try {
      final update =
          serverUpdate ??
          await systemUpdateDataSource.getSystemUpdateByTag(level);
      if (update != null) {
        await systemUpdateDataSource.saveLocalSystemUpdate(update);
      }
    } catch (e) {
      AppLogger.warning(
        'Error saving system update timestamp for $level: $e',
        'VocabRepository',
      );
    }
  }

  @override
  Future<List<VocabularyItemModel>> getVocabularyByLevelAndType(
    VocabularyFilter filter,
  ) async {
    final normalizedLevel = _normalizeLevel(filter.level);
    var cachedVocabulary = <VocabularyItemModel>[];

    if (filter.hasRemoteFilter) {
      try {
        final vocabularyFromApi = await _remoteDataSource.getVocabularyByFilter(
          VocabularyFilter(
            level: normalizedLevel,
            wordType: filter.wordType,
            wordIds: filter.wordIds,
            categoryIds: filter.categoryIds,
          ),
        );
        if (vocabularyFromApi.isNotEmpty) {
          await _localDataSource.saveVocabulary(
            vocabularyFromApi,
            replaceLevel: false,
          );
        }
        return vocabularyFromApi;
      } catch (apiError) {
        AppLogger.warning(
          'Remote filtered vocabulary load failed for $normalizedLevel: $apiError',
          'VocabRepository',
        );
      }
    }

    try {
      cachedVocabulary = await _localDataSource.getVocabularyByLevel(
        normalizedLevel,
      );
      if (cachedVocabulary.isNotEmpty) {
        AppLogger.info(
          'Using ${cachedVocabulary.length} cached $normalizedLevel items',
          'VocabRepository',
        );
        if (filter.hasRemoteFilter || _hasCategoryMetadata(cachedVocabulary)) {
          return _filterVocabulary(
            cachedVocabulary,
            wordType: filter.wordType,
            wordIds: filter.wordIds,
          );
        }

        AppLogger.info(
          'Cached $normalizedLevel items have no category metadata; refreshing category-sorted data',
          'VocabRepository',
        );
      }
    } catch (e) {
      AppLogger.warning(
        'Error reading $normalizedLevel vocabulary cache: $e',
        'VocabRepository',
      );
    }

    try {
      final vocabularyFromApi = await _fetchAndReplaceLevel(normalizedLevel);
      return _filterVocabulary(
        vocabularyFromApi,
        wordType: filter.wordType,
        wordIds: filter.wordIds,
      );
    } catch (apiError) {
      AppLogger.warning(
        'Remote vocabulary load failed for $normalizedLevel: $apiError',
        'VocabRepository',
      );
      return _filterVocabulary(
        cachedVocabulary,
        wordType: filter.wordType,
        wordIds: filter.wordIds,
      );
    }
  }

  @override
  Future<List<VocabularyItemModel>> getVocabularyByLevel(String level) async {
    final filter = VocabularyFilter(level: level, wordType: 'all');
    return getVocabularyByLevelAndType(filter);
  }

  @override
  Future<int> getVocabularyCountByLevel(String level) async {
    final normalizedLevel = _normalizeLevel(level);
    final cachedCount = await _localDataSource.getCachedVocabularyCountByLevel(
      normalizedLevel,
    );

    if (cachedCount > 0) {
      return cachedCount;
    }

    try {
      final count = await _remoteDataSource.getVocabularyCountByLevel(
        normalizedLevel,
      );
      AppLogger.data(
        'Retrieved count from remote: $count for level $normalizedLevel',
        operation: 'READ',
      );
      return count;
    } catch (e) {
      AppLogger.warning(
        'Failed to get count from remote, using local cache: $e',
        'VocabRepository',
      );
      return cachedCount;
    }
  }

  @override
  Future<int> getQuizVocabularyCountByLevel(String? level) async {
    final cachedCount = await _localDataSource
        .getCachedQuizVocabularyCountByLevel(level);

    if (cachedCount > 0) {
      return cachedCount;
    }

    if (_isAllLevel(level)) {
      var totalCount = 0;
      for (final jlptLevel in AppConstants.jlptLevels) {
        totalCount += await getVocabularyCountByLevel(jlptLevel);
      }
      return totalCount;
    }

    return getVocabularyCountByLevel(level!);
  }

  @override
  Future<List<VocabularyItemModel>> getQuizVocabularyByLevel(
    String? level, {
    required int limit,
  }) async {
    if (limit <= 0) return [];

    final cachedVocabulary = await _localDataSource.getQuizVocabularyByLevel(
      level,
      limit: limit,
    );

    if (cachedVocabulary.isNotEmpty) {
      return cachedVocabulary;
    }

    if (_isAllLevel(level)) {
      final vocabulary = <VocabularyItemModel>[];
      for (final jlptLevel in AppConstants.jlptLevels) {
        final levelVocabulary = await getVocabularyByLevel(jlptLevel);
        vocabulary.addAll(levelVocabulary);
      }
      return _sampleQuizVocabulary(vocabulary, limit);
    }

    final vocabulary = await getVocabularyByLevel(level!);
    return _sampleQuizVocabulary(vocabulary, limit);
  }

  @override
  Future<List<VocabularyItemModel>> getVocabularyByLevelWithRange(
    String level,
    int offset,
    int limit, {
    String? wordType,
    List<int> wordIds = const [],
    List<int> categoryIds = const [],
  }) async {
    if (limit <= 0) return [];

    final normalizedLevel = level.toUpperCase();
    final safeOffset = offset < 0 ? 0 : offset;
    var cachedVocabulary = <VocabularyItemModel>[];
    final filter = VocabularyFilter(
      level: normalizedLevel,
      wordType: wordType,
      wordIds: wordIds,
      categoryIds: categoryIds,
    );

    if (filter.hasRemoteFilter || !_isAllWordType(wordType)) {
      try {
        final vocabulary = await _remoteDataSource
            .getVocabularyByFilterWithRange(filter, safeOffset, limit);
        if (vocabulary.isNotEmpty) {
          await _localDataSource.saveVocabulary(
            vocabulary,
            replaceLevel: false,
          );
        }
        return vocabulary;
      } catch (e) {
        AppLogger.warning(
          'Filtered remote range load failed for $normalizedLevel: $e',
          'VocabRepository',
        );
      }

      try {
        final allCachedVocabulary = await _localDataSource.getVocabularyByLevel(
          normalizedLevel,
        );
        return _filterVocabulary(
          allCachedVocabulary,
          wordType: wordType,
          wordIds: wordIds,
        ).skip(safeOffset).take(limit).toList();
      } catch (e) {
        AppLogger.warning(
          'Filtered cached range fallback failed for $normalizedLevel: $e',
          'VocabRepository',
        );
        return const [];
      }
    }

    // First, return a complete cached range immediately when available.
    try {
      cachedVocabulary = await _localDataSource.getVocabularyByLevelRange(
        normalizedLevel,
        safeOffset,
        limit,
      );

      if (cachedVocabulary.length == limit) {
        if (_hasCategoryMetadata(cachedVocabulary)) {
          AppLogger.info(
            'Using cached range for $normalizedLevel (offset: $safeOffset, limit: $limit)',
            'VocabRepository',
          );
          return cachedVocabulary;
        }

        AppLogger.info(
          'Cached range for $normalizedLevel has no category metadata; refreshing category-sorted data',
          'VocabRepository',
        );
      }

      if (cachedVocabulary.isNotEmpty) {
        AppLogger.info(
          'Partial cached range for $normalizedLevel: ${cachedVocabulary.length}/$limit items',
          'VocabRepository',
        );
      }
    } catch (e) {
      AppLogger.warning('Error checking cache: $e', 'VocabRepository');
    }

    // Fetch only the requested range when cache is missing or incomplete.
    try {
      final vocabulary = await _fetchVocabularyRangeFromRemote(
        normalizedLevel,
        safeOffset,
        limit,
      );
      if (vocabulary.isNotEmpty) {
        return vocabulary;
      }

      return cachedVocabulary;
    } catch (e) {
      AppLogger.error(
        'Failed to fetch vocabulary with range: $e',
        tag: 'VocabRepository',
        error: e,
      );

      return cachedVocabulary;
    }
  }

  Future<List<VocabularyItemModel>> _fetchVocabularyRangeFromRemote(
    String level,
    int offset,
    int limit,
  ) async {
    final vocabulary = await _remoteDataSource.getVocabularyByLevelWithRange(
      level,
      offset,
      limit,
    );

    AppLogger.data(
      'Retrieved ${vocabulary.length} items from remote (offset: $offset, limit: $limit)',
      operation: 'READ',
    );

    if (vocabulary.isEmpty) {
      return vocabulary;
    }

    try {
      await _localDataSource.saveVocabulary(vocabulary, replaceLevel: false);
      AppLogger.info(
        'Saved ${vocabulary.length} range items to cache',
        'VocabRepository',
      );
    } catch (saveError) {
      AppLogger.warning(
        'Failed to save range to cache: $saveError',
        'VocabRepository',
      );
    }

    return vocabulary;
  }

  @override
  Future<List<VocabularyItemModel>> getAllVocabulary() async {
    return await _localDataSource.getAllVocabulary();
  }

  @override
  Future<void> saveVocabulary(List<VocabularyItemModel> vocabulary) async {
    await _localDataSource.saveVocabulary(vocabulary);
  }

  @override
  Future<UserProgressModel?> getUserProgress(String vocabularyId) async {
    return await _localDataSource.getUserProgress(vocabularyId);
  }

  @override
  Future<List<UserProgressModel>> getAllUserProgress() async {
    return await _localDataSource.getAllProgress();
  }

  @override
  Future<void> saveUserProgress(UserProgressModel progress) async {
    await _localDataSource.saveUserProgress(progress);
  }

  @override
  Future<List<BlockProgressModel>> getBlockProgressByLevelAndType(
    String level,
    String? wordType,
  ) async {
    return await _localDataSource.getBlockProgressByLevelAndType(
      level,
      wordType,
    );
  }

  @override
  Future<BlockProgressModel?> getBlockProgress(String blockId) async {
    return await _localDataSource.getBlockProgress(blockId);
  }

  @override
  Future<void> saveBlockProgress(BlockProgressModel progress) async {
    await _localDataSource.saveBlockProgress(progress);
  }

  @override
  Future<UserProgressModel> updateUserProgress(
    String vocabularyId,
    bool isCorrect,
  ) async {
    // Get existing progress or create new one
    var progress = await _localDataSource.getUserProgress(vocabularyId);

    if (progress == null) {
      // Create new progress entry
      progress = UserProgressModel(
        vocabularyId: vocabularyId,
        timesViewed: 1,
        timesAnsweredCorrectly: isCorrect ? 1 : 0,
        timesAnsweredIncorrectly: isCorrect ? 0 : 1,
        lastReviewed: DateTime.now(),
        isMastered: false,
      );
    } else {
      final correctAnswers =
          progress.timesAnsweredCorrectly + (isCorrect ? 1 : 0);
      final incorrectAnswers =
          progress.timesAnsweredIncorrectly + (isCorrect ? 0 : 1);
      final totalAnswers = correctAnswers + incorrectAnswers;
      final accuracy = totalAnswers == 0 ? 0.0 : correctAnswers / totalAnswers;

      progress = progress.copyWith(
        timesViewed: progress.timesViewed + 1,
        timesAnsweredCorrectly: correctAnswers,
        timesAnsweredIncorrectly: incorrectAnswers,
        lastReviewed: DateTime.now(),
        isMastered: accuracy >= AppConstants.masteryThreshold,
      );
    }

    // Save updated progress
    await _localDataSource.saveUserProgress(progress);

    AppLogger.info(
      'Updated progress for vocabulary $vocabularyId: '
          'viewed=${progress.timesViewed}, '
          'correct=${progress.timesAnsweredCorrectly}, '
          'incorrect=${progress.timesAnsweredIncorrectly}, '
          'mastered=${progress.isMastered}',
      'VocabRepository',
    );

    return progress;
  }

  @override
  Future<BlockProgressModel> updateBlockProgress(
    String blockId,
    String level,
    int blockNumber,
    int startIndex,
    int completedWords,
    int totalWords, {
    String? wordType,
    bool isCompleted = false,
  }) async {
    // Get existing progress or create new one
    var progress = await _localDataSource.getBlockProgress(blockId);

    if (progress == null) {
      // Create new progress entry
      progress = BlockProgressModel(
        blockId: blockId,
        blockNumber: blockNumber,
        level: level,
        wordType: wordType,
        startIndex: startIndex,
        completedWords: completedWords,
        totalWords: totalWords,
        lastStudied: DateTime.now(),
        isCompleted: isCompleted,
        completionCount: isCompleted ? 1 : 0,
      );
    } else {
      // Update existing progress
      final wasCompleted = progress.isCompleted;
      final nowCompleted = isCompleted || completedWords >= totalWords;

      progress = progress.copyWith(
        completedWords: completedWords,
        totalWords: totalWords,
        lastStudied: DateTime.now(),
        isCompleted: nowCompleted,
        // Increment completion count if transitioning from incomplete to complete
        completionCount: (!wasCompleted && nowCompleted)
            ? progress.completionCount + 1
            : progress.completionCount,
      );
    }

    // Save updated progress
    await _localDataSource.saveBlockProgress(progress);

    AppLogger.info(
      'Updated block progress $blockId: '
          '${progress.completedWords}/$totalWords, '
          'completed=${progress.isCompleted}, '
          'count=${progress.completionCount}',
      'VocabRepository',
    );

    return progress;
  }

  @override
  Future<void> resetBlockProgress(String blockId) async {
    // Get existing progress
    final progress = await _localDataSource.getBlockProgress(blockId);

    if (progress != null) {
      // Reset progress while keeping completion history
      final resetProgress = progress.copyWith(
        completedWords: 0,
        lastStudied: DateTime.now(),
        isCompleted: false,
        // Keep completion count to track how many times user has completed this block
      );

      await _localDataSource.saveBlockProgress(resetProgress);

      AppLogger.info(
        'Reset block progress for $blockId (completion count preserved: ${resetProgress.completionCount})',
        'VocabRepository',
      );
    }
  }

  String _normalizeLevel(String level) {
    return level.toUpperCase();
  }

  bool _isAllLevel(String? level) {
    return level == null || level.toUpperCase() == 'ALL';
  }

  bool _isAllWordType(String? wordType) {
    return wordType == null || wordType.toLowerCase() == 'all';
  }

  bool _hasCategoryMetadata(List<VocabularyItemModel> vocabulary) {
    return vocabulary.every((item) => item.categoryId != null);
  }

  List<VocabularyItemModel> _filterVocabulary(
    List<VocabularyItemModel> vocabulary, {
    String? wordType,
    List<int> wordIds = const [],
  }) {
    var filteredVocabulary = vocabulary;

    if (wordIds.isNotEmpty) {
      final allowedIds = wordIds.toSet();
      filteredVocabulary = filteredVocabulary
          .where((item) => allowedIds.contains(item.id))
          .toList();
    }

    if (_isAllWordType(wordType)) {
      return filteredVocabulary;
    }

    final normalizedWordType = wordType!.toLowerCase();
    return filteredVocabulary
        .where((item) => item.partOfSpeech.toLowerCase() == normalizedWordType)
        .toList();
  }

  List<VocabularyItemModel> _sampleQuizVocabulary(
    Iterable<VocabularyItemModel> vocabulary,
    int limit,
  ) {
    if (limit <= 0) return [];

    final random = Random();
    final selectedItems = <VocabularyItemModel>[];
    var validItemCount = 0;

    for (final item in vocabulary) {
      if (item.quizzes == null) continue;

      validItemCount++;
      if (selectedItems.length < limit) {
        selectedItems.add(item);
        continue;
      }

      final replacementIndex = random.nextInt(validItemCount);
      if (replacementIndex < selectedItems.length) {
        selectedItems[replacementIndex] = item;
      }
    }

    selectedItems.shuffle(random);
    return selectedItems;
  }
}
