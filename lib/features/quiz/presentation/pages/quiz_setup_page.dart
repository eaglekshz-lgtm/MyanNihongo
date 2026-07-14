import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../../../core/widgets/responsive_content_rail.dart';
import '../../data/providers/quiz_setup_provider.dart';
import '../../domain/models/vocabulary_quiz_args.dart';
import '../widgets/jlpt_level_selector.dart';
import '../widgets/no_vocabulary_warning.dart';
import '../widgets/question_count_selector.dart';
import '../widgets/start_quiz_button.dart';

Color _quizAccentFor(BuildContext context) {
  return context.premiumColors.accent;
}

Color _quizSelectedSurfaceFor(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final palette = context.premiumColors;
  final selectedTintAlpha = colorScheme.brightness == Brightness.dark
      ? 0.18
      : 0.08;
  return Color.alphaBlend(
    palette.accent.withValues(alpha: selectedTintAlpha),
    palette.panelElevated,
  );
}

Color _quizSelectedBorderFor(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final accent = context.premiumColors.accent;
  return colorScheme.brightness == Brightness.dark
      ? accent.withValues(alpha: 0.36)
      : accent.withValues(alpha: 0.24);
}

Color _quizSelectedTextFor(BuildContext context) {
  return context.premiumColors.accent;
}

String _quizTypeGlyph(QuizType quizType) {
  return quizType == QuizType.kanjiToHiragana ? '漢' : 'あ';
}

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
    final canStartQuiz =
        maxQuestions != null && maxQuestions > 0 && effectiveQuestionCount > 0;
    final surfacePalette = homePremiumPaletteOf(context);
    final l10n = context.l10n;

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
        backgroundColor: surfacePalette.ink,
        appBar: AppBar(title: Text(l10n.takeQuiz)),
        body: PremiumAtmosphere(
          palette: surfacePalette,
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                    child: ResponsiveContentRail(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _QuizSummaryCard(
                            selectedLevel:
                                setupState.selectedLevel?.code ?? l10n.all,
                            questionCount: effectiveQuestionCount,
                            availableWords: maxQuestions,
                            isLoading: isCountLoading,
                            quizType: setupState.quizType,
                          ),
                          const SizedBox(height: 18),
                          PremiumSectionLabel(l10n.chooseLevel),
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
                          PremiumSectionLabel(l10n.testType),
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
                            _QuizCountStatusCard(
                              icon: Icons.hourglass_top_rounded,
                              title: l10n.checkingVocabulary,
                              message: l10n.testWordsLoading,
                              tone: _QuizStatusTone.info,
                            )
                          else if (hasCountError)
                            _QuizCountStatusCard(
                              icon: Icons.error_outline_rounded,
                              title: l10n.couldNotLoadTestWords,
                              message: l10n.tryAnotherLevel,
                              tone: _QuizStatusTone.error,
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
                StartQuizButton(
                  isEnabled: canStartQuiz,
                  isLoading: isCountLoading,
                  onPressed: () {
                    if (!canStartQuiz) return;

                    Navigator.pushNamed(
                      context,
                      RouteNames.vocabularyQuiz,
                      arguments: VocabularyQuizArgs(
                        level: setupState.selectedLevel?.code ?? 'all',
                        wordType: null,
                        numberOfQuestions: effectiveQuestionCount,
                        showBurmeseMeaning: setupState.showBurmeseMeaning,
                        quizType: setupState.quizType.code,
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
    final availableLabel = isLoading
        ? '...'
        : resolvedAvailableWords.toString();
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;
    final summaryBorder = palette.border.withValues(alpha: 0.82);
    final levelTextColor = colorScheme.brightness == Brightness.dark
        ? palette.text.withValues(alpha: 0.92)
        : palette.textSoft;
    final levelSubtitleColor = colorScheme.brightness == Brightness.dark
        ? palette.textSoft.withValues(alpha: 0.86)
        : palette.textMuted;
    final l10n = context.l10n;

    return PremiumPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      radius: 18,
      color: palette.panel,
      borderColor: colorScheme.brightness == Brightness.dark
          ? palette.accent.withValues(alpha: 0.24)
          : palette.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _quizAccentFor(context),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.vocabularyQuizUpper,
                style: AppTextStyles.eyebrow.copyWith(
                  color: palette.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                selectedLevel,
                style: AppTextStyles.headingLarge.copyWith(
                  color: levelTextColor,
                  fontSize: 29,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.quizTypeDisplayName(quizType),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: levelSubtitleColor,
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
              color: colorScheme.brightness == Brightness.dark
                  ? palette.panelElevated.withValues(alpha: 0.70)
                  : colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: summaryBorder, width: 1),
            ),
            child: Row(
              children: [
                _QuizMetric(value: '$questionCount', label: l10n.questions),
                _MetricDivider(color: summaryBorder),
                _QuizMetric(value: availableLabel, label: l10n.available),
              ],
            ),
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
    final palette = context.premiumColors;
    final accent = _quizAccentFor(context);

    return Container(
      constraints: const BoxConstraints(minWidth: 88),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: palette.panelSoft.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QuizTypeGlyphIcon(quizType: quizType, color: accent, size: 15),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.l10n.mode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.text,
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
  const _MetricDivider({this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: double.infinity,
      color: color ?? context.premiumColors.border,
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
              color: context.premiumColors.text,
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
              color: context.premiumColors.textMuted,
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

enum _QuizStatusTone { info, success, error }

class _QuizCountStatusCard extends StatelessWidget {
  const _QuizCountStatusCard({
    required this.icon,
    required this.title,
    required this.message,
    this.tone = _QuizStatusTone.success,
  });

  final IconData icon;
  final String title;
  final String message;
  final _QuizStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = switch (tone) {
      _QuizStatusTone.info => palette.accent,
      _QuizStatusTone.success => colorScheme.success,
      _QuizStatusTone.error => colorScheme.error,
    };
    final statusBackground = switch (tone) {
      _QuizStatusTone.info => palette.accent.withValues(
        alpha: colorScheme.brightness == Brightness.dark ? 0.14 : 0.10,
      ),
      _QuizStatusTone.success => colorScheme.successMuted,
      _QuizStatusTone.error => colorScheme.errorMuted,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: statusBackground,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: statusColor.withValues(alpha: 0.18)),
            ),
            child: Icon(icon, color: statusColor, size: 21),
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
                    color: context.premiumColors.text,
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
                    color: context.premiumColors.textMuted,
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
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final accent = _quizAccentFor(context);
    final selectedSurface = _quizSelectedSurfaceFor(context);
    final selectedBorder = _quizSelectedBorderFor(context);
    final selectedText = _quizSelectedTextFor(context);

    return Column(
      children: [
        Container(
          height: 62,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: palette.panel.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.border, width: 0.8),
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
                        color: selectedSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: selectedBorder, width: 0.8),
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.brightness == Brightness.dark
                                ? colorScheme.shadow.withValues(alpha: 0.12)
                                : palette.accent.withValues(alpha: 0.08),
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

                      return Expanded(
                        child: Material(
                          color: Theme.of(context).colorScheme.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: () => onChanged(type),
                            borderRadius: BorderRadius.circular(14),
                            splashColor: accent.withValues(alpha: 0.10),
                            highlightColor: accent.withValues(alpha: 0.04),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _QuizTypeGlyphIcon(
                                    quizType: type,
                                    color: isSelected
                                        ? selectedText
                                        : palette.textMuted,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    context.l10n.quizTypeShortLabel(type),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.titleMedium.copyWith(
                                      color: isSelected
                                          ? selectedText
                                          : palette.textMuted,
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
    final palette = context.premiumColors;
    final accent = _quizAccentFor(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(
                alpha:
                    Theme.of(context).colorScheme.brightness == Brightness.dark
                    ? 0.14
                    : 0.12,
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: accent.withValues(alpha: 0.18)),
            ),
            child: _QuizTypeGlyphIcon(
              quizType: quizType,
              color: accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.quizTypeDisplayName(quizType),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(
                    color: context.premiumColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 33,
                  child: Text(
                    context.l10n.quizTypeDescription(quizType),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodySmall.copyWith(
                      color: context.premiumColors.textMuted,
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

class _QuizTypeGlyphIcon extends StatelessWidget {
  const _QuizTypeGlyphIcon({
    required this.quizType,
    required this.color,
    required this.size,
  });

  final QuizType quizType;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Text(
          _quizTypeGlyph(quizType),
          textAlign: TextAlign.center,
          style: AppTheme.japaneseText.copyWith(
            color: color,
            fontSize: size,
            fontWeight: FontWeight.w800,
            height: 1,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}
