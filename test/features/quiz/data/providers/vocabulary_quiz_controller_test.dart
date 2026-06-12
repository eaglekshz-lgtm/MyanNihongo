import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myan_nihongo/features/quiz/data/providers/quiz_providers.dart';
import 'package:myan_nihongo/features/quiz/data/providers/vocabulary_quiz_controller.dart';
import 'package:myan_nihongo/features/vocabulary/data/models/block_progress_model.dart';
import 'package:myan_nihongo/features/vocabulary/data/models/srs_progress_model.dart';
import 'package:myan_nihongo/features/vocabulary/data/models/user_progress_model.dart';
import 'package:myan_nihongo/features/vocabulary/data/models/vocabulary_filter.dart';
import 'package:myan_nihongo/features/vocabulary/data/models/vocabulary_item_model.dart';
import 'package:myan_nihongo/features/vocabulary/data/providers/srs_progress_provider.dart';
import 'package:myan_nihongo/features/vocabulary/data/providers/vocabulary_provider.dart';
import 'package:myan_nihongo/features/vocabulary/data/repositories/srs_progress_repository.dart';
import 'package:myan_nihongo/features/vocabulary/data/repositories/vocabulary_repository.dart';
import 'package:myan_nihongo/features/vocabulary/domain/services/srs_scheduler.dart';

const config = VocabularyQuizConfig(
  level: 'N5',
  numberOfQuestions: 2,
  showBurmeseMeaning: false,
  quizType: kKanjiToHiraganaQuizType,
);

const rangedConfig = VocabularyQuizConfig(
  level: 'N5',
  numberOfQuestions: 2,
  showBurmeseMeaning: false,
  quizType: kKanjiToHiraganaQuizType,
  startIndex: 20,
  batchSize: 2,
);

void main() {
  group('VocabularyQuizController', () {
    test('loads valid questions and toggles meaning language', () async {
      final container = _createContainer(vocabulary: _vocabularyItems());
      addTearDown(container.dispose);

      final state = await _readLoaded(container);

      expect(state.questions, hasLength(2));
      expect(state.showBurmeseMeaning, isFalse);

      container
          .read(vocabularyQuizControllerProvider(config).notifier)
          .toggleMeaningLanguage();

      final updated = container
          .read(vocabularyQuizControllerProvider(config))
          .value!;

      expect(updated.showBurmeseMeaning, isTrue);
    });

    test('loads set-scoped quiz questions from the vocabulary range', () async {
      final rangeVocabulary = [
        _vocabularyItem(
          id: 3,
          word: '友達',
          reading: 'ともだち',
          correctAnswer: 'ともだち',
        ),
        _vocabularyItem(id: 4, word: '本', reading: 'ほん', correctAnswer: 'ほん'),
      ];
      final container = _createContainer(
        vocabulary: const [],
        rangeVocabulary: rangeVocabulary,
        targetConfig: rangedConfig,
      );
      addTearDown(container.dispose);

      final state = await _readLoaded(container, rangedConfig);

      expect(state.questions, hasLength(2));
      expect(
        state.questions.map((question) => question.item.id),
        unorderedEquals([3, 4]),
      );
    });

    test('selectAnswer scores once and saves progress plus easy SRS', () async {
      final repository = _FakeVocabularyRepository();
      final srsRepository = _FakeSrsProgressRepository();
      final container = _createContainer(
        vocabulary: _vocabularyItems(),
        repository: repository,
        srsRepository: srsRepository,
      );
      addTearDown(container.dispose);

      final notifier = container.read(
        vocabularyQuizControllerProvider(config).notifier,
      );
      final loaded = await _readLoaded(container);
      final answer = loaded.currentQuestion!.correctAnswer;

      final isCorrect = await notifier.selectAnswer(answer);
      await notifier.selectAnswer('wrong');

      final state = container
          .read(vocabularyQuizControllerProvider(config))
          .value!;

      expect(isCorrect, isTrue);
      expect(state.hasAnswered, isTrue);
      expect(state.correctAnswers, 1);
      expect(state.wrongAnswers, 0);
      expect(repository.updatedVocabularyIds, [
        state.currentQuestion!.item.id.toString(),
      ]);
      expect(srsRepository.reviews, hasLength(1));
      expect(
        srsRepository.reviews.single.vocabularyId,
        state.currentQuestion!.item.id.toString(),
      );
      expect(srsRepository.reviews.single.rating, SrsRating.easy);
      expect(srsRepository.reviews.single.level, 'N5');
      expect(srsRepository.reviews.single.wordType, 'noun');
    });

    test('wrong answer saves hard SRS review', () async {
      final repository = _FakeVocabularyRepository();
      final srsRepository = _FakeSrsProgressRepository();
      final container = _createContainer(
        vocabulary: _vocabularyItems(),
        repository: repository,
        srsRepository: srsRepository,
      );
      addTearDown(container.dispose);

      final notifier = container.read(
        vocabularyQuizControllerProvider(config).notifier,
      );
      final loaded = await _readLoaded(container);
      final itemId = loaded.currentQuestion!.item.id.toString();

      final isCorrect = await notifier.selectAnswer('__wrong__');

      final state = container
          .read(vocabularyQuizControllerProvider(config))
          .value!;

      expect(isCorrect, isFalse);
      expect(state.correctAnswers, 0);
      expect(state.wrongAnswers, 1);
      expect(repository.updatedVocabularyIds, [itemId]);
      expect(srsRepository.reviews, hasLength(1));
      expect(srsRepository.reviews.single.vocabularyId, itemId);
      expect(srsRepository.reviews.single.rating, SrsRating.hard);
    });

    test('goToNextQuestion advances and reports completion', () async {
      final container = _createContainer(
        vocabulary: [_vocabularyItems().first],
      );
      addTearDown(container.dispose);

      final notifier = container.read(
        vocabularyQuizControllerProvider(config).notifier,
      );
      final loaded = await _readLoaded(container);

      await notifier.selectAnswer(loaded.currentQuestion!.correctAnswer);
      final isCompleted = notifier.goToNextQuestion();

      final state = container
          .read(vocabularyQuizControllerProvider(config))
          .value!;

      expect(isCompleted, isTrue);
      expect(state.isCompleted, isTrue);
      expect(state.selectedAnswer, isNull);
    });
  });
}

Future<VocabularyQuizState> _readLoaded(
  ProviderContainer container, [
  VocabularyQuizConfig targetConfig = config,
]) async {
  final provider = vocabularyQuizControllerProvider(targetConfig);
  final current = container.read(provider);
  if (current.hasValue) return current.value!;

  final completer = Completer<VocabularyQuizState>();
  final subscription = container.listen<AsyncValue<VocabularyQuizState>>(
    provider,
    (_, next) {
      if (next.hasValue && !completer.isCompleted) {
        completer.complete(next.value!);
      } else if (next.hasError && !completer.isCompleted) {
        completer.completeError(next.error!, next.stackTrace);
      }
    },
    fireImmediately: true,
  );

  try {
    return await completer.future;
  } finally {
    subscription.close();
  }
}

ProviderContainer _createContainer({
  required List<VocabularyItemModel> vocabulary,
  List<VocabularyItemModel>? rangeVocabulary,
  VocabularyQuizConfig targetConfig = config,
  _FakeVocabularyRepository? repository,
  _FakeSrsProgressRepository? srsRepository,
}) {
  final overrides = [
    vocabularyRepositoryProvider.overrideWithValue(
      repository ?? _FakeVocabularyRepository(),
    ),
    srsProgressRepositoryProvider.overrideWithValue(
      srsRepository ?? _FakeSrsProgressRepository(),
    ),
  ];

  if (targetConfig.hasRange) {
    overrides.add(
      vocabularyRangeProvider((
        level: targetConfig.level,
        offset: targetConfig.startIndex!,
        limit: targetConfig.batchSize!,
      )).overrideWith((ref) async => rangeVocabulary ?? vocabulary),
    );
  } else {
    overrides.add(
      quizVocabularyProvider((
        level: targetConfig.level,
        limit: targetConfig.numberOfQuestions * 3,
      )).overrideWith((ref) async => vocabulary),
    );
  }

  return ProviderContainer(overrides: overrides);
}

List<VocabularyItemModel> _vocabularyItems() {
  return [
    _vocabularyItem(id: 1, word: '学校', reading: 'がっこう', correctAnswer: 'がっこう'),
    _vocabularyItem(id: 2, word: '先生', reading: 'せんせい', correctAnswer: 'せんせい'),
  ];
}

VocabularyItemModel _vocabularyItem({
  required int id,
  required String word,
  required String reading,
  required String correctAnswer,
}) {
  return VocabularyItemModel(
    id: id,
    word: word,
    reading: reading,
    partOfSpeech: 'noun',
    translations: const TranslationModel(
      english: 'English meaning',
      burmese: 'Burmese meaning',
    ),
    exampleSentences: const [],
    quizzes: QuizDataModel(
      kanjiToHiragana: QuizQuestionModel(
        question: word,
        options: {
          correctAnswer: true,
          'wrong 1': false,
          'wrong 2': false,
          'wrong 3': false,
        },
      ),
    ),
    tag: 'N5',
  );
}

class _FakeVocabularyRepository implements VocabularyRepository {
  final updatedVocabularyIds = <String>[];

  @override
  Future<VocabularySyncResult> syncVocabularyIfNeeded({
    bool force = false,
  }) async => const VocabularySyncResult(
    updatedLevels: [],
    skippedLevels: [],
    cacheFallbackLevels: [],
    failedLevels: [],
  );

  @override
  Future<UserProgressModel> updateUserProgress(
    String vocabularyId,
    bool isCorrect,
  ) async {
    updatedVocabularyIds.add(vocabularyId);
    return UserProgressModel(
      vocabularyId: vocabularyId,
      timesViewed: 1,
      timesAnsweredCorrectly: isCorrect ? 1 : 0,
      timesAnsweredIncorrectly: isCorrect ? 0 : 1,
      lastReviewed: DateTime(2026),
      isMastered: false,
    );
  }

  @override
  Future<List<VocabularyItemModel>> getVocabularyByLevelAndType(
    VocabularyFilter filter,
  ) async => throw UnimplementedError();

  @override
  Future<List<VocabularyItemModel>> getVocabularyByLevel(String level) async =>
      throw UnimplementedError();

  @override
  Future<int> getVocabularyCountByLevel(String level) async =>
      throw UnimplementedError();

  @override
  Future<int> getQuizVocabularyCountByLevel(String? level) async =>
      throw UnimplementedError();

  @override
  Future<List<VocabularyItemModel>> getQuizVocabularyByLevel(
    String? level, {
    required int limit,
  }) async => throw UnimplementedError();

  @override
  Future<List<VocabularyItemModel>> getVocabularyByLevelWithRange(
    String level,
    int offset,
    int limit,
  ) async => throw UnimplementedError();

  @override
  Future<List<VocabularyItemModel>> getAllVocabulary() async =>
      throw UnimplementedError();

  @override
  Future<void> saveVocabulary(List<VocabularyItemModel> vocabulary) async =>
      throw UnimplementedError();

  @override
  Future<UserProgressModel?> getUserProgress(String vocabularyId) async =>
      throw UnimplementedError();

  @override
  Future<List<UserProgressModel>> getAllUserProgress() async =>
      throw UnimplementedError();

  @override
  Future<void> saveUserProgress(UserProgressModel progress) async =>
      throw UnimplementedError();

  @override
  Future<List<BlockProgressModel>> getBlockProgressByLevelAndType(
    String level,
    String? wordType,
  ) async => throw UnimplementedError();

  @override
  Future<BlockProgressModel?> getBlockProgress(String blockId) async =>
      throw UnimplementedError();

  @override
  Future<void> saveBlockProgress(BlockProgressModel progress) async =>
      throw UnimplementedError();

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
    int hardCount = 0,
    int easyCount = 0,
  }) async => throw UnimplementedError();

  @override
  Future<void> resetBlockProgress(String blockId) async =>
      throw UnimplementedError();
}

class _SrsReview {
  const _SrsReview({
    required this.vocabularyId,
    required this.rating,
    required this.level,
    required this.wordType,
  });

  final String vocabularyId;
  final SrsRating rating;
  final String? level;
  final String? wordType;
}

class _FakeSrsProgressRepository implements SrsProgressRepository {
  final reviews = <_SrsReview>[];

  @override
  Future<SrsProgressModel?> getProgress(String vocabularyId) async => null;

  @override
  Future<List<SrsProgressModel>> getAllProgress() async => const [];

  @override
  Future<Map<String, SrsProgressModel>> getProgressMap() async => const {};

  @override
  Future<List<SrsProgressModel>> getDueProgress(DateTime now) async => const [];

  @override
  Future<int> getDueCount(DateTime now) async => 0;

  @override
  Future<SrsProgressModel> recordReview({
    required String vocabularyId,
    required SrsRating rating,
    String? level,
    String? wordType,
    DateTime? now,
  }) async {
    reviews.add(
      _SrsReview(
        vocabularyId: vocabularyId,
        rating: rating,
        level: level,
        wordType: wordType,
      ),
    );

    return SrsProgressModel.newWord(
      vocabularyId: vocabularyId,
      level: level,
      wordType: wordType,
      now: now,
    );
  }
}
