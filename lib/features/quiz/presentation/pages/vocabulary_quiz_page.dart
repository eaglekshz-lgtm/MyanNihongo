import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../../core/localization/app_localizations.dart';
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
      final routeArgs = ModalRoute.of(context)?.settings.arguments;
      final args = routeArgs is VocabularyQuizArgs ? routeArgs : null;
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
      return Scaffold(
        backgroundColor: context.premiumColors.ink,
        body: const Center(child: CircularProgressIndicator()),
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
        backgroundColor: context.premiumColors.ink,
        body: PremiumAtmosphere(
          child: SafeArea(
            child: quizAsync.when(
              data: (quizState) => _buildQuizContent(config, quizState),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) =>
                  Center(child: Text(context.l10n.errorLabel(error))),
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
      return Center(child: Text(context.l10n.noVocabularyItemsAvailable));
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
        _QuizTopBar(onBack: () => Navigator.of(context).pop()),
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
                        context.l10n.questionProgress(
                          quizState.currentQuestionIndex + 1,
                          quizState.totalQuestions,
                        ),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.premiumColors.textMuted,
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
        retryArgs: VocabularyQuizArgs(
          level: config.level,
          wordType: null,
          numberOfQuestions: config.numberOfQuestions,
          showBurmeseMeaning: config.showBurmeseMeaning,
          quizType: config.quizType,
          startIndex: config.startIndex,
          batchSize: config.batchSize,
        ),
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
  final VoidCallback onBack;

  const _QuizTopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return PremiumAppBar(title: context.l10n.readingTest, onBack: onBack);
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

    final palette = context.premiumColors;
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
                color: isFilled ? palette.accent : palette.panelSoft,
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

  const _QuizQuestionCard({
    required this.quizData,
    required this.vocabularyItem,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final isLight = colorScheme.brightness == Brightness.light;
    final cardSurface = isLight ? palette.panel : palette.panelElevated;
    final cardBorder = palette.border;
    final hintColor = palette.textMuted;
    final questionColor = palette.text;
    final badgeSurface = isLight
        ? palette.panelSoft
        : palette.ink.withValues(alpha: 0.56);
    final badgeBorder = palette.border;
    final badgeText = palette.text;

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
          color: cardSurface,
          borderRadius: BorderRadius.circular(kCardBorderRadius),
          border: Border.all(color: cardBorder, width: isLight ? 1.2 : 0.8),
          boxShadow: [
            if (isLight) ...[
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.08),
                blurRadius: 22,
                offset: const Offset(0, 12),
                spreadRadius: -14,
              ),
              BoxShadow(
                color: palette.accent.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
                spreadRadius: -16,
              ),
            ] else
              BoxShadow(
                color: palette.accent.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 230),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Hint label
                Text(
                  context.l10n.chooseCorrectAnswerUpper,
                  style: AppTextStyles.eyebrow.copyWith(
                    color: hintColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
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
                    color: questionColor,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 18),
                // Meaning badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: badgeSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: badgeBorder,
                      width: isLight ? 1.0 : 0.8,
                    ),
                  ),
                  child: Text(
                    vocabularyItem.translations.burmese,
                    style: AppTheme.burmeseText.copyWith(
                      color: badgeText,
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
