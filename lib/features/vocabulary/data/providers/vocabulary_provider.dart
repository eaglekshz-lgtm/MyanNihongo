import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/logger.dart';
import '../repositories/vocabulary_repository.dart';
import '../repositories/impl/vocabulary_repository_impl.dart';
import '../models/vocabulary_item_model.dart';
import '../models/user_progress_model.dart';
import '../models/block_progress_model.dart';
import '../models/vocabulary_filter.dart';
import '../models/system_update_model.dart';
import '../datasources/vocabulary_local_datasource.dart';
import '../datasources/vocabulary_remote_datasource.dart';
import '../datasources/system_update_datasource.dart';

// ============================================================================
// Data Source Providers
// ============================================================================

/// Provider for vocabulary box
final vocabularyBoxProvider = Provider<LazyBox<VocabularyItemModel>>((ref) {
  return Hive.lazyBox<VocabularyItemModel>(AppConstants.vocabularyBoxName);
});

/// Provider for user progress box
final userProgressBoxProvider = Provider<Box<UserProgressModel>>((ref) {
  return Hive.box<UserProgressModel>(AppConstants.userProgressBoxName);
});

/// Provider for block progress box
final blockProgressBoxProvider = Provider<Box<BlockProgressModel>>((ref) {
  return Hive.box<BlockProgressModel>(AppConstants.blockProgressBoxName);
});

/// Stream provider to watch user progress box changes reactively
final userProgressWatchProvider = StreamProvider<void>((ref) {
  final box = ref.watch(userProgressBoxProvider);
  return box.watch();
});

/// Stream provider to watch block progress box changes reactively
final blockProgressWatchProvider = StreamProvider<void>((ref) {
  final box = ref.watch(blockProgressBoxProvider);
  return box.watch();
});

/// Provider for app preferences box
final appPreferencesBoxProvider = Provider<Box<dynamic>>((ref) {
  return Hive.box<dynamic>(AppConstants.appPreferencesBoxName);
});

/// Provider for vocabulary local data source
/// Note: Using ref.read for box providers since they don't change after initialization
final vocabularyLocalDataSourceProvider = Provider<VocabularyLocalDataSource>((
  ref,
) {
  final vocabularyBox = ref.read(vocabularyBoxProvider);
  final progressBox = ref.read(userProgressBoxProvider);
  final blockProgressBox = ref.read(blockProgressBoxProvider);
  final appPreferencesBox = ref.read(appPreferencesBoxProvider);
  return VocabularyLocalDataSource(
    vocabularyBox,
    progressBox,
    blockProgressBox,
    appPreferencesBox,
  );
});

/// Provider for vocabulary remote data source
final vocabularyRemoteDataSourceProvider = Provider<VocabularyRemoteDataSource>(
  (ref) {
    final supabase = SupabaseConfig.isConfigured
        ? Supabase.instance.client
        : null;
    return VocabularyRemoteDataSource(supabase);
  },
);

/// Provider for system update box
final systemUpdateBoxProvider = Provider<Box<SystemUpdateModel>>((ref) {
  return Hive.box<SystemUpdateModel>(AppConstants.systemUpdateBoxName);
});

/// Provider for system update data source
final systemUpdateDataSourceProvider = Provider<SystemUpdateDataSource?>((ref) {
  if (!SupabaseConfig.isConfigured) {
    return null;
  }

  final supabase = Supabase.instance.client;
  final box = ref.read(systemUpdateBoxProvider);
  return SystemUpdateDataSource(supabase, box);
});

// ============================================================================
// Repository Provider
// ============================================================================

/// Provider for vocabulary repository
/// This is the main provider that should be used by the presentation layer
final vocabularyRepositoryProvider = Provider<VocabularyRepository>((ref) {
  final localDataSource = ref.read(vocabularyLocalDataSourceProvider);
  final remoteDataSource = ref.read(vocabularyRemoteDataSourceProvider);
  final systemUpdateDataSource = ref.read(systemUpdateDataSourceProvider);

  return VocabularyRepositoryImpl(
    localDataSource: localDataSource,
    remoteDataSource: remoteDataSource,
    systemUpdateDataSource: systemUpdateDataSource,
  );
});

// ============================================================================
// Vocabulary Sync Provider
// ============================================================================

enum VocabularySyncPhase { idle, syncing, success, cacheFallback, error }

class VocabularySyncState {
  const VocabularySyncState({
    required this.phase,
    this.result,
    this.error,
    this.stackTrace,
  });

  const VocabularySyncState.idle()
    : phase = VocabularySyncPhase.idle,
      result = null,
      error = null,
      stackTrace = null;

  final VocabularySyncPhase phase;
  final VocabularySyncResult? result;
  final Object? error;
  final StackTrace? stackTrace;

  bool get isSyncing => phase == VocabularySyncPhase.syncing;
}

final vocabularySyncControllerProvider =
    StateNotifierProvider<VocabularySyncController, VocabularySyncState>((ref) {
      return VocabularySyncController(ref);
    });

class VocabularySyncController extends StateNotifier<VocabularySyncState> {
  VocabularySyncController(this._ref) : super(const VocabularySyncState.idle());

  final Ref _ref;

  Future<void> syncIfNeeded({bool force = false}) async {
    if (state.isSyncing) return;

    state = VocabularySyncState(
      phase: VocabularySyncPhase.syncing,
      result: state.result,
    );

    try {
      final result = await _ref
          .read(vocabularyRepositoryProvider)
          .syncVocabularyIfNeeded(force: force);

      if (result.didUpdate) {
        _ref.invalidate(vocabularyByLevelProvider);
        _ref.invalidate(vocabularyRangeProvider);
        _ref.invalidate(prefetchVocabularyRangeProvider);
        _ref.invalidate(prefetchVocabularyProvider);
        _ref.invalidate(vocabularyByLevelAndTypeProvider);
        _ref.invalidate(vocabularyCountByLevelProvider);
        _ref.invalidate(allVocabularyProvider);
      }

      state = VocabularySyncState(
        phase: result.hasBlockingFailures
            ? VocabularySyncPhase.error
            : result.usedCacheFallback
            ? VocabularySyncPhase.cacheFallback
            : VocabularySyncPhase.success,
        result: result,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Vocabulary sync failed',
        tag: 'VocabularySync',
        error: error,
        stackTrace: stackTrace,
      );
      state = VocabularySyncState(
        phase: VocabularySyncPhase.error,
        result: state.result,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

// ============================================================================
// Vocabulary Data Providers
// ============================================================================

class VocabularyRangeRequest {
  VocabularyRangeRequest({
    required this.level,
    required this.offset,
    required this.limit,
    this.wordType,
    List<int> wordIds = const [],
    List<int> categoryIds = const [],
  }) : wordIds = List.unmodifiable(wordIds),
       categoryIds = List.unmodifiable(categoryIds);

  final String level;
  final int offset;
  final int limit;
  final String? wordType;
  final List<int> wordIds;
  final List<int> categoryIds;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VocabularyRangeRequest &&
        other.level == level &&
        other.offset == offset &&
        other.limit == limit &&
        other.wordType == wordType &&
        _intListsEqual(other.wordIds, wordIds) &&
        _intListsEqual(other.categoryIds, categoryIds);
  }

  @override
  int get hashCode => Object.hash(
    level,
    offset,
    limit,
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

/// Provider for getting vocabulary by level with API fallback to local file
/// Uses autoDispose to prevent memory leaks when navigating away
final vocabularyByLevelProvider = FutureProvider.family
    .autoDispose<List<VocabularyItemModel>, String>((ref, level) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return repository.getVocabularyByLevel(level);
    });

/// Provider for getting only one vocabulary range.
/// This is the preferred provider for learning batches because it avoids
/// loading an entire JLPT level into widget state.
final vocabularyRangeProvider = FutureProvider.family
    .autoDispose<List<VocabularyItemModel>, VocabularyRangeRequest>((
      ref,
      request,
    ) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return repository.getVocabularyByLevelWithRange(
        request.level,
        request.offset,
        request.limit,
        wordType: request.wordType,
        wordIds: request.wordIds,
        categoryIds: request.categoryIds,
      );
    });

/// Provider for prefetching one vocabulary range in the background.
final prefetchVocabularyRangeProvider = FutureProvider.family
    .autoDispose<bool, VocabularyRangeRequest>((ref, request) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      await repository.getVocabularyByLevelWithRange(
        request.level,
        request.offset,
        request.limit,
        wordType: request.wordType,
        wordIds: request.wordIds,
        categoryIds: request.categoryIds,
      );
      return true;
    });

/// Provider for prefetching vocabulary by level
/// Use this to preload vocabulary data in background before user needs it
/// Returns true when prefetch is complete, false if already cached
final prefetchVocabularyProvider = FutureProvider.family.autoDispose<bool, String>((
  ref,
  level,
) async {
  final repository = ref.read(vocabularyRepositoryProvider);

  // Prefetch the vocabulary
  AppLogger.info(
    'Prefetch: Loading first vocabulary batch for $level...',
    'PrefetchProvider',
  );
  final stopwatch = Stopwatch()..start();

  await repository.getVocabularyByLevelWithRange(
    level,
    0,
    AppConstants.defaultVocabularyBatchSize,
  );

  stopwatch.stop();
  AppLogger.info(
    'Prefetch: First vocabulary batch for $level loaded in ${stopwatch.elapsedMilliseconds}ms',
    'PrefetchProvider',
  );
  return true;
});

/// Provider for getting vocabulary by level and word type
/// Uses autoDispose to clean up when widget is disposed
final vocabularyByLevelAndTypeProvider = FutureProvider.family
    .autoDispose<List<VocabularyItemModel>, VocabularyFilter>((
      ref,
      filter,
    ) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return repository.getVocabularyByLevelAndType(filter);
    });

/// Provider for getting vocabulary count by level
/// More efficient than fetching all data when you only need the count
/// Uses autoDispose to clean up when widget is disposed
final vocabularyCountByLevelProvider = FutureProvider.family
    .autoDispose<int, String>((ref, level) async {
      ref.keepAlive();
      final repository = ref.read(vocabularyRepositoryProvider);
      return repository.getVocabularyCountByLevel(level);
    });

/// Synchronous count from the stored Hive-backed level index, when available.
/// This is intentionally best-effort and never repairs/rebuilds indexes.
final storedVocabularyCountByLevelProvider = Provider.family
    .autoDispose<int?, String>((ref, level) {
      final localDataSource = ref.read(vocabularyLocalDataSourceProvider);
      return localDataSource.getStoredVocabularyCountByLevel(level);
    });

/// Provider for getting all vocabulary items
/// Returns all cached vocabulary items without filtering by level
/// Does not automatically load any data - returns empty list if cache is empty
final allVocabularyProvider =
    FutureProvider.autoDispose<List<VocabularyItemModel>>((ref) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return await repository.getAllVocabulary();
    });

// ============================================================================
// User Progress Providers
// ============================================================================

/// Provider for user progress
/// Uses autoDispose since progress data can change frequently
final userProgressProvider = FutureProvider.family
    .autoDispose<UserProgressModel?, String>((ref, vocabularyId) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return await repository.getUserProgress(vocabularyId);
    });

/// Provider for all user progress
/// ✅ FIXED: Added autoDispose for memory efficiency
final allUserProgressProvider =
    FutureProvider.autoDispose<List<UserProgressModel>>((ref) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return await repository.getAllUserProgress();
    });

// ============================================================================
// Block Progress Providers
// ============================================================================

/// Provider for block progress by level and type
/// Uses autoDispose to clean up when navigating away from block selection
final blockProgressProvider = FutureProvider.family
    .autoDispose<List<BlockProgressModel>, ({String level, String? wordType})>((
      ref,
      params,
    ) async {
      ref.watch(blockProgressWatchProvider);
      final repository = ref.read(vocabularyRepositoryProvider);
      return await repository.getBlockProgressByLevelAndType(
        params.level,
        params.wordType,
      );
    });

/// Provider for single block progress
/// Uses autoDispose for memory efficiency
final singleBlockProgressProvider = FutureProvider.family
    .autoDispose<BlockProgressModel?, String>((ref, blockId) async {
      final repository = ref.read(vocabularyRepositoryProvider);
      return await repository.getBlockProgress(blockId);
    });
