import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/models/vocabulary_quiz_args.dart';
import '../../domain/models/quiz_result_args.dart';
import '../../../vocabulary/data/models/vocabulary_item_model.dart';
import '../../data/providers/vocabulary_quiz_controller.dart';
import '../widgets/vocabulary_quiz_widgets.dart';

/// UI Constants
const double kQuestionCardPadding = 28.0;
const double kQuestionFontSize = 54.0;
const double kTranslationFontSize = 20.0;
const double kOptionSpacing = 16.0;
const double kCardBorderRadius = 20.0;

/// Animation Durations
const Duration kCorrectAnswerDelay = Duration(seconds: 1);
const Duration kWrongAnswerDelay = Duration(seconds: 2);

class VocabularyQuizPage extends ConsumerStatefulWidget {
  const VocabularyQuizPage({super.key});

  @override
  ConsumerState<VocabularyQuizPage> createState() => _VocabularyQuizPageState();
}

class _VocabularyQuizPageState extends ConsumerState<VocabularyQuizPage> {
  bool hasPlayedCompletionSound = false;
  bool _hasNavigatedToResult = false;
  VocabularyQuizConfig? _config;
  final AudioPlayer _audioPlayer = AudioPlayer();
  Timer? _nextQuestionTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_config == null) {
      final args =
          ModalRoute.of(context)!.settings.arguments as VocabularyQuizArgs?;
      final config = VocabularyQuizConfig.fromArgs(args);
      _config = config;
    }
  }

  @override
  void dispose() {
    _nextQuestionTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return const Scaffold(
        backgroundColor: PremiumColors.ink,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final quizAsync = ref.watch(vocabularyQuizControllerProvider(config));

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: AppTheme.interFontFamily,
          fontFamilyFallback: AppTheme.appFontFallback,
        ),
      ),
      child: Scaffold(
        backgroundColor: PremiumColors.ink,
        body: PremiumAtmosphere(
          child: SafeArea(
            child: quizAsync.when(
              data: (quizState) => _buildQuizContent(config, quizState),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Error: $error')),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuizContent(
    VocabularyQuizConfig config,
    VocabularyQuizState quizState,
  ) {
    if (quizState.questions.isEmpty) {
      return const Center(
        child: Text('No quiz items available for this level'),
      );
    }

    final currentQuestion = quizState.currentQuestion;
    if (currentQuestion == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // Navigate to result when complete
    if (quizState.isCompleted && !_hasNavigatedToResult) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _finishQuiz(config, quizState);
      });
    }

    return Column(
      children: [
        // Top bar
        _QuizTopBar(
          showBurmeseMeaning: quizState.showBurmeseMeaning,
          onToggleMeaning: () => ref
              .read(vocabularyQuizControllerProvider(config).notifier)
              .toggleMeaningLanguage(),
          onBack: () => Navigator.of(context).pop(),
        ),
        // Progress bar
        _QuizProgressBar(
          currentQuestionIndex: quizState.currentQuestionIndex,
          totalQuestions: quizState.totalQuestions,
        ),
        // Scrollable content
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    // Question counter label
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Question ${quizState.currentQuestionIndex + 1} of ${quizState.totalQuestions}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: PremiumColors.textMuted,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _QuizQuestionCard(
                      quizData: currentQuestion.quizData,
                      vocabularyItem: currentQuestion.item,
                      showBurmeseMeaning: quizState.showBurmeseMeaning,
                    ),
                    const SizedBox(height: 20),
                    ...currentQuestion.options.asMap().entries.map((entry) {
                      final option = entry.value;
                      final isSelected = quizState.selectedAnswer == option;
                      final isCorrect = option == currentQuestion.correctAnswer;

                      return Padding(
                        key: ValueKey('option_${entry.key}_$option'),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: QuizOptionButton(
                          key: ValueKey(
                            'button_${entry.key}_${isSelected}_${quizState.hasAnswered}',
                          ),
                          option: option,
                          optionIndex: entry.key,
                          isSelected: isSelected,
                          isCorrect: isCorrect,
                          hasAnswered: quizState.hasAnswered,
                          onTap: () => _selectAnswer(config, option),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _selectAnswer(VocabularyQuizConfig config, String answer) async {
    final quizState = ref
        .read(vocabularyQuizControllerProvider(config))
        .valueOrNull;
    if (quizState == null) return;

    final isCorrect = await ref
        .read(vocabularyQuizControllerProvider(config).notifier)
        .selectAnswer(answer);
    if (isCorrect == null) return;

    await _playAnswerSound(isCorrect);
    _scheduleNextQuestion(config, isCorrect);
  }

  Future<void> _playAnswerSound(bool isCorrect) async {
    try {
      final soundFile = isCorrect
          ? 'audio/correct_answer.wav'
          : 'audio/wrong_answer.wav';
      await _audioPlayer.play(AssetSource(soundFile));
    } catch (e) {
      AppLogger.warning('Audio playback error: $e', 'VocabularyQuiz');
    }
  }

  void _scheduleNextQuestion(VocabularyQuizConfig config, bool isCorrect) {
    final delay = isCorrect ? kCorrectAnswerDelay : kWrongAnswerDelay;
    _nextQuestionTimer?.cancel();
    _nextQuestionTimer = Timer(delay, () {
      if (!mounted) return;

      final isCompleted = ref
          .read(vocabularyQuizControllerProvider(config).notifier)
          .goToNextQuestion();
      if (isCompleted) _finishQuiz(config, null);
    });
  }

  Future<void> _finishQuiz(
    VocabularyQuizConfig config,
    VocabularyQuizState? passedState,
  ) async {
    if (_hasNavigatedToResult || !mounted) return;
    _hasNavigatedToResult = true;

    final quizState =
        passedState ??
        ref.read(vocabularyQuizControllerProvider(config)).valueOrNull;
    if (quizState == null) return;

    if (!hasPlayedCompletionSound) {
      hasPlayedCompletionSound = true;
      await _playCompletionSound();
    }

    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      RouteNames.quizResult,
      arguments: QuizResultArgs(
        totalQuestions: quizState.totalQuestions,
        correctAnswers: quizState.correctAnswers,
        level: quizState.level,
      ),
    );
  }

  Future<void> _playCompletionSound() async {
    try {
      await _audioPlayer.play(AssetSource('audio/complete.wav'));
    } catch (e) {
      AppLogger.warning('Completion sound error: $e', 'VocabularyQuiz');
    }
  }
}

// ============================================================================
// Top Bar
// ============================================================================

class _QuizTopBar extends StatelessWidget {
  final bool showBurmeseMeaning;
  final VoidCallback onToggleMeaning;
  final VoidCallback onBack;

  const _QuizTopBar({
    required this.showBurmeseMeaning,
    required this.onToggleMeaning,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumAppBar(
      title: 'Kanji Quiz',
      onBack: onBack,
      actions: [
        Material(
          color: showBurmeseMeaning
              ? AppColors.greenLight.withValues(alpha: 0.14)
              : PremiumColors.panelSoft.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onToggleMeaning,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: showBurmeseMeaning
                      ? AppColors.greenLight.withValues(alpha: 0.22)
                      : PremiumColors.border,
                  width: 0.8,
                ),
              ),
              child: Icon(
                Icons.translate_rounded,
                size: 18,
                color: showBurmeseMeaning
                    ? AppColors.greenLight
                    : PremiumColors.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// Progress Bar
// ============================================================================

class _QuizProgressBar extends StatelessWidget {
  final int currentQuestionIndex;
  final int totalQuestions;

  const _QuizProgressBar({
    required this.currentQuestionIndex,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    if (totalQuestions == 0) return const SizedBox.shrink();

    final progress = (currentQuestionIndex + 1) / totalQuestions;
    final segmentCount = totalQuestions < 5 ? totalQuestions : 5;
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
                color: isFilled ? AppColors.amber : PremiumColors.panelSoft,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ============================================================================
// Quiz Question Card
// ============================================================================

class _QuizQuestionCard extends StatelessWidget {
  final QuizQuestionModel quizData;
  final VocabularyItemModel vocabularyItem;
  final bool showBurmeseMeaning;

  const _QuizQuestionCard({
    required this.quizData,
    required this.vocabularyItem,
    required this.showBurmeseMeaning,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          kQuestionCardPadding,
          kQuestionCardPadding,
          kQuestionCardPadding,
          kQuestionCardPadding,
        ),
        decoration: BoxDecoration(
          color: PremiumColors.panelElevated,
          borderRadius: BorderRadius.circular(kCardBorderRadius),
          border: Border.all(color: PremiumColors.border, width: 0.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.34),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 230,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Hint label
              Text(
                'CHOOSE THE CORRECT ANSWER',
                style: AppTextStyles.eyebrow.copyWith(
                  color: AppColors.textMutedDark,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  height: 1,
                ),
              ),
              const SizedBox(height: 22),
              // Japanese word
              Text(
                quizData.question,
                style: AppTheme.japaneseText.copyWith(
                  fontSize: kQuestionFontSize,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimaryInv,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              // Meaning badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: PremiumColors.ink.withValues(alpha: 0.56),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PremiumColors.border, width: 0.8),
                ),
                child: Column(
                  children: [
                    Text(
                      vocabularyItem.translations.burmese,
                      style: AppTheme.burmeseText.copyWith(
                        color: AppColors.textPrimaryInv,
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (showBurmeseMeaning) ...[
                      const SizedBox(height: 6),
                      Text(
                        vocabularyItem.translations.english,
                        style: AppTheme.bodyLarge.copyWith(
                          color: PremiumColors.textMuted,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
