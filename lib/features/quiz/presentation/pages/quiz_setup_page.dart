import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../data/providers/quiz_setup_provider.dart';
import '../../data/providers/vocabulary_quiz_controller.dart';
import '../../domain/models/vocabulary_quiz_args.dart';
import '../widgets/jlpt_level_selector.dart';
import '../widgets/no_vocabulary_warning.dart';
import '../widgets/question_count_selector.dart';
import '../widgets/start_quiz_button.dart';

class QuizSetupPage extends ConsumerWidget {
  const QuizSetupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setupState = ref.watch(quizSetupProvider);
    final countAsync = ref.watch(
      quizAvailableCountProvider(setupState.selectedLevel?.code),
    );
    ref.watch(prefetchQuizAvailableCountsProvider);

    final maxQuestions = countAsync.valueOrNull;
    final isCountLoading = countAsync.isLoading && maxQuestions == null;
    final hasCountError = countAsync.hasError && maxQuestions == null;
    final effectiveQuestionCount = maxQuestions == null
        ? setupState.numberOfQuestions
        : maxQuestions == 0
        ? setupState.numberOfQuestions
        : setupState.numberOfQuestions.clamp(1, maxQuestions);
    final quizConfig = maxQuestions != null && maxQuestions > 0
        ? VocabularyQuizConfig(
            level: setupState.selectedLevel?.code ?? 'all',
            numberOfQuestions: effectiveQuestionCount,
            showBurmeseMeaning: setupState.showBurmeseMeaning,
            quizType: setupState.quizType.code,
          )
        : null;
    final quizSessionAsync = quizConfig == null
        ? null
        : ref.watch(vocabularyQuizControllerProvider(quizConfig));
    final isQuizPreparing =
        quizSessionAsync != null &&
        !quizSessionAsync.hasValue &&
        !quizSessionAsync.hasError;
    final hasQuizError = quizSessionAsync?.hasError ?? false;
    final isQuizReady =
        quizSessionAsync?.valueOrNull?.questions.isNotEmpty ?? false;

    if (maxQuestions != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(quizSetupProvider.notifier)
            .adjustQuestionsForMaxAvailable(maxQuestions);
      });
    }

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
            child: Column(
              children: [
                _QuizSetupAppBar(onBack: () => Navigator.of(context).pop()),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _QuizSummaryCard(
                              selectedLevel:
                                  setupState.selectedLevel?.code ?? 'All',
                              questionCount: effectiveQuestionCount,
                              availableWords: maxQuestions,
                              isLoading: isCountLoading,
                              quizType: setupState.quizType,
                            ),
                            const SizedBox(height: 18),
                            const _SectionLabel('Choose Level'),
                            const SizedBox(height: 10),
                            JlptLevelSelector(
                              selectedLevel: setupState.selectedLevel,
                              onSelected: (level) {
                                if (level == setupState.selectedLevel) {
                                  return;
                                }

                                final notifier = ref.read(
                                  quizSetupProvider.notifier,
                                );
                                notifier.setLevel(level);
                                notifier.resetQuestionCountToDefault();
                              },
                            ),
                            const SizedBox(height: 18),
                            const _SectionLabel('Quiz Type'),
                            const SizedBox(height: 10),
                            _QuizTypeSelector(
                              selectedQuizType: setupState.quizType,
                              onChanged: (value) {
                                ref
                                    .read(quizSetupProvider.notifier)
                                    .setQuizType(value);
                              },
                            ),
                            const SizedBox(height: 18),
                            if (isCountLoading)
                              const _QuizCountStatusCard(
                                icon: Icons.hourglass_top_rounded,
                                title: 'Checking vocabulary',
                                message:
                                    'Quiz words are loading in the background.',
                              )
                            else if (hasCountError)
                              const _QuizCountStatusCard(
                                icon: Icons.error_outline_rounded,
                                title: 'Could not load quiz words',
                                message:
                                    'Try another level or come back in a moment.',
                              )
                            else if (hasQuizError)
                              const _QuizCountStatusCard(
                                icon: Icons.error_outline_rounded,
                                title: 'Could not prepare quiz',
                                message:
                                    'Try another level or come back in a moment.',
                              )
                            else if (maxQuestions == 0)
                              NoVocabularyWarning(
                                selectedLevel: setupState.selectedLevel,
                              )
                            else
                              QuestionCountSelector(
                                initialValue: effectiveQuestionCount,
                                maxQuestions: maxQuestions!,
                                onValueChanged: (value) {
                                  ref
                                      .read(quizSetupProvider.notifier)
                                      .setNumberOfQuestions(value);
                                },
                              ),
                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                StartQuizButton(
                  isEnabled: isQuizReady && effectiveQuestionCount > 0,
                  isLoading: isCountLoading || isQuizPreparing,
                  onPressed: () {
                    if (quizConfig == null) return;

                    Navigator.pushNamed(
                      context,
                      RouteNames.vocabularyQuiz,
                      arguments: VocabularyQuizArgs(
                        level: quizConfig.level,
                        wordType: null,
                        numberOfQuestions: quizConfig.numberOfQuestions,
                        showBurmeseMeaning: quizConfig.showBurmeseMeaning,
                        quizType: quizConfig.quizType,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuizSetupAppBar extends StatelessWidget {
  const _QuizSetupAppBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return PremiumAppBar(title: 'Quiz setup', onBack: onBack);
  }
}

class _QuizSummaryCard extends StatelessWidget {
  const _QuizSummaryCard({
    required this.selectedLevel,
    required this.questionCount,
    required this.availableWords,
    required this.isLoading,
    required this.quizType,
  });

  final String selectedLevel;
  final int questionCount;
  final int? availableWords;
  final bool isLoading;
  final QuizType quizType;

  @override
  Widget build(BuildContext context) {
    final resolvedAvailableWords = availableWords ?? 0;
    final progressValue = resolvedAvailableWords == 0
        ? 0.0
        : (questionCount / resolvedAvailableWords).clamp(0.0, 1.0);
    final availableLabel = isLoading
        ? '...'
        : resolvedAvailableWords.toString();
    final coverageLabel = isLoading
        ? '...'
        : resolvedAvailableWords == 0
        ? '0%'
        : '${(progressValue * 100).round()}%';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: PremiumColors.panelElevated,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: PremiumColors.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VOCABULARY QUIZ',
            style: AppTextStyles.eyebrow.copyWith(
              color: AppColors.textMutedDark,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
              height: 1,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                selectedLevel,
                style: AppTextStyles.headingLarge.copyWith(
                  color: AppColors.textPrimaryInv,
                  fontSize: 29,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  quizType.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _QuizModePill(quizType: quizType),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            height: 62,
            decoration: BoxDecoration(
              color: PremiumColors.ink.withValues(alpha: 0.54),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PremiumColors.border, width: 0.8),
            ),
            child: Row(
              children: [
                _QuizMetric(value: '$questionCount', label: 'Questions'),
                const _MetricDivider(),
                _QuizMetric(value: availableLabel, label: 'Available'),
                const _MetricDivider(),
                _QuizMetric(value: coverageLabel, label: 'Coverage'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progressValue),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 5,
                        color: AppColors.amber,
                        backgroundColor: PremiumColors.panelSoft,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 118,
                child: Text(
                  isLoading
                      ? 'Loading words'
                      : resolvedAvailableWords == 0
                      ? 'No words yet'
                      : '$questionCount of $resolvedAvailableWords words',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.textMutedDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuizModePill extends StatelessWidget {
  const _QuizModePill({required this.quizType});

  final QuizType quizType;

  @override
  Widget build(BuildContext context) {
    final icon = quizType == QuizType.kanjiToHiragana
        ? Icons.text_fields_rounded
        : Icons.translate_rounded;

    return Container(
      constraints: const BoxConstraints(minWidth: 88),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: PremiumColors.panelSoft.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: PremiumColors.border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.amber, size: 15),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Mode',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimaryInv,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: double.infinity,
      color: PremiumColors.border,
    );
  }
}

class _QuizMetric extends StatelessWidget {
  const _QuizMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.textPrimaryInv,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMutedDark,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppTextStyles.eyebrow.copyWith(
        color: PremiumColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
        height: 1,
      ),
    );
  }
}

class _QuizCountStatusCard extends StatelessWidget {
  const _QuizCountStatusCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PremiumColors.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PremiumColors.border, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.greenLight.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: AppColors.greenLight.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(icon, color: AppColors.green, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: PremiumColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: PremiumColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizTypeSelector extends StatelessWidget {
  const _QuizTypeSelector({
    required this.selectedQuizType,
    required this.onChanged,
  });

  final QuizType selectedQuizType;
  final ValueChanged<QuizType> onChanged;

  @override
  Widget build(BuildContext context) {
    final selectedIndex = QuizType.values.indexOf(selectedQuizType);

    return Column(
      children: [
        Container(
          height: 62,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: PremiumColors.panel.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: PremiumColors.border, width: 0.8),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / QuizType.values.length;

              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    left: selectedIndex * tabWidth + 1,
                    top: 0,
                    width: tabWidth - 2,
                    height: constraints.maxHeight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: PremiumColors.panelElevated,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.surfaceDark.withValues(
                              alpha: 0.12,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: QuizType.values.map((type) {
                      final isSelected = type == selectedQuizType;
                      final icon = type == QuizType.kanjiToHiragana
                          ? Icons.text_fields_rounded
                          : Icons.translate_rounded;

                      return Expanded(
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: () => onChanged(type),
                            borderRadius: BorderRadius.circular(14),
                            splashColor: AppColors.green.withValues(
                              alpha: 0.10,
                            ),
                            highlightColor: AppColors.green.withValues(
                              alpha: 0.04,
                            ),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    icon,
                                    color: isSelected
                                        ? AppColors.amber
                                        : AppColors.textSecondary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    type == QuizType.kanjiToHiragana
                                        ? 'Kanji'
                                        : 'Hiragana',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.titleMedium.copyWith(
                                      color: isSelected
                                          ? PremiumColors.text
                                          : PremiumColors.textMuted,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _QuizTypeDescriptionCard(quizType: selectedQuizType),
      ],
    );
  }
}

class _QuizTypeDescriptionCard extends StatelessWidget {
  const _QuizTypeDescriptionCard({required this.quizType});

  final QuizType quizType;

  @override
  Widget build(BuildContext context) {
    final icon = quizType == QuizType.kanjiToHiragana
        ? Icons.text_fields_rounded
        : Icons.translate_rounded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PremiumColors.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PremiumColors.border, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.greenLight.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: AppColors.greenLight.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(icon, color: AppColors.green, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quizType.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(
                    color: PremiumColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 33,
                  child: Text(
                    quizType.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodySmall.copyWith(
                      color: PremiumColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
