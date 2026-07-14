import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../vocabulary/data/providers/vocabulary_provider.dart';

/// Sentinel value to distinguish between "not passed" and "explicitly null"
class _Undefined {
  const _Undefined();
}

const _undefined = _Undefined();

/// Quiz setup configuration state
class QuizSetupState extends Equatable {
  final JlptLevel? selectedLevel;
  final int numberOfQuestions;
  final bool showBurmeseMeaning;
  final QuizType quizType;

  const QuizSetupState({
    this.selectedLevel,
    required this.numberOfQuestions,
    this.showBurmeseMeaning = false,
    required this.quizType,
  });

  /// Initial state factory
  factory QuizSetupState.initial() {
    return const QuizSetupState(
      selectedLevel: JlptLevel.n5,
      numberOfQuestions: 10,
      showBurmeseMeaning: false,
      quizType: QuizType.kanjiToHiragana,
    );
  }

  /// Copy with method for immutable updates
  QuizSetupState copyWith({
    Object? selectedLevel = _undefined,
    int? numberOfQuestions,
    bool? showBurmeseMeaning,
    QuizType? quizType,
  }) {
    return QuizSetupState(
      selectedLevel: selectedLevel is _Undefined
          ? this.selectedLevel
          : selectedLevel as JlptLevel?,
      numberOfQuestions: numberOfQuestions ?? this.numberOfQuestions,
      showBurmeseMeaning: showBurmeseMeaning ?? this.showBurmeseMeaning,
      quizType: quizType ?? this.quizType,
    );
  }

  @override
  List<Object?> get props => [
    selectedLevel,
    numberOfQuestions,
    showBurmeseMeaning,
    quizType,
  ];
}

/// Quiz setup state notifier
class QuizSetupNotifier extends StateNotifier<QuizSetupState> {
  QuizSetupNotifier() : super(QuizSetupState.initial());

  static const int defaultQuestionCount = 10;

  /// Update selected JLPT level
  void setLevel(JlptLevel? level) {
    state = state.copyWith(selectedLevel: level);
  }

  /// Update number of questions
  void setNumberOfQuestions(int count) {
    state = state.copyWith(numberOfQuestions: count);
  }

  /// Restore the safe default count used when changing quiz levels.
  void resetQuestionCountToDefault() {
    state = state.copyWith(numberOfQuestions: defaultQuestionCount);
  }

  /// Update show Burmese meaning flag
  void setShowBurmeseMeaning(bool show) {
    state = state.copyWith(showBurmeseMeaning: show);
  }

  /// Update quiz type
  void setQuizType(QuizType type) {
    state = state.copyWith(quizType: type);
  }

  /// Adjust number of questions based on available vocabulary
  /// Returns true if adjustment was made
  bool adjustQuestionsForMaxAvailable(int maxQuestions) {
    if (maxQuestions == 0 && state.numberOfQuestions != defaultQuestionCount) {
      state = state.copyWith(numberOfQuestions: defaultQuestionCount);
      return true;
    } else if (maxQuestions > 0 && state.numberOfQuestions > maxQuestions) {
      state = state.copyWith(numberOfQuestions: maxQuestions);
      return true;
    }
    return false;
  }

  /// Reset to initial state
  void reset() {
    state = QuizSetupState.initial();
  }
}

/// Provider for quiz setup state
/// Using autoDispose to clean up when navigating away from setup page
final quizSetupProvider =
    StateNotifierProvider.autoDispose<QuizSetupNotifier, QuizSetupState>((ref) {
      return QuizSetupNotifier();
    });

/// Provider to fetch the available quiz count for the currently selected level.
///
/// Keep this level-scoped so opening the quiz setup page does not eagerly scan
/// every JLPT level before the first frame can render.
final quizAvailableCountProvider = FutureProvider.family
    .autoDispose<int, String?>((ref, level) async {
      ref.keepAlive();
      await Future<void>.delayed(Duration.zero);

      final repository = ref.read(vocabularyRepositoryProvider);
      return repository.getQuizVocabularyCountByLevel(level);
    });

/// Warm all setup counts after the page has rendered so level tabs can switch
/// using cached count providers instead of triggering fresh Hive reads.
final prefetchQuizAvailableCountsProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  await Future<void>.delayed(Duration.zero);

  final levels = <String?>[
    null,
    ...JlptLevel.values.map((level) => level.code),
  ];

  for (final level in levels) {
    try {
      await ref.read(quizAvailableCountProvider(level).future);
    } catch (_) {
      // Keep this warmup best-effort; the selected-level provider still owns
      // user-visible loading and error states.
    }
  }
});
