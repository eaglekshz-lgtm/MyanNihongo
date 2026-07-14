import 'dart:async';

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/widgets/premium_surface.dart';

import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../quiz/data/providers/vocabulary_quiz_controller.dart';
import '../../../quiz/domain/models/vocabulary_quiz_args.dart';
import '../../data/models/vocabulary_filter.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_learning_controller.dart';
import '../../data/providers/vocabulary_provider.dart';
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

  VocabularyLearningConfig? _config;
  bool _autoRevealMeaning = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: VocabularyLearningConstants.flipDuration,
    );
    _initializeTts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_config == null) {
      final routeArgs = ModalRoute.of(context)?.settings.arguments;
      final args = routeArgs is VocabularyLearningArgs ? routeArgs : null;
      _config = VocabularyLearningConfig.fromArgs(args);
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _tts.stop();
    _flipController.dispose();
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

  String _getAppBarTitle(
    VocabularyLearningConfig config,
    AppLocalizations l10n,
  ) {
    if (config.hasBlock) {
      final startWord = config.startIndex! + 1;
      final endWord = config.startIndex! + config.batchSize!;
      return l10n.wordsTitleRange(startWord: startWord, endWord: endWord);
    }
    return l10n.studyVocabulary;
  }

  String _getAppBarSubtitle(
    VocabularyLearningConfig config,
    AppLocalizations l10n,
  ) {
    if (!config.hasBlock) return config.level;

    final chapterNumber = (config.startIndex! / 200).floor() + 1;
    return l10n.learningSetSubtitle(
      chapterNumber: chapterNumber,
      level: config.level,
    );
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
    if ((_config?.learningMode ?? 'reveal') == 'reveal') {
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

  void _toggleAutoRevealMeaning() {
    setState(() => _autoRevealMeaning = !_autoRevealMeaning);
    if (_autoRevealMeaning) {
      _flipController.forward();
      return;
    }
    _flipController.reverse();
  }

  Future<void> _playCompletionSound() async {
    try {
      await _audioPlayer.play(AssetSource('audio/complete.wav'));
    } catch (e) {
      AppLogger.warning('Completion sound error: $e', 'VocabLearning');
    }
  }

  Future<void> _handlePreviousCard(VocabularyLearningConfig config) async {
    _flipController.value = _autoRevealMeaning ? 1 : 0;
    ref.read(vocabularyLearningControllerProvider(config).notifier).goBack();
  }

  Future<void> _handleNextCard(
    VocabularyLearningConfig config,
    int totalVocabularyLength,
  ) async {
    _flipController.value = _autoRevealMeaning ? 1 : 0;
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

  Future<void> _finishCompletedStudy(VocabularyLearningConfig config) async {
    if (config.hasBlock) {
      final prefs = ref.read(appPreferencesBoxProvider);

      await Future.wait([
        prefs.put(PreferenceKeys.selectedLevel, config.level),
        prefs.put(PreferenceKeys.lastStudyLevel, config.level),
        prefs.put(PreferenceKeys.lastLearningMode, config.learningMode),
        prefs.put(PreferenceKeys.lastStudyStartIndex, config.startIndex!),
        prefs.put(PreferenceKeys.lastStudyBatchSize, config.batchSize!),
      ]);

      ref.invalidate(blockProgressProvider);
    }

    if (!mounted) return;
    if (config.returnHomeOnFinish) {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(RouteNames.home, (route) => false);
      return;
    }

    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    navigator.pushNamedAndRemoveUntil(RouteNames.home, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final l10n = context.l10n;

    final vocabularyAsync = config.hasBlock
        ? ref.watch(
            vocabularyRangeProvider(
              VocabularyRangeRequest(
                level: config.level,
                offset: config.startIndex!,
                limit: config.batchSize!,
                wordType: config.wordType,
                wordIds: config.wordIds,
                categoryIds: config.categoryIds,
              ),
            ),
          )
        : ref.watch(
            vocabularyByLevelAndTypeProvider(
              VocabularyFilter(
                level: config.level,
                wordType: config.wordType ?? 'all',
                wordIds: config.wordIds,
                categoryIds: config.categoryIds,
              ),
            ),
          );

    if (config.hasBlock && vocabularyAsync.hasValue) {
      ref.watch(
        prefetchVocabularyRangeProvider(
          VocabularyRangeRequest(
            level: config.level,
            offset: config.startIndex! + config.batchSize!,
            limit: config.batchSize!,
            wordType: config.wordType,
            wordIds: config.wordIds,
            categoryIds: config.categoryIds,
          ),
        ),
      );
    }

    final learningAsync = ref.watch(
      vocabularyLearningControllerProvider(config),
    );

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: _autoRevealMeaning
                ? l10n.hideMeaningsByDefault
                : l10n.revealMeaningsByDefault,
            onPressed: _toggleAutoRevealMeaning,
            icon: Icon(
              _autoRevealMeaning
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
            ),
          ),
        ],
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _getAppBarTitle(config, l10n),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
                height: 1.05,
              ),
            ),
            Text(
              _getAppBarSubtitle(config, l10n),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                height: 1.1,
              ),
            ),
          ],
        ),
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
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: CircularProgressIndicator(color: context.premiumColors.accent),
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
      return _LearningMessage(
        message: context.l10n.errorLabel(vocabularyError),
      );
    }

    final learningError = learningAsync.error;
    if (learningError != null) {
      return _LearningMessage(message: context.l10n.errorLabel(learningError));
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
      return _LearningMessage(message: context.l10n.noVocabularyItemsAvailable);
    }

    final vocabulary = allVocabulary;

    if (vocabulary.isEmpty) {
      return _LearningMessage(message: context.l10n.noVocabularyItemsInBatch);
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
      hasPlayedCompletionSound: learningState.hasPlayedCompletionSound,
      onSoundPlayed: () {
        if (!learningState.hasPlayedCompletionSound) {
          ref
              .read(vocabularyLearningControllerProvider(config).notifier)
              .markCompletionSoundPlayed();
          _playCompletionSound();
        }
      },
      onFinish: () {
        unawaited(_finishCompletedStudy(config));
      },
      onQuiz: config.hasBlock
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
      flipController: _flipController,
      onSpeak: _speak,
      onFlipTap: _handleFlipTap,
      onPrevious: () => _handlePreviousCard(config),
      onNext: () => _handleNextCard(config, vocabulary.length),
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
