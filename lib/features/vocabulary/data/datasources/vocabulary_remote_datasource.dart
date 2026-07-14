import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/logger.dart';
import '../models/vocabulary_filter.dart';
import '../models/vocabulary_item_model.dart';

const int _supabasePageSize = 1000;
const String _categoryJoinSelect = '''
category_id,
rank,
categories(id, code, name, tier),
japanese_words!inner(*)
''';

/// Remote data source for vocabulary items using Supabase
class VocabularyRemoteDataSource {
  final SupabaseClient? _supabase;

  VocabularyRemoteDataSource(this._supabase);

  SupabaseClient get _client {
    final client = _supabase;
    if (client == null) {
      throw const ServerException(message: 'Supabase is not configured');
    }
    return client;
  }

  List<VocabularyItemModel> _parseVocabularyResponse(Object response) {
    return (response as List)
        .map(
          (json) => VocabularyItemModel.fromJson(json as Map<String, dynamic>),
        )
        .toList();
  }

  bool _isAllWordType(String? wordType) {
    return wordType == null || wordType.toLowerCase() == 'all';
  }

  List<int> _normalizeIds(Iterable<int> ids) {
    final normalized = ids.where((id) => id > 0).toSet().toList()..sort();
    return normalized;
  }

  Future<List<VocabularyItemModel>> _getVocabularyByCategoryJoin(
    VocabularyFilter filter, {
    int? offset,
    int? limit,
  }) async {
    final normalizedLevel = filter.level.toUpperCase();
    final normalizedCategoryIds = _normalizeIds(filter.categoryIds);
    final normalizedWordIds = _normalizeIds(filter.wordIds);
    final targetCount = limit == null ? null : (offset ?? 0) + limit;
    final itemsById = <int, VocabularyItemModel>{};
    var queryOffset = 0;

    while (true) {
      var query = _client
          .from('word_categories')
          .select(_categoryJoinSelect)
          .eq('japanese_words.tag', normalizedLevel);

      if (!_isAllWordType(filter.wordType)) {
        query = query.eq('japanese_words.part_of_speech', filter.wordType!);
      }

      if (normalizedCategoryIds.isNotEmpty) {
        query = query.inFilter('category_id', normalizedCategoryIds);
      }

      if (normalizedWordIds.isNotEmpty) {
        query = query.inFilter('word_id', normalizedWordIds);
      }

      final response = await query
          .order('category_id', ascending: true)
          .order('rank', ascending: true)
          .range(queryOffset, queryOffset + _supabasePageSize - 1);

      for (final row in response) {
        final item = VocabularyItemModel.fromCategoryJoinJson(row);
        itemsById.putIfAbsent(item.id, () => item);
      }

      if (response.length < _supabasePageSize ||
          (targetCount != null && itemsById.length >= targetCount)) {
        break;
      }

      queryOffset += _supabasePageSize;
    }

    final items = itemsById.values.toList(growable: false);
    if (limit == null) return items;

    final safeOffset = offset == null || offset < 0 ? 0 : offset;
    return items.skip(safeOffset).take(limit).toList(growable: false);
  }

  Future<List<VocabularyItemModel>> getVocabularyByFilter(
    VocabularyFilter filter,
  ) async {
    try {
      final normalizedLevel = filter.level.toUpperCase();
      AppLogger.info(
        'Fetching vocabulary for $normalizedLevel with '
            '${filter.wordIds.length} word ids and '
            '${filter.categoryIds.length} category ids',
        'VocabularyRemoteDataSource',
      );

      final vocabulary = await _getVocabularyByCategoryJoin(
        VocabularyFilter(
          level: normalizedLevel,
          wordType: filter.wordType,
          wordIds: filter.wordIds,
          categoryIds: filter.categoryIds,
        ),
      );

      AppLogger.data(
        'Retrieved ${vocabulary.length} filtered vocabulary items for $normalizedLevel',
        operation: 'READ',
      );

      return vocabulary;
    } on ServerException {
      rethrow;
    } on PostgrestException catch (e) {
      AppLogger.error(
        'Supabase error fetching filtered vocabulary: ${e.message}',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw ServerException(
        message: 'Failed to load filtered vocabulary: ${e.message}',
        statusCode: int.tryParse(e.code ?? '500'),
      );
    } catch (e) {
      AppLogger.error(
        'Error parsing filtered vocabulary data: $e',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw DataException(
        message: 'Failed to parse filtered vocabulary data: $e',
      );
    }
  }

  Future<List<VocabularyItemModel>> getVocabularyByFilterWithRange(
    VocabularyFilter filter,
    int offset,
    int limit,
  ) async {
    if (limit <= 0) return const [];

    try {
      final safeOffset = offset < 0 ? 0 : offset;
      return _getVocabularyByCategoryJoin(
        filter,
        offset: safeOffset,
        limit: limit,
      );
    } on ServerException {
      rethrow;
    } on PostgrestException catch (e) {
      AppLogger.error(
        'Supabase error fetching filtered vocabulary range: ${e.message}',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw ServerException(
        message: 'Failed to load filtered vocabulary range: ${e.message}',
        statusCode: int.tryParse(e.code ?? '500'),
      );
    } catch (e) {
      AppLogger.error(
        'Error parsing filtered vocabulary range data: $e',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw DataException(
        message: 'Failed to parse filtered vocabulary range data: $e',
      );
    }
  }

  /// Fetch vocabulary items by JLPT level from Supabase.
  /// Uses word_categories as the base table so rows are ordered by category.
  Future<List<VocabularyItemModel>> getVocabularyByLevel(String level) async {
    try {
      AppLogger.info(
        'Fetching vocabulary for level: $level from Supabase',
        'VocabularyRemoteDataSource',
      );

      final vocabulary = await _getVocabularyByCategoryJoin(
        VocabularyFilter(level: level, wordType: 'all'),
      );

      AppLogger.data(
        'Retrieved ${vocabulary.length} vocabulary items for level $level',
        operation: 'READ',
      );

      return vocabulary;
    } on ServerException {
      rethrow;
    } on PostgrestException catch (e) {
      AppLogger.error(
        'Supabase error fetching vocabulary: ${e.message}',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw ServerException(
        message: 'Failed to load vocabulary: ${e.message}',
        statusCode: int.tryParse(e.code ?? '500'),
      );
    } catch (e) {
      AppLogger.error(
        'Error parsing vocabulary data: $e',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw DataException(message: 'Failed to parse vocabulary data: $e');
    }
  }

  /// Fetch all vocabulary items from Supabase
  Future<List<VocabularyItemModel>> getAllVocabulary() async {
    try {
      AppLogger.info(
        'Fetching all vocabulary from Supabase',
        'VocabularyRemoteDataSource',
      );

      final vocabulary = <VocabularyItemModel>[];
      var offset = 0;

      while (true) {
        final response = await _client
            .from('japanese_words')
            .select()
            .order('id', ascending: true)
            .range(offset, offset + _supabasePageSize - 1);

        final page = _parseVocabularyResponse(response);
        vocabulary.addAll(page);

        if (page.length < _supabasePageSize) {
          break;
        }

        offset += _supabasePageSize;
      }

      AppLogger.data(
        'Retrieved ${vocabulary.length} total vocabulary items',
        operation: 'READ',
      );

      return vocabulary;
    } on ServerException {
      rethrow;
    } on PostgrestException catch (e) {
      AppLogger.error(
        'Supabase error fetching all vocabulary: ${e.message}',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw ServerException(
        message: 'Failed to load vocabulary: ${e.message}',
        statusCode: int.tryParse(e.code ?? '500'),
      );
    } catch (e) {
      AppLogger.error(
        'Error parsing vocabulary data: $e',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw DataException(message: 'Failed to parse vocabulary data: $e');
    }
  }

  /// Get the count of vocabulary items by JLPT level from Supabase
  /// This is more efficient than fetching all data when you only need the count
  Future<int> getVocabularyCountByLevel(String level) async {
    try {
      AppLogger.info(
        'Fetching vocabulary count for level: $level from Supabase',
        'VocabularyRemoteDataSource',
      );

      final count = await _client
          .from('japanese_words')
          .count(CountOption.exact)
          .eq('tag', level);

      AppLogger.data(
        'Vocabulary count for level $level: $count',
        operation: 'READ',
      );

      return count;
    } on ServerException {
      rethrow;
    } on PostgrestException catch (e) {
      AppLogger.error(
        'Supabase error fetching vocabulary count: ${e.message}',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw ServerException(
        message: 'Failed to get vocabulary count: ${e.message}',
        statusCode: int.tryParse(e.code ?? '500'),
      );
    } catch (e) {
      AppLogger.error(
        'Error getting vocabulary count: $e',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw DataException(message: 'Failed to get vocabulary count: $e');
    }
  }

  /// Fetch vocabulary items by JLPT level with range (offset and limit)
  /// This allows lazy loading of vocabulary data
  Future<List<VocabularyItemModel>> getVocabularyByLevelWithRange(
    String level,
    int offset,
    int limit,
  ) async {
    try {
      AppLogger.info(
        'Fetching vocabulary for level: $level (offset: $offset, limit: $limit)',
        'VocabularyRemoteDataSource',
      );

      final vocabulary = await _getVocabularyByCategoryJoin(
        VocabularyFilter(level: level, wordType: 'all'),
        offset: offset,
        limit: limit,
      );

      AppLogger.data(
        'Retrieved ${vocabulary.length} vocabulary items for level $level',
        operation: 'READ',
      );

      return vocabulary;
    } on ServerException {
      rethrow;
    } on PostgrestException catch (e) {
      AppLogger.error(
        'Supabase error fetching vocabulary range: ${e.message}',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw ServerException(
        message: 'Failed to load vocabulary: ${e.message}',
        statusCode: int.tryParse(e.code ?? '500'),
      );
    } catch (e) {
      AppLogger.error(
        'Error parsing vocabulary data: $e',
        tag: 'VocabularyRemoteDataSource',
        error: e,
      );
      throw DataException(message: 'Failed to parse vocabulary data: $e');
    }
  }
}
