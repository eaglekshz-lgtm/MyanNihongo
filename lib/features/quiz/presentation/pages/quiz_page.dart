import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/widgets/card_bubble_decoration.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/models/quiz_args.dart';
import '../../domain/models/quiz_result_args.dart';
import '../../data/providers/quiz_providers.dart';
import '../../data/providers/quiz_state_notifier.dart';
import '../../domain/entities/quiz_question.dart';

class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({super.key});

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  QuizArgs? _args;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _args ??= ModalRoute.of(context)?.settings.arguments as QuizArgs?;
  }

  @override
  Widget build(BuildContext context) {
    final args = _args ?? const QuizArgs(numberOfQuestions: 10);
    final quizConfig = QuizConfig(
      numberOfQuestions: args.numberOfQuestions,
      level: args.level,
    );

    final questionsAsync = ref.watch(quizQuestionsProvider(quizConfig));

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: AppTheme.interFontFamily,
          fontFamilyFallback: AppTheme.appFontFallback,
        ),
      ),
      child: questionsAsync.when(
        data: (questions) {
          if (questions.isEmpty) return _buildEmptyState();
          return _QuizContent(questions: questions, level: args.level);
        },
        loading: () => _buildLoadingState(),
        error: (error, stackTrace) {
          AppLogger.error(
            'Failed to load quiz questions',
            tag: 'QuizPage',
            stackTrace: stackTrace,
            error: error.toString(),
          );
          return _buildErrorState(error);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: Column(
          children: [
            _SimpleAppBar(
              title: 'Quiz',
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: AppColors.borderLight,
                            width: 0.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.quiz_outlined,
                          size: 36,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'No questions available',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Try selecting a different level',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 28),
                      _WarmButton(
                        label: 'Go Back',
                        icon: Icons.arrow_back_rounded,
                        onPressed: () => Navigator.pop(context),
                        isPrimary: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildErrorState(Object error) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: Column(
          children: [
            _SimpleAppBar(
              title: 'Quiz',
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.redTint,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: AppColors.hardBorder,
                            width: 0.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.error_outline_rounded,
                          size: 36,
                          color: AppColors.red,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Failed to load quiz',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Please check your connection and try again',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          letterSpacing: 0,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      _WarmButton(
                        label: 'Go Back',
                        icon: Icons.arrow_back_rounded,
                        onPressed: () => Navigator.pop(context),
                        isPrimary: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Quiz Content
// ============================================================================

class _QuizContent extends ConsumerStatefulWidget {
  const _QuizContent({required this.questions, required this.level});

  final List<QuizQuestion> questions;
  final String? level;

  @override
  ConsumerState<_QuizContent> createState() => _QuizContentState();
}

class _QuizContentState extends ConsumerState<_QuizContent> {
  ProviderSubscription<QuizState>? _quizSubscription;

  @override
  void initState() {
    super.initState();
    _listenForCompletion();
  }

  @override
  void didUpdateWidget(covariant _QuizContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.questions != widget.questions ||
        oldWidget.level != widget.level) {
      _quizSubscription?.close();
      _listenForCompletion();
    }
  }

  void _listenForCompletion() {
    _quizSubscription = ref.listenManual<QuizState>(
      quizStateProvider(widget.questions),
      (previous, next) {
        if (!next.isCompleted || !context.mounted) return;
        Navigator.pushReplacementNamed(
          context,
          RouteNames.quizResult,
          arguments: QuizResultArgs(
            totalQuestions: widget.questions.length,
            correctAnswers: next.correctAnswers,
            level: widget.level,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _quizSubscription?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quizStateNotifier = quizStateProvider(widget.questions);
    final quizState = ref.watch(quizStateNotifier);

    if (quizState.isCompleted) {
      return const Scaffold(
        backgroundColor: AppColors.pageBg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final currentQuestion = quizState.currentQuestion;
    if (currentQuestion == null) {
      return const Scaffold(
        backgroundColor: AppColors.pageBg,
        body: Center(child: Text('Error: No question available')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: Column(
          children: [
            // App bar
            _SimpleAppBar(
              title: 'Kanji Quiz',
              onBack: () => Navigator.pop(context),
            ),
            // Progress bar
            _QuizProgressStrip(
              current: quizState.currentQuestionIndex,
              total: widget.questions.length,
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Question counter label
                        Text(
                          'Question ${quizState.currentQuestionIndex + 1} of ${widget.questions.length}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Question card
                        _QuestionCard(question: currentQuestion.question),
                        const SizedBox(height: 16),
                        // Options
                        ...List.generate(
                          currentQuestion.options.length,
                          (index) => _OptionTile(
                            question: currentQuestion,
                            index: index,
                            selectedAnswerIndex: quizState.selectedAnswerIndex,
                            hasAnswered: quizState.hasAnswered,
                            onSelectAnswer: (answerIndex) {
                              ref
                                  .read(quizStateNotifier.notifier)
                                  .selectAnswer(answerIndex);
                            },
                          ),
                        ),
                        // Explanation
                        if (quizState.hasAnswered) ...[
                          const SizedBox(height: 16),
                          _ExplanationCard(
                            explanation: currentQuestion.explanation,
                            isCorrect: quizState.selectedAnswerIndex ==
                                currentQuestion.correctAnswerIndex,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Next button
            if (quizState.hasAnswered)
              _NextButtonBar(
                isLast: quizState.currentQuestionIndex >=
                    widget.questions.length - 1,
                onNext: () {
                  ref.read(quizStateNotifier.notifier).nextQuestion();
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Private widgets
// ============================================================================

class _SimpleAppBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _SimpleAppBar({
    required this.title,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderLight,
                      width: 0.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.chevron_left_rounded,
                    color: AppColors.textPrimary,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          Text(
            title,
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizProgressStrip extends StatelessWidget {
  final int current;
  final int total;

  const _QuizProgressStrip({
    required this.current,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    if (total == 0) return const SizedBox.shrink();

    final progress = (current + 1) / total;
    final segmentCount = total < 5 ? total : 5;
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
              margin: EdgeInsets.only(
                right: index == segmentCount - 1 ? 0 : 6,
              ),
              decoration: BoxDecoration(
                color: isFilled ? AppColors.amber : AppColors.borderLight,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final String question;

  const _QuestionCard({required this.question});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        alignment: Alignment.center,
        children: [
          const CardBubbleDecoration(),
          SizedBox(
            width: double.infinity,
            height: 130,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'QUESTION',
                  style: AppTextStyles.eyebrow.copyWith(
                    color: AppColors.textMutedDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  question,
                  style: AppTheme.japaneseText.copyWith(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryInv,
                    height: 1.25,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.question,
    required this.index,
    required this.selectedAnswerIndex,
    required this.hasAnswered,
    required this.onSelectAnswer,
  });

  final QuizQuestion question;
  final int index;
  final int? selectedAnswerIndex;
  final bool hasAnswered;
  final ValueChanged<int> onSelectAnswer;

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedAnswerIndex == index;
    final isCorrect = index == question.correctAnswerIndex;

    Color bgColor = AppColors.surfaceLight;
    Color borderColor = AppColors.borderLight;
    Color textColor = AppColors.textPrimary;
    Color letterColor = AppColors.textSecondary;
    IconData? trailingIcon;
    Color trailingIconColor = AppColors.green;

    if (hasAnswered) {
      if (isCorrect) {
        bgColor = AppColors.easyBg;
        borderColor = AppColors.easyBorder;
        textColor = AppColors.easyColor;
        letterColor = AppColors.easyColor;
        trailingIcon = Icons.check_circle_rounded;
        trailingIconColor = AppColors.easyColor;
      } else if (isSelected) {
        bgColor = AppColors.hardBg;
        borderColor = AppColors.hardBorder;
        textColor = AppColors.hardColor;
        letterColor = AppColors.hardColor;
        trailingIcon = Icons.cancel_rounded;
        trailingIconColor = AppColors.hardColor;
      } else {
        textColor = AppColors.textSecondary;
      }
    } else if (isSelected) {
      bgColor = AppColors.surfaceWhite;
      borderColor = AppColors.borderLight;
    }

    final optionPrefix = String.fromCharCode(65 + index);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: hasAnswered ? null : () => onSelectAnswer(index),
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: hasAnswered && (isCorrect || isSelected) ? 1.5 : 0.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor, width: 0.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    optionPrefix,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: letterColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    question.options[index],
                    style: AppTheme.bodyLarge.copyWith(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: textColor,
                      fontSize: 15,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                if (trailingIcon != null)
                  Icon(trailingIcon, color: trailingIconColor, size: 22)
                else
                  const Icon(
                    Icons.circle_outlined,
                    color: AppColors.borderLight,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  final String explanation;
  final bool isCorrect;

  const _ExplanationCard({
    required this.explanation,
    required this.isCorrect,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isCorrect ? AppColors.easyBg : AppColors.hardBg;
    final border = isCorrect ? AppColors.easyBorder : AppColors.hardBorder;
    final color = isCorrect ? AppColors.easyColor : AppColors.hardColor;
    final icon = isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded;
    final label = isCorrect ? 'Correct!' : 'Incorrect';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTextStyles.titleMedium.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            explanation,
            style: AppTheme.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              height: 1.5,
              fontSize: 14,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _NextButtonBar extends StatelessWidget {
  final bool isLast;
  final VoidCallback onNext;

  const _NextButtonBar({required this.isLast, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: const BoxDecoration(
        color: AppColors.pageBg,
        border: Border(
          top: BorderSide(color: AppColors.borderLight, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.surfaceDark,
              foregroundColor: AppColors.textPrimaryInv,
              elevation: 0,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isLast
                      ? Icons.flag_rounded
                      : Icons.arrow_forward_rounded,
                  size: 20,
                  color: AppColors.textPrimaryInv,
                ),
                const SizedBox(width: 8),
                Text(
                  isLast ? 'Finish Quiz' : 'Next Question',
                  style: AppTheme.bodyLarge.copyWith(
                    color: AppColors.textPrimaryInv,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: 0,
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

class _WarmButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;

  const _WarmButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isPrimary = true,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isPrimary ? AppColors.surfaceDark : AppColors.surfaceLight;
    final fg = isPrimary ? AppColors.textPrimaryInv : AppColors.textPrimary;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTheme.bodyLarge.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 15,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
