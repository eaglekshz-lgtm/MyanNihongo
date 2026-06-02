import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../domain/services/srs_scheduler.dart';

class ListeningModePage extends ConsumerStatefulWidget {
  const ListeningModePage({super.key});

  @override
  ConsumerState<ListeningModePage> createState() => _ListeningModePageState();
}

class _ListeningModePageState extends ConsumerState<ListeningModePage> {
  static const int _questionCount = 10;
  static const int _optionCount = 4;
  static const int _sourceLimit = 50;

  final FlutterTts _tts = FlutterTts();
  final Random _random = Random();
  final List<_ListeningQuestion> _questions = [];
  final Set<String> _recordedVocabularyIds = {};

  String _level = 'N5';
  int _currentIndex = 0;
  int? _selectedAnswerIndex;
  Timer? _advanceTimer;
  Future<bool>? _ttsInitialization;
  bool _didExtractArgs = false;
  bool _isTtsReady = false;
  bool _isTtsPlaying = false;
  String? _ttsStatusMessage;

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
          _ttsStatusMessage =
              'Japanese audio is unavailable on this device. Please install or enable a Japanese Text-to-Speech voice in Android settings.';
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
          _ttsStatusMessage =
              'Japanese audio is unavailable on this device. Please install or enable a Japanese Text-to-Speech voice in Android settings.';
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
          _ttsStatusMessage =
              'Could not play Japanese audio. Check the device volume and Android Text-to-Speech settings.';
        });
      }
    } catch (e) {
      AppLogger.warning('TTS speak error: $e', 'ListeningMode');
      if (!mounted) return;
      setState(() {
        _isTtsPlaying = false;
        _ttsStatusMessage =
            'Could not play Japanese audio. Check the device volume and Android Text-to-Speech settings.';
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

  void _prepareQuestions(List<VocabularyItemModel> vocabulary) {
    if (_questions.isNotEmpty) return;

    final usableVocabulary =
        vocabulary
            .where(
              (item) =>
                  item.word.trim().isNotEmpty &&
                  item.translations.english.trim().isNotEmpty,
            )
            .toList()
          ..shuffle(_random);

    final selectedItems = usableVocabulary
        .take(min(_questionCount, usableVocabulary.length))
        .toList();

    for (final item in selectedItems) {
      final correctMeaning = item.translations.english.trim();
      final distractors =
          usableVocabulary
              .where((candidate) => candidate.id != item.id)
              .map((candidate) => candidate.translations.english.trim())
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
        'daily expression',
        'formal phrase',
        'common action',
        'descriptive word',
        'time or place',
      ];

      for (final fallback in fallbackChoices) {
        if (choices.length == _optionCount) break;
        if (!choices.contains(fallback)) {
          choices.add(fallback);
        }
      }

      choices.shuffle(_random);

      _questions.add(
        _ListeningQuestion(
          item: item,
          choices: choices,
          correctIndex: choices.indexOf(correctMeaning),
        ),
      );
    }
  }

  void _handleChoice(int index) {
    if (_selectedAnswerIndex != null || _currentIndex >= _questions.length) {
      return;
    }

    final question = _questions[_currentIndex];
    final isCorrect = index == question.correctIndex;

    unawaited(
      _recordListeningOutcome(
        question,
        rating: isCorrect ? SrsRating.easy : SrsRating.hard,
        isCorrect: isCorrect,
      ),
    );

    setState(() => _selectedAnswerIndex = index);
    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(seconds: 1), _goNext);
  }

  void _handleManualRating(SrsRating rating) {
    if (_currentIndex >= _questions.length) return;

    unawaited(
      _recordListeningOutcome(
        _questions[_currentIndex],
        rating: rating,
        isCorrect: rating == SrsRating.easy,
      ),
    );
    _goNext();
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
      _currentIndex = 0;
      _selectedAnswerIndex = null;
    });
  }

  Future<void> _recordListeningOutcome(
    _ListeningQuestion question, {
    required SrsRating rating,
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
      await ref
          .read(srsReviewRecorderProvider)
          .record(
            vocabularyId: vocabularyId,
            rating: rating,
            level: question.item.tag,
            wordType: question.item.partOfSpeech,
          );
      await ref.read(userStreakProvider.notifier).recordStudySession();
    } catch (e) {
      AppLogger.warning('SRS review save error: $e', 'ListeningMode');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vocabularyAsync = ref.watch(
      vocabularyRangeProvider((level: _level, offset: 0, limit: _sourceLimit)),
    );
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.learningPageScaffold,
      body: SafeArea(
        child: vocabularyAsync.when(
          data: (vocabulary) {
            _prepareQuestions(vocabulary);

            if (_questions.isEmpty) {
              return _EmptyListeningState(level: _level);
            }

            if (_currentIndex >= _questions.length) {
              return _ListeningCompletion(
                level: _level,
                totalQuestions: _questions.length,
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
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
                    child: Column(
                      children: [
                        _ListeningPromptCard(
                          question: question,
                          hasAnswered: _selectedAnswerIndex != null,
                          onPlay: _speakCurrentWord,
                          isPlaying: _isTtsPlaying,
                          statusMessage: _ttsStatusMessage,
                        ),
                        const SizedBox(height: 24),
                        _ListeningChoices(
                          question: question,
                          selectedAnswerIndex: _selectedAnswerIndex,
                          onChoiceSelected: _handleChoice,
                        ),
                      ],
                    ),
                  ),
                ),
                _ListeningRatingBar(
                  onHard: () => _handleManualRating(SrsRating.hard),
                  onEasy: () => _handleManualRating(SrsRating.easy),
                ),
                const SizedBox(height: 18),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Error loading listening practice: $error',
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(color: cs.onSurface),
              ),
            ),
          ),
        ),
      ),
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
            icon: const Icon(Icons.arrow_back_rounded),
            color: cs.learningAppBarIcon,
            tooltip: 'Back',
          ),
          Expanded(
            child: Text(
              'Listening Mode',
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
    final cs = Theme.of(context).colorScheme;
    final progress = totalCount == 0 ? 0.0 : (currentIndex + 1) / totalCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '${currentIndex + 1} / $totalCount',
                style: AppTheme.bodyMedium.copyWith(
                  color: cs.learningProgressForeground,
                  fontSize: cs.learningProgressNumberFontSize,
                  fontWeight: cs.learningProgressNumberFontWeight,
                ),
              ),
              const Spacer(),
              Text(
                'Choose the meaning',
                style: AppTheme.bodySmall.copyWith(
                  color: cs.learningDifficultyMutedForeground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: Container(
              height: 5,
              color: cs.learningProgressTrack,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(color: cs.learningProgressFill(false)),
              ),
            ),
          ),
        ],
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: cs.learningFlashcardSurface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: cs.learningFlashcardBorder, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: cs.fixedBlack.withValues(alpha: cs.learningPanelShadowAlpha),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: hasAnswered
                ? _ListeningWordReveal(question: question)
                : Icon(
                    Icons.headphones_rounded,
                    key: const ValueKey('listening-hidden-word'),
                    color: cs.learningWordForeground,
                    size: 62,
                  ),
          ),
          const SizedBox(height: 28),
          Material(
            color: cs.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPlay,
              child: SizedBox(
                width: 76,
                height: 76,
                child: Icon(
                  isPlaying
                      ? Icons.graphic_eq_rounded
                      : Icons.volume_up_rounded,
                  color: cs.onPrimary,
                  size: 34,
                ),
              ),
            ),
          ),
          if (statusMessage != null) ...[
            const SizedBox(height: 18),
            Text(
              statusMessage!,
              textAlign: TextAlign.center,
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

class _ListeningWordReveal extends StatelessWidget {
  final _ListeningQuestion question;

  const _ListeningWordReveal({required this.question});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      key: const ValueKey('listening-word-reveal'),
      children: [
        Text(
          question.item.word,
          textAlign: TextAlign.center,
          style: AppTheme.japaneseText.copyWith(
            color: cs.learningWordForeground,
            fontSize: 46,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          question.item.reading,
          textAlign: TextAlign.center,
          style: AppTheme.bodyMedium.copyWith(
            color: cs.onSurfaceVariant,
            fontSize: 15,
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
            bottom: index == question.choices.length - 1 ? 0 : 12,
          ),
          child: _ListeningChoiceButton(
            label: question.choices[index],
            index: index,
            isCorrect: question.correctIndex == index,
            isSelected: selectedAnswerIndex == index,
            hasAnswered: selectedAnswerIndex != null,
            onTap: () => onChoiceSelected(index),
          ),
        );
      }),
    );
  }
}

class _ListeningChoiceButton extends StatelessWidget {
  final String label;
  final int index;
  final bool isCorrect;
  final bool isSelected;
  final bool hasAnswered;
  final VoidCallback onTap;

  const _ListeningChoiceButton({
    required this.label,
    required this.index,
    required this.isCorrect,
    required this.isSelected,
    required this.hasAnswered,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final showCorrect = hasAnswered && isCorrect;
    final showWrong = hasAnswered && isSelected && !isCorrect;
    final accent = showCorrect
        ? cs.success
        : showWrong
        ? cs.error
        : cs.primary;
    final fill = showCorrect
        ? cs.successMuted
        : showWrong
        ? cs.errorMuted
        : cs.surfaceContainerHigh;

    return Material(
      color: cs.transparent,
      child: InkWell(
        onTap: hasAnswered ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: (showCorrect || showWrong)
                  ? accent
                  : cs.outlineVariant.withValues(alpha: 0.9),
              width: 1.4,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + index),
                    style: AppTheme.bodySmall.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.bodyLarge.copyWith(
                    color: showCorrect || showWrong ? accent : cs.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              if (showCorrect)
                Icon(Icons.check_circle_rounded, color: cs.success)
              else if (showWrong)
                Icon(Icons.cancel_rounded, color: cs.error),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListeningRatingBar extends StatelessWidget {
  final VoidCallback onHard;
  final VoidCallback onEasy;

  const _ListeningRatingBar({required this.onHard, required this.onEasy});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hardColor = cs.learningRecallHard;
    final easyColor = cs.learningRecallEasy;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.learningActionBarSurface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RatingAction(
              label: 'Hard',
              icon: Icons.close_rounded,
              color: hardColor,
              prefixChevron: false,
              onTap: onHard,
            ),
          ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: _RatingAction(
              label: 'Easy',
              icon: Icons.check_rounded,
              color: easyColor,
              prefixChevron: true,
              onTap: onEasy,
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool prefixChevron;
  final VoidCallback onTap;

  const _RatingAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.prefixChevron,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chevron = Icon(
      prefixChevron ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
      color: color,
      size: 20,
    );
    final circle = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Center(child: Icon(icon, color: color, size: 20)),
    );

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: prefixChevron
                ? [
                    chevron,
                    const SizedBox(width: 2),
                    _RatingLabel(label: label, color: color),
                    const SizedBox(width: 8),
                    circle,
                  ]
                : [
                    circle,
                    const SizedBox(width: 8),
                    _RatingLabel(label: label, color: color),
                    const SizedBox(width: 2),
                    chevron,
                  ],
          ),
        ),
      ),
    );
  }
}

class _RatingLabel extends StatelessWidget {
  final String label;
  final Color color;

  const _RatingLabel({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTheme.bodyLarge.copyWith(
        color: color,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _ListeningCompletion extends StatelessWidget {
  final String level;
  final int totalQuestions;
  final VoidCallback onRestart;
  final VoidCallback onBack;

  const _ListeningCompletion({
    required this.level,
    required this.totalQuestions,
    required this.onRestart,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _ListeningHeader(level: level),
          const Spacer(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: cs.learningFlashcardSurface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: cs.learningFlashcardBorder),
            ),
            child: Column(
              children: [
                Icon(Icons.headphones_rounded, color: cs.primary, size: 54),
                const SizedBox(height: 18),
                Text(
                  'Listening complete',
                  style: AppTheme.titleLarge.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$totalQuestions questions finished',
                  style: AppTheme.bodyMedium.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onBack,
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: onRestart,
                  child: const Text('Practice Again'),
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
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
                'No listening vocabulary available for $level yet.',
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
