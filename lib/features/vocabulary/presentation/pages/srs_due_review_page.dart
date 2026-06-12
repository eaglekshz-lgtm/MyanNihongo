import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../domain/services/srs_scheduler.dart';
import '../constants/vocabulary_learning_constants.dart';
import '../widgets/learning/learning_completion_screen.dart';
import '../widgets/learning/learning_screen.dart';

class SrsDueReviewPage extends ConsumerStatefulWidget {
  const SrsDueReviewPage({super.key});

  @override
  ConsumerState<SrsDueReviewPage> createState() => _SrsDueReviewPageState();
}

class _SrsDueReviewPageState extends ConsumerState<SrsDueReviewPage>
    with TickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  late AnimationController _flipController;
  late AnimationController _flashController;
  Color? _flashColor;
  bool _isSwipeLeft = false;

  List<VocabularyItemModel>? _sessionVocabulary;
  int _viewingIndex = 0;
  int _hardCount = 0;
  int _easyCount = 0;
  bool _hasPlayedCompletionSound = false;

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
      AppLogger.warning('TTS init error: $e', 'SrsDueReview');
    }
  }

  Future<void> _speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      AppLogger.warning('TTS speak error: $e', 'SrsDueReview');
    }
  }

  void _handleFlipTap() {
    if (_flipController.value < 1) {
      _flipController.forward();
    }
  }

  void _triggerFlash(Color color, {bool swipeLeft = false}) {
    _flashColor = color;
    _isSwipeLeft = swipeLeft;
    _flashController.forward(from: 0.0);
  }

  Future<void> _handleSwipe(SrsRating rating) async {
    final vocabulary = _sessionVocabulary;
    if (vocabulary == null || _viewingIndex >= vocabulary.length) return;

    final item = vocabulary[_viewingIndex];
    final isHard = rating == SrsRating.hard;
    _triggerFlash(
      isHard
          ? Theme.of(context).colorScheme.learningHardFlash
          : Theme.of(context).colorScheme.learningEasyFlash,
      swipeLeft: isHard,
    );
    _flipController.value = 0;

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
      AppLogger.warning('SRS review save error: $e', 'SrsDueReview');
    }

    if (!mounted) return;
    setState(() {
      _viewingIndex += 1;
      if (isHard) {
        _hardCount += 1;
      } else {
        _easyCount += 1;
      }
    });
  }

  Future<void> _playCompletionSound() async {
    try {
      await _audioPlayer.play(AssetSource('audio/complete.wav'));
    } catch (e) {
      AppLogger.warning('Completion sound error: $e', 'SrsDueReview');
    }
  }

  void _restartWithFreshDueWords() {
    setState(() {
      _sessionVocabulary = null;
      _viewingIndex = 0;
      _hardCount = 0;
      _easyCount = 0;
      _hasPlayedCompletionSound = false;
    });
    _flipController.reset();
    ref.invalidate(srsDueVocabularyProvider);
    ref.invalidate(srsDueCountProvider);
  }

  @override
  Widget build(BuildContext context) {
    final dueAsync = ref.watch(srsDueVocabularyProvider);

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Due Review'),
            Text(
              'SRS RECALL SESSION',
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
            tooltip: 'Refresh due words',
            onPressed: _restartWithFreshDueWords,
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: Stack(
          children: [
            SafeArea(
              child: Column(children: [Expanded(child: _buildBody(dueAsync))]),
            ),
            Positioned.fill(child: _buildFlashOverlay()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AsyncValue<List<SrsDueVocabularyEntry>> dueAsync) {
    final currentSession = _sessionVocabulary;
    if (currentSession != null) {
      return _buildReviewContent(currentSession);
    }

    return dueAsync.when(
      data: (entries) {
        final vocabulary = entries.map((entry) => entry.item).toList();
        _sessionVocabulary = vocabulary;
        return _buildReviewContent(vocabulary);
      },
      loading: () => Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.success,
        ),
      ),
      error: (error, _) => _ReviewMessage(message: 'Error: $error'),
    );
  }

  Widget _buildReviewContent(List<VocabularyItemModel> vocabulary) {
    if (vocabulary.isEmpty) {
      return _NoDueWordsView(onBack: () => Navigator.pop(context));
    }

    if (_viewingIndex >= vocabulary.length) {
      return LearningCompletionScreen(
        totalCards: vocabulary.length,
        hardCount: _hardCount,
        easyCount: _easyCount,
        hasPlayedCompletionSound: _hasPlayedCompletionSound,
        onSoundPlayed: () {
          if (_hasPlayedCompletionSound) return;
          setState(() => _hasPlayedCompletionSound = true);
          _playCompletionSound();
        },
        onRestart: _restartWithFreshDueWords,
        onExit: () => Navigator.pop(context),
        onHome: () {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(RouteNames.home, (route) => false);
        },
      );
    }

    return LearningScreen(
      vocabulary: vocabulary,
      viewingIndex: _viewingIndex,
      lastCompletedCount: _viewingIndex,
      isFinishing: false,
      level: 'SRS',
      learningMode: 'recall',
      flipController: _flipController,
      onSpeak: _speak,
      onFlipTap: _handleFlipTap,
      onSwipeLeft: () => _handleSwipe(SrsRating.hard),
      onSwipeRight: () => _handleSwipe(SrsRating.easy),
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
}

class _NoDueWordsView extends StatelessWidget {
  const _NoDueWordsView({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: PremiumPanel(
          color: palette.panel.withValues(alpha: 0.80),
          borderColor: palette.border,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: colorScheme.success.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: colorScheme.success.withValues(alpha: 0.24),
                    width: 0.8,
                  ),
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: colorScheme.success,
                  size: 42,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'All caught up',
                style: AppTheme.headlineMedium.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'No vocabulary is due right now. Learn a new set or come back later for review.',
                style: AppTheme.bodyLarge.copyWith(
                  color: palette.textMuted,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Back'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewMessage extends StatelessWidget {
  const _ReviewMessage({required this.message});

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
