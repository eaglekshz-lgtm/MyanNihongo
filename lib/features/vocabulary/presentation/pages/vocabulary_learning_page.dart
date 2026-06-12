import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/widgets/premium_surface.dart';

import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../quiz/data/providers/vocabulary_quiz_controller.dart';
import '../../../quiz/domain/models/vocabulary_quiz_args.dart';
import '../../data/models/vocabulary_filter.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_learning_controller.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../domain/services/srs_scheduler.dart';
import '../../domain/services/vocabulary_study_flow.dart';
import '../constants/vocabulary_learning_constants.dart';
import '../widgets/learning/learning_completion_screen.dart';
import '../widgets/learning/learning_screen.dart';

class VocabularyLearningPage extends ConsumerStatefulWidget {
  const VocabularyLearningPage({super.key});

  @override
  ConsumerState<VocabularyLearningPage> createState() =>
      _VocabularyLearningPageState();
}

class _VocabularyLearningPageState extends ConsumerState<VocabularyLearningPage>
    with TickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  late AnimationController _flipController;
  late AnimationController _flashController;
  Color? _flashColor;
  bool _isSwipeLeft = false;

  VocabularyLearningConfig? _config;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: VocabularyLearningConstants.flipDuration,
    );
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _initializeTts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_config == null) {
      final args =
          ModalRoute.of(context)!.settings.arguments as VocabularyLearningArgs?;
      _config = VocabularyLearningConfig.fromArgs(args);
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _tts.stop();
    _flipController.dispose();
    _flashController.dispose();
    super.dispose();
  }

  Future<void> _initializeTts() async {
    try {
      await _tts.setLanguage(VocabularyLearningConstants.japaneseLanguage);
      await _tts.setSpeechRate(VocabularyLearningConstants.ttsSpeechRate);
      await _tts.setVolume(VocabularyLearningConstants.ttsVolume);
      await _tts.setPitch(VocabularyLearningConstants.ttsPitch);
    } catch (e) {
      AppLogger.warning('TTS init error: $e', 'VocabLearning');
    }
  }

  String _getAppBarTitle(VocabularyLearningConfig config) {
    if (config.hasBlock) {
      final startWord = config.startIndex! + 1;
      final endWord = config.startIndex! + config.batchSize!;
      return 'Words $startWord-$endWord';
    }
    return 'Vocabulary Learning';
  }

  String _getAppBarSubtitle(VocabularyLearningConfig config) {
    if (!config.hasBlock) return config.level;

    final chapterNumber = (config.startIndex! / 200).floor() + 1;
    return 'CHAPTER $chapterNumber · ${config.level} · ${VocabularyStudyFlow.modeLabel(config.studyFlow)}';
  }

  Future<void> _speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      AppLogger.warning('TTS speak error: $e', 'VocabLearning');
    }
  }

  void _handleFlipTap() {
    if ((_config?.learningMode ?? 'recall') == 'recall') {
      if (_flipController.value < 1) {
        _flipController.forward();
      }
      return;
    }

    if (_flipController.status == AnimationStatus.dismissed ||
        _flipController.value == 0) {
      _flipController.forward();
    } else if (_flipController.status == AnimationStatus.completed ||
        _flipController.value == 1) {
      _flipController.reverse();
    } else {
      if (_flipController.value < 0.5) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    }
  }

  void _showResetDialog(BuildContext context, VocabularyLearningConfig config) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Reset Progress'),
          content: const Text(
            'Are you sure you want to restart this set from the beginning? Your current progress will be reset.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _resetBlockProgress(config);
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _resetBlockProgress(VocabularyLearningConfig config) async {
    await ref
        .read(vocabularyLearningControllerProvider(config).notifier)
        .resetBlockProgress();
    _flipController.reset();
  }

  Future<void> _playCompletionSound() async {
    try {
      await _audioPlayer.play(AssetSource('audio/complete.wav'));
    } catch (e) {
      AppLogger.warning('Completion sound error: $e', 'VocabLearning');
    }
  }

  void _triggerFlash(Color color, {bool swipeLeft = false}) {
    _flashColor = color;
    _isSwipeLeft = swipeLeft;
    _flashController.forward(from: 0.0);
  }

  /// Swipe Left = Hard, then advance.
  Future<void> _handleSwipeLeft(
    VocabularyLearningConfig config,
    VocabularyItemModel currentItem,
    int totalVocabularyLength,
  ) async {
    if (!config.isReviewFlow) return;

    _triggerFlash(
      Theme.of(context).colorScheme.learningHardFlash,
      swipeLeft: true,
    );
    _flipController.value = 0;
    await _recordSrsReview(currentItem, SrsRating.hard);
    await ref
        .read(vocabularyLearningControllerProvider(config).notifier)
        .goNext(totalVocabularyLength, isHard: true);
  }

  /// Swipe Right = Easy, then advance.
  Future<void> _handleSwipeRight(
    VocabularyLearningConfig config,
    VocabularyItemModel currentItem,
    int totalVocabularyLength,
  ) async {
    if (!config.isReviewFlow) return;

    _triggerFlash(
      Theme.of(context).colorScheme.learningEasyFlash,
      swipeLeft: false,
    );
    _flipController.value = 0;
    await _recordSrsReview(currentItem, SrsRating.easy);
    await ref
        .read(vocabularyLearningControllerProvider(config).notifier)
        .goNext(totalVocabularyLength, isHard: false);
  }

  Future<void> _recordSrsReview(
    VocabularyItemModel item,
    SrsRating rating,
  ) async {
    try {
      await ref
          .read(srsReviewRecorderProvider)
          .record(
            vocabularyId: item.id.toString(),
            rating: rating,
            level: item.tag,
            wordType: item.partOfSpeech,
          );
      await ref.read(userStreakProvider.notifier).recordStudySession();
    } catch (e) {
      AppLogger.warning('SRS review save error: $e', 'VocabLearning');
    }
  }

  Future<void> _handlePreviousCard(VocabularyLearningConfig config) async {
    _flipController.value = 0;
    ref.read(vocabularyLearningControllerProvider(config).notifier).goBack();
  }

  Future<void> _handleNextCard(
    VocabularyLearningConfig config,
    int totalVocabularyLength,
  ) async {
    _flipController.value = 0;
    await ref
        .read(vocabularyLearningControllerProvider(config).notifier)
        .goNext(totalVocabularyLength);

    try {
      await ref.read(userStreakProvider.notifier).recordStudySession();
    } catch (e) {
      AppLogger.warning('Card study session save error: $e', 'VocabLearning');
    }
  }

  Future<void> _openCurrentSetQuiz(
    VocabularyLearningConfig config,
    int totalCards,
  ) async {
    await Navigator.pushNamed(
      context,
      RouteNames.vocabularyQuiz,
      arguments: VocabularyQuizArgs(
        level: config.level,
        wordType: config.wordType,
        numberOfQuestions: totalCards,
        showBurmeseMeaning: false,
        quizType: kKanjiToHiraganaQuizType,
        startIndex: config.startIndex,
        batchSize: totalCards,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final vocabularyAsync = config.hasBlock
        ? ref.watch(
            vocabularyRangeProvider((
              level: config.level,
              offset: config.startIndex!,
              limit: config.batchSize!,
            )),
          )
        : ref.watch(
            vocabularyByLevelAndTypeProvider(
              VocabularyFilter(
                level: config.level,
                wordType: config.wordType ?? 'all',
              ),
            ),
          );

    if (config.hasBlock && vocabularyAsync.hasValue) {
      ref.watch(
        prefetchVocabularyRangeProvider((
          level: config.level,
          offset: config.startIndex! + config.batchSize!,
          limit: config.batchSize!,
        )),
      );
    }

    final learningAsync = ref.watch(
      vocabularyLearningControllerProvider(config),
    );

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_getAppBarTitle(config)),
            Text(
              _getAppBarSubtitle(config).toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset to start',
            onPressed: () => _showResetDialog(context, config),
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: _buildBody(config, vocabularyAsync, learningAsync),
                  ),
                ],
              ),
            ),
            Positioned.fill(child: _buildFlashOverlay()),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: CircularProgressIndicator(
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _buildFlashOverlay() {
    return AnimatedBuilder(
      animation: _flashController,
      builder: (context, _) {
        if (!_flashController.isAnimating && _flashController.isDismissed) {
          return const SizedBox.shrink();
        }
        final flashColor =
            _flashColor ?? Theme.of(context).colorScheme.transparent;
        // Quick flash curve: peak at 15%, then fade out
        final t = _flashController.value;
        final double opacity;
        if (t < 0.15) {
          opacity = (t / 0.15) * 0.35;
        } else {
          opacity = (1.0 - ((t - 0.15) / 0.85)) * 0.35;
        }
        final clampedOpacity = opacity.clamp(0.0, 1.0);

        return IgnorePointer(
          child: Stack(
            children: [
              Container(
                color: flashColor.withValues(alpha: clampedOpacity * 0.05),
              ),
              Positioned(
                left: _isSwipeLeft ? 0 : null,
                right: _isSwipeLeft ? null : 0,
                top: 0,
                bottom: 0,
                width: 6,
                child: Container(
                  decoration: BoxDecoration(
                    color: flashColor.withValues(alpha: clampedOpacity),
                    boxShadow: [
                      BoxShadow(
                        color: flashColor.withValues(
                          alpha: clampedOpacity * 0.42,
                        ),
                        blurRadius: 18,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(
    VocabularyLearningConfig config,
    AsyncValue<List<VocabularyItemModel>> vocabularyAsync,
    AsyncValue<VocabularyLearningState> learningAsync,
  ) {
    if (vocabularyAsync.isLoading || learningAsync.isLoading) {
      return _buildLoading();
    }

    final vocabularyError = vocabularyAsync.error;
    if (vocabularyError != null) {
      return _LearningMessage(message: 'Error: $vocabularyError');
    }

    final learningError = learningAsync.error;
    if (learningError != null) {
      return _LearningMessage(message: 'Error: $learningError');
    }

    final allVocabulary = vocabularyAsync.valueOrNull ?? const [];
    final learningState = learningAsync.valueOrNull;
    if (learningState == null) {
      return _buildLoading();
    }

    return _buildLearningContent(config, allVocabulary, learningState);
  }

  Widget _buildLearningContent(
    VocabularyLearningConfig config,
    List<VocabularyItemModel> allVocabulary,
    VocabularyLearningState learningState,
  ) {
    if (allVocabulary.isEmpty) {
      return const _LearningMessage(message: 'No vocabulary items available');
    }

    final vocabulary = allVocabulary;

    if (vocabulary.isEmpty) {
      return const _LearningMessage(
        message: 'No vocabulary items in this batch',
      );
    }

    if (learningState.viewingIndex >= vocabulary.length) {
      return _buildCompletionScreen(config, learningState, vocabulary.length);
    }

    return _buildLearningScreen(config, learningState, vocabulary);
  }

  Widget _buildCompletionScreen(
    VocabularyLearningConfig config,
    VocabularyLearningState learningState,
    int totalCards,
  ) {
    return LearningCompletionScreen(
      totalCards: totalCards,
      blockNumber: config.blockNumber,
      hardCount: learningState.hardCount,
      easyCount: learningState.easyCount,
      showStats: config.isReviewFlow,
      hasPlayedCompletionSound: learningState.hasPlayedCompletionSound,
      onSoundPlayed: () {
        if (!learningState.hasPlayedCompletionSound) {
          ref
              .read(vocabularyLearningControllerProvider(config).notifier)
              .markCompletionSoundPlayed();
          _playCompletionSound();
        }
      },
      onRestart: () {
        _flipController.reset();
        ref
            .read(vocabularyLearningControllerProvider(config).notifier)
            .restart();
      },
      onExit: () => Navigator.pop(context),
      onHome: () {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(RouteNames.home, (route) => false);
      },
      onQuiz: config.isCardsFlow && config.hasBlock
          ? () => _openCurrentSetQuiz(config, totalCards)
          : null,
    );
  }

  Widget _buildLearningScreen(
    VocabularyLearningConfig config,
    VocabularyLearningState learningState,
    List<VocabularyItemModel> vocabulary,
  ) {
    return LearningScreen(
      vocabulary: vocabulary,
      viewingIndex: learningState.viewingIndex,
      lastCompletedCount: learningState.lastCompletedCount,
      isFinishing: learningState.isFinishing,
      level: config.level,
      learningMode: config.learningMode,
      studyFlow: config.studyFlow,
      flipController: _flipController,
      onSpeak: _speak,
      onFlipTap: _handleFlipTap,
      onPrevious: () => _handlePreviousCard(config),
      onNext: () => _handleNextCard(config, vocabulary.length),
      onSwipeLeft: () => _handleSwipeLeft(
        config,
        vocabulary[learningState.viewingIndex],
        vocabulary.length,
      ),
      onSwipeRight: () => _handleSwipeRight(
        config,
        vocabulary[learningState.viewingIndex],
        vocabulary.length,
      ),
    );
  }
}

class _LearningMessage extends StatelessWidget {
  const _LearningMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: PremiumPanel(
          shadow: false,
          color: palette.panel.withValues(alpha: 0.76),
          borderColor: palette.border,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.bodyMedium.copyWith(
              color: palette.textSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
