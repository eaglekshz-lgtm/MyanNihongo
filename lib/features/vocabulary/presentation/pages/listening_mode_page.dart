import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../../quiz/presentation/widgets/quiz_result_widgets.dart';
import '../../../quiz/presentation/widgets/vocabulary_quiz_widgets.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';

class ListeningModePage extends ConsumerStatefulWidget {
  const ListeningModePage({super.key});

  @override
  ConsumerState<ListeningModePage> createState() => _ListeningModePageState();
}

class _ListeningModePageState extends ConsumerState<ListeningModePage> {
  static const int _defaultQuestionCount = 10;
  static const int _optionCount = 4;

  final FlutterTts _tts = FlutterTts();
  final Random _random = Random();
  final List<_ListeningQuestion> _questions = [];
  final Set<String> _recordedVocabularyIds = {};

  String _level = 'N5';
  int _questionCount = _defaultQuestionCount;
  int? _availableWordCount;
  int _currentIndex = 0;
  int? _selectedAnswerIndex;
  Timer? _advanceTimer;
  Future<bool>? _ttsInitialization;
  String? _preparedQuestionsKey;
  String? _pendingQuestionsKey;
  bool _didExtractArgs = false;
  bool _isTtsReady = false;
  bool _isTtsPlaying = false;
  String? _ttsStatusMessage;
  int _correctAnswers = 0;

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didExtractArgs) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ListeningModeArgs) {
      _level = args.level;
      _questionCount = max(1, args.numberOfQuestions);
      _availableWordCount = args.availableWordCount;
    } else if (args is String) {
      _level = args;
    }
    _didExtractArgs = true;
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  Future<void> _initializeTts() async {
    _ttsInitialization ??= _configureTts();
    await _ttsInitialization;
  }

  Future<bool> _configureTts() async {
    try {
      _tts.setStartHandler(() {
        if (!mounted) return;
        setState(() {
          _isTtsPlaying = true;
          _ttsStatusMessage = null;
        });
      });
      _tts.setCompletionHandler(() {
        if (!mounted) return;
        setState(() => _isTtsPlaying = false);
      });
      _tts.setCancelHandler(() {
        if (!mounted) return;
        setState(() => _isTtsPlaying = false);
      });
      _tts.setErrorHandler((message) {
        AppLogger.warning('TTS playback error: $message', 'ListeningMode');
        if (!mounted) return;
        setState(() {
          _isTtsReady = false;
          _isTtsPlaying = false;
          _ttsStatusMessage = context.l10n.japaneseAudioUnavailable;
        });
      });

      await _setJapaneseLanguage();
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1);
      await _tts.setPitch(1);

      if (mounted) {
        setState(() {
          _isTtsReady = true;
          _ttsStatusMessage = null;
        });
      } else {
        _isTtsReady = true;
      }
      return true;
    } catch (e) {
      AppLogger.warning('TTS init error: $e', 'ListeningMode');
      if (mounted) {
        setState(() {
          _isTtsReady = false;
          _ttsStatusMessage = context.l10n.japaneseAudioUnavailable;
        });
      }
      return false;
    }
  }

  Future<void> _speakCurrentWord() async {
    if (_questions.isEmpty || _currentIndex >= _questions.length) return;

    try {
      final isReady =
          _isTtsReady || await (_ttsInitialization ??= _configureTts());
      if (!isReady) return;

      await _tts.stop();
      final result = await _tts.speak(_questions[_currentIndex].item.word);
      if (result != 1) {
        AppLogger.warning('TTS speak returned $result', 'ListeningMode');
        if (!mounted) return;
        setState(() {
          _isTtsPlaying = false;
          _ttsStatusMessage = context.l10n.couldNotPlayJapaneseAudio;
        });
      }
    } catch (e) {
      AppLogger.warning('TTS speak error: $e', 'ListeningMode');
      if (!mounted) return;
      setState(() {
        _isTtsPlaying = false;
        _ttsStatusMessage = context.l10n.couldNotPlayJapaneseAudio;
      });
    }
  }

  Future<void> _setJapaneseLanguage() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      await _tts.setLanguage('ja-JP');
      return;
    }

    final isJapaneseAvailable = await _tts.isLanguageAvailable('ja-JP');
    if (isJapaneseAvailable == true) {
      await _tts.setLanguage('ja-JP');
      return;
    }

    final isGenericJapaneseAvailable = await _tts.isLanguageAvailable('ja');
    if (isGenericJapaneseAvailable == true) {
      await _tts.setLanguage('ja');
      return;
    }

    throw StateError('Japanese Text-to-Speech voice is not installed.');
  }

  List<_ListeningQuestion> _buildQuestions(
    List<VocabularyItemModel> vocabulary,
  ) {
    final usableVocabulary =
        vocabulary
            .where(
              (item) =>
                  item.word.trim().isNotEmpty &&
                  _listeningMeaning(item).isNotEmpty,
            )
            .toList()
          ..shuffle(_random);

    final selectedItems = usableVocabulary
        .take(min(_questionCount, usableVocabulary.length))
        .toList();
    final questions = <_ListeningQuestion>[];

    for (final item in selectedItems) {
      final correctMeaning = _listeningMeaning(item);
      final distractors =
          usableVocabulary
              .where((candidate) => candidate.id != item.id)
              .map(_listeningMeaning)
              .where(
                (meaning) => meaning.isNotEmpty && meaning != correctMeaning,
              )
              .toSet()
              .toList()
            ..shuffle(_random);

      final choices = <String>[
        correctMeaning,
        ...distractors.take(_optionCount - 1),
      ];

      const fallbackChoices = [
        'နေ့စဉ်သုံး စကားစု',
        'ရိုသေသုံး စကားစု',
        'အသုံးများသော လုပ်ဆောင်ချက်',
        'ဖော်ပြချက် စကားလုံး',
        'အချိန် သို့မဟုတ် နေရာ',
      ];

      for (final fallback in fallbackChoices) {
        if (choices.length == _optionCount) break;
        if (!choices.contains(fallback)) {
          choices.add(fallback);
        }
      }

      choices.shuffle(_random);

      questions.add(
        _ListeningQuestion(
          item: item,
          choices: choices,
          correctIndex: choices.indexOf(correctMeaning),
        ),
      );
    }

    return questions;
  }

  void _scheduleQuestionPreparation(
    List<VocabularyItemModel> vocabulary,
    String questionsKey,
  ) {
    if (_preparedQuestionsKey == questionsKey ||
        _pendingQuestionsKey == questionsKey) {
      return;
    }

    _pendingQuestionsKey = questionsKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _preparedQuestionsKey == questionsKey) return;

      final questions = _buildQuestions(vocabulary);
      setState(() {
        _questions
          ..clear()
          ..addAll(questions);
        _recordedVocabularyIds.clear();
        _currentIndex = 0;
        _selectedAnswerIndex = null;
        _correctAnswers = 0;
        _preparedQuestionsKey = questionsKey;
        _pendingQuestionsKey = null;
      });
    });
  }

  String _questionsKey(List<VocabularyItemModel> vocabulary) {
    final ids = vocabulary.map((item) => item.id).join(',');
    return '$_level|$_questionCount|$ids';
  }

  String _listeningMeaning(VocabularyItemModel item) {
    final burmese = item.translations.burmese.trim();
    if (burmese.isNotEmpty) return burmese;
    return item.translations.english.trim();
  }

  void _handleChoice(int index) {
    if (_selectedAnswerIndex != null || _currentIndex >= _questions.length) {
      return;
    }

    final question = _questions[_currentIndex];
    final isCorrect = index == question.correctIndex;

    unawaited(_recordListeningOutcome(question, isCorrect: isCorrect));

    setState(() {
      _selectedAnswerIndex = index;
      if (isCorrect) _correctAnswers += 1;
    });
    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(seconds: 1), _goNext);
  }

  void _goNext() {
    if (!mounted) return;

    _advanceTimer?.cancel();
    setState(() {
      _selectedAnswerIndex = null;
      _currentIndex += 1;
    });
  }

  void _restart() {
    _advanceTimer?.cancel();
    setState(() {
      _questions.clear();
      _recordedVocabularyIds.clear();
      _preparedQuestionsKey = null;
      _pendingQuestionsKey = null;
      _currentIndex = 0;
      _selectedAnswerIndex = null;
      _correctAnswers = 0;
    });
  }

  Future<void> _recordListeningOutcome(
    _ListeningQuestion question, {
    required bool isCorrect,
  }) async {
    final vocabularyId = question.item.id.toString();
    if (!_recordedVocabularyIds.add(vocabularyId)) return;

    try {
      final repository = ref.read(vocabularyRepositoryProvider);
      await repository.updateUserProgress(vocabularyId, isCorrect);
      ref.invalidate(userProgressProvider(vocabularyId));
    } catch (e) {
      AppLogger.warning('Progress save error: $e', 'ListeningMode');
    }

    try {
      await ref.read(userStreakProvider.notifier).recordStudySession();
    } catch (e) {
      AppLogger.warning('Streak save error: $e', 'ListeningMode');
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableWordCount = _availableWordCount;
    if (availableWordCount == null) {
      final countAsync = ref.watch(vocabularyCountByLevelProvider(_level));
      return Scaffold(
        backgroundColor: context.premiumColors.ink,
        body: PremiumAtmosphere(
          child: SafeArea(
            child: countAsync.when(
              data: (sourceLimit) =>
                  _buildPracticeForSourceLimit(context, sourceLimit),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ListeningLoadError(error: error),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      body: PremiumAtmosphere(
        child: SafeArea(
          child: _buildPracticeForSourceLimit(context, availableWordCount),
        ),
      ),
    );
  }

  Widget _buildPracticeForSourceLimit(BuildContext context, int sourceLimit) {
    final requestLimit = max(_questionCount, sourceLimit);
    final vocabularyAsync = ref.watch(
      vocabularyRangeProvider(
        VocabularyRangeRequest(level: _level, offset: 0, limit: requestLimit),
      ),
    );
    return vocabularyAsync.when(
      data: (vocabulary) {
        final questionsKey = _questionsKey(vocabulary);
        if (_preparedQuestionsKey != questionsKey) {
          _scheduleQuestionPreparation(vocabulary, questionsKey);
          return const Center(child: CircularProgressIndicator());
        }

        if (_questions.isEmpty) {
          return _EmptyListeningState(level: _level);
        }

        if (_currentIndex >= _questions.length) {
          return _ListeningCompletion(
            level: _level,
            totalQuestions: _questions.length,
            correctAnswers: _correctAnswers,
            onRestart: _restart,
            onBack: () => Navigator.of(context).pop(),
          );
        }

        final question = _questions[_currentIndex];
        return Column(
          children: [
            _ListeningHeader(level: _level),
            _ListeningProgressBar(
              currentIndex: _currentIndex,
              totalCount: _questions.length,
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.l10n.questionProgress(
                              _currentIndex + 1,
                              _questions.length,
                            ),
                            style: AppTheme.bodySmall.copyWith(
                              color: context.premiumColors.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _ListeningPromptCard(
                          question: question,
                          hasAnswered: _selectedAnswerIndex != null,
                          onPlay: _speakCurrentWord,
                          isPlaying: _isTtsPlaying,
                          statusMessage: _ttsStatusMessage,
                        ),
                        const SizedBox(height: 16),
                        _ListeningChoices(
                          question: question,
                          selectedAnswerIndex: _selectedAnswerIndex,
                          onChoiceSelected: _handleChoice,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ListeningLoadError(error: error),
    );
  }
}

class _ListeningQuestion {
  final VocabularyItemModel item;
  final List<String> choices;
  final int correctIndex;

  const _ListeningQuestion({
    required this.item,
    required this.choices,
    required this.correctIndex,
  });
}

class _ListeningLoadError extends StatelessWidget {
  const _ListeningLoadError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.errorLoadingListeningPractice(error),
          textAlign: TextAlign.center,
          style: AppTheme.bodyMedium.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _ListeningHeader extends StatelessWidget {
  final String level;

  const _ListeningHeader({required this.level});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.chevron_left_rounded),
            color: cs.learningAppBarIcon,
            tooltip: context.l10n.back,
          ),
          Expanded(
            child: Text(
              context.l10n.practiceListening,
              textAlign: TextAlign.center,
              style: AppTheme.titleLarge.copyWith(
                color: cs.learningAppBarForeground,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: cs.learningLevelPillSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.learningLevelPillBorder),
            ),
            child: Text(
              level,
              style: AppTheme.bodySmall.copyWith(
                color: cs.learningLevelPillForeground,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListeningProgressBar extends StatelessWidget {
  final int currentIndex;
  final int totalCount;

  const _ListeningProgressBar({
    required this.currentIndex,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    if (totalCount == 0) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final progress = (currentIndex + 1) / totalCount;
    final segmentCount = totalCount < 5 ? totalCount : 5;
    final filledSegments = (progress * segmentCount).ceil();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: List.generate(segmentCount, (index) {
          final isFilled = index < filledSegments;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 4,
              margin: EdgeInsets.only(right: index == segmentCount - 1 ? 0 : 6),
              decoration: BoxDecoration(
                color: isFilled ? colorScheme.tertiary : palette.panelSoft,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ListeningPromptCard extends StatelessWidget {
  final _ListeningQuestion question;
  final bool hasAnswered;
  final VoidCallback onPlay;
  final bool isPlaying;
  final String? statusMessage;

  const _ListeningPromptCard({
    required this.question,
    required this.hasAnswered,
    required this.onPlay,
    required this.isPlaying,
    required this.statusMessage,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Container(
      width: double.infinity,
      height: statusMessage == null ? 206 : 234,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
      decoration: BoxDecoration(
        color: palette.panelElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: palette.accent.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            context.l10n.listenAndChooseUpper,
            style: AppTheme.bodySmall.copyWith(
              color: palette.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              height: 1,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: hasAnswered
                    ? _ListeningWordReveal(question: question)
                    : _ListeningPlayPrompt(
                        onPlay: onPlay,
                        isPlaying: isPlaying,
                      ),
              ),
            ),
          ),
          if (statusMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              statusMessage!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodySmall.copyWith(
                color: cs.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListeningPlayPrompt extends StatelessWidget {
  final VoidCallback onPlay;
  final bool isPlaying;

  const _ListeningPlayPrompt({required this.onPlay, required this.isPlaying});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Column(
      key: const ValueKey('listening-play-prompt'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.headphones_rounded, color: palette.text, size: 42),
        const SizedBox(height: 14),
        Material(
          color: palette.accent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPlay,
            child: SizedBox(
              width: 58,
              height: 58,
              child: Icon(
                isPlaying ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                color: palette.onAccent,
                size: 28,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ListeningWordReveal extends StatelessWidget {
  final _ListeningQuestion question;

  const _ListeningWordReveal({required this.question});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Column(
      key: const ValueKey('listening-word-reveal'),
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          question.item.word,
          textAlign: TextAlign.center,
          style: AppTheme.japaneseText.copyWith(
            color: palette.text,
            fontSize: 42,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          question.item.reading,
          textAlign: TextAlign.center,
          style: AppTheme.bodyMedium.copyWith(
            color: palette.textMuted,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ListeningChoices extends StatelessWidget {
  final _ListeningQuestion question;
  final int? selectedAnswerIndex;
  final ValueChanged<int> onChoiceSelected;

  const _ListeningChoices({
    required this.question,
    required this.selectedAnswerIndex,
    required this.onChoiceSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(question.choices.length, (index) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: index == question.choices.length - 1 ? 0 : 10,
          ),
          child: QuizOptionButton(
            option: question.choices[index],
            optionIndex: index,
            isSelected: selectedAnswerIndex == index,
            isCorrect: question.correctIndex == index,
            hasAnswered: selectedAnswerIndex != null,
            onTap: () => onChoiceSelected(index),
          ),
        );
      }),
    );
  }
}

class _ListeningCompletion extends StatefulWidget {
  final String level;
  final int totalQuestions;
  final int correctAnswers;
  final VoidCallback onRestart;
  final VoidCallback onBack;

  const _ListeningCompletion({
    required this.level,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.onRestart,
    required this.onBack,
  });

  @override
  State<_ListeningCompletion> createState() => _ListeningCompletionState();
}

class _ListeningCompletionState extends State<_ListeningCompletion> {
  late final ScrollController _scrollController;

  int get _scorePercentage {
    if (widget.totalQuestions <= 0) return 0;
    return (widget.correctAnswers / widget.totalQuestions * 100).round();
  }

  bool get _isPassed => _scorePercentage >= 70;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ListeningHeader(level: widget.level),
        Expanded(
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            radius: const Radius.circular(999),
            thickness: 3,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QuizResultScoreCircle(
                        animation: const AlwaysStoppedAnimation(1),
                        scorePercentage: _scorePercentage,
                        isPassed: _isPassed,
                        correctAnswers: widget.correctAnswers,
                        totalQuestions: widget.totalQuestions,
                        resultLabel: context.l10n.listeningResultUpper,
                      ),
                      const SizedBox(height: 14),
                      const QuizResultInsightsHeader(
                        animation: AlwaysStoppedAnimation(1),
                      ),
                      const SizedBox(height: 8),
                      QuizResultStatistics(
                        animation: const AlwaysStoppedAnimation(1),
                        scorePercentage: _scorePercentage,
                        isPassed: _isPassed,
                        level: widget.level,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        QuizResultActionBar(
          animation: const AlwaysStoppedAnimation(1),
          onRetakeQuiz: widget.onRestart,
          onBackToSetup: widget.onBack,
        ),
      ],
    );
  }
}

class _EmptyListeningState extends StatelessWidget {
  final String level;

  const _EmptyListeningState({required this.level});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        _ListeningHeader(level: level),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.l10n.noListeningVocabularyFor(level),
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(color: cs.onSurface),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
