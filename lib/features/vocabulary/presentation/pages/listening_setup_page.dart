import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/enums/app_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../../../core/widgets/responsive_content_rail.dart';
import '../../../quiz/presentation/widgets/question_count_selector.dart';
import '../../data/providers/vocabulary_provider.dart';

class ListeningSetupPage extends ConsumerStatefulWidget {
  const ListeningSetupPage({super.key});

  @override
  ConsumerState<ListeningSetupPage> createState() => _ListeningSetupPageState();
}

class _ListeningSetupPageState extends ConsumerState<ListeningSetupPage> {
  static const int _defaultQuestionCount = 10;

  JlptLevel _selectedLevel = JlptLevel.n5;
  int _selectedQuestionCount = _defaultQuestionCount;
  bool _didExtractArgs = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didExtractArgs) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    final initialCode = switch (args) {
      ListeningModeArgs(:final level) => level,
      final String value => value,
      _ => null,
    };
    _selectedLevel = _levelFromCode(initialCode) ?? JlptLevel.n5;
    if (args is ListeningModeArgs) {
      _selectedQuestionCount = max(1, args.numberOfQuestions);
    }
    _didExtractArgs = true;
  }

  @override
  Widget build(BuildContext context) {
    final countAsync = ref.watch(
      vocabularyCountByLevelProvider(_selectedLevel.code),
    );
    final availableWords = countAsync.valueOrNull;
    final isLoading = countAsync.isLoading && availableWords == null;
    final hasError = countAsync.hasError && availableWords == null;
    final readyQuestionCount = availableWords == null
        ? _selectedQuestionCount
        : availableWords == 0
        ? _selectedQuestionCount
        : _selectedQuestionCount.clamp(1, availableWords).toInt();
    final canStart = availableWords != null && availableWords > 0;
    final surfacePalette = homePremiumPaletteOf(context);
    final l10n = context.l10n;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: AppTheme.interFontFamily,
          fontFamilyFallback: AppTheme.appFontFallback,
        ),
      ),
      child: Scaffold(
        backgroundColor: surfacePalette.ink,
        appBar: AppBar(title: Text(l10n.practiceListening)),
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
                          _ListeningSummaryCard(
                            selectedLevel: _selectedLevel.code,
                            questionCount: readyQuestionCount,
                            availableWords: availableWords,
                            isLoading: isLoading,
                          ),
                          const SizedBox(height: 18),
                          PremiumSectionLabel(l10n.chooseLevel),
                          const SizedBox(height: 10),
                          _ListeningLevelSelector(
                            selectedLevel: _selectedLevel,
                            onSelected: (level) {
                              if (level == _selectedLevel) return;
                              setState(() {
                                _selectedLevel = level;
                                _selectedQuestionCount = _defaultQuestionCount;
                              });
                            },
                          ),
                          const SizedBox(height: 18),
                          if (isLoading)
                            _ListeningStatusCard(
                              icon: Icons.hourglass_top_rounded,
                              title: l10n.checkingVocabulary,
                              message: l10n.listeningWordsLoading,
                              tone: _ListeningStatusTone.info,
                            )
                          else if (hasError)
                            _ListeningStatusCard(
                              icon: Icons.error_outline_rounded,
                              title: l10n.couldNotLoadListeningWords,
                              message: l10n.tryAnotherLevel,
                              tone: _ListeningStatusTone.error,
                            )
                          else if (!canStart)
                            _ListeningStatusCard(
                              icon: Icons.hearing_disabled_rounded,
                              title: l10n.noListeningWordsYet,
                              message: l10n.noListeningWordsForLevel(
                                _selectedLevel.code,
                              ),
                              tone: _ListeningStatusTone.error,
                            )
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                QuestionCountSelector(
                                  initialValue: readyQuestionCount,
                                  maxQuestions: availableWords,
                                  onValueChanged: (value) {
                                    setState(
                                      () => _selectedQuestionCount = value,
                                    );
                                  },
                                ),
                                const SizedBox(height: 18),
                                _ListeningStatusCard(
                                  icon: Icons.hearing_rounded,
                                  title: l10n.listeningDrill(
                                    readyQuestionCount,
                                  ),
                                  message: l10n.listenToEachJapaneseWord,
                                  tone: _ListeningStatusTone.success,
                                ),
                              ],
                            ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                ),
                _StartListeningButton(
                  isEnabled: canStart,
                  isLoading: isLoading,
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      RouteNames.listeningMode,
                      arguments: ListeningModeArgs(
                        level: _selectedLevel.code,
                        numberOfQuestions: readyQuestionCount,
                        availableWordCount: availableWords,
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

JlptLevel? _levelFromCode(String? code) {
  if (code == null) return null;
  final normalizedCode = code.trim().toUpperCase();
  for (final level in JlptLevel.values) {
    if (level.code == normalizedCode) return level;
  }
  return null;
}

class _ListeningSummaryCard extends StatelessWidget {
  const _ListeningSummaryCard({
    required this.selectedLevel,
    required this.questionCount,
    required this.availableWords,
    required this.isLoading,
  });

  final String selectedLevel;
  final int questionCount;
  final int? availableWords;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;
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
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.listeningPracticeUpper,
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
                  l10n.listenAndChoose,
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
              const _ListeningModePill(),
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
                _ListeningMetric(
                  value: '$questionCount',
                  label: l10n.questions,
                ),
                _MetricDivider(color: summaryBorder),
                _ListeningMetric(value: availableLabel, label: l10n.available),
                _MetricDivider(color: summaryBorder),
                _ListeningMetric(value: coverageLabel, label: l10n.coverage),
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
                        color: palette.accent,
                        backgroundColor: palette.border.withValues(alpha: 0.72),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 142,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      isLoading
                          ? l10n.loadingWords
                          : resolvedAvailableWords == 0
                          ? l10n.noWordsYet
                          : l10n.questionOfWords(
                              questionCount: questionCount,
                              totalWords: resolvedAvailableWords,
                            ),
                      maxLines: 1,
                      textAlign: TextAlign.right,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: palette.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        height: 1,
                      ),
                    ),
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

class _ListeningModePill extends StatelessWidget {
  const _ListeningModePill();

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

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
          Icon(Icons.hearing_rounded, color: palette.accent, size: 15),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.l10n.audio,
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
  const _MetricDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: double.infinity, color: color);
  }
}

class _ListeningMetric extends StatelessWidget {
  const _ListeningMetric({required this.value, required this.label});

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

class _ListeningLevelSelector extends StatelessWidget {
  const _ListeningLevelSelector({
    required this.selectedLevel,
    required this.onSelected,
  });

  final JlptLevel selectedLevel;
  final ValueChanged<JlptLevel> onSelected;

  static const _levels = [
    _ListeningLevelOption(JlptLevel.n5, 'N5', 'Beg'),
    _ListeningLevelOption(JlptLevel.n4, 'N4', 'Elem'),
    _ListeningLevelOption(JlptLevel.n3, 'N3', 'Mid'),
    _ListeningLevelOption(JlptLevel.n2, 'N2', 'Adv'),
    _ListeningLevelOption(JlptLevel.n1, 'N1', 'Pro'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final selectedIndex = _levels.indexWhere(
      (level) => level.level == selectedLevel,
    );
    final safeSelectedIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return Container(
      height: 66,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: palette.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / _levels.length;

          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                left: safeSelectedIndex * tabWidth + 1,
                top: 0,
                width: tabWidth - 2,
                height: constraints.maxHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: palette.borderStrong.withValues(alpha: 0.34),
                      width: 0.8,
                    ),
                    color: palette.accent,
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.shadow.withValues(
                          alpha:
                              Theme.of(context).colorScheme.brightness ==
                                  Brightness.dark
                              ? 0.22
                              : 0.08,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: _levels.map((level) {
                  final isSelected = level.level == selectedLevel;
                  const selectedPrimary = Color(0xFFFFFFFF);
                  const selectedSecondary = Color(0xD9FFFFFF);

                  return Expanded(
                    child: Material(
                      color: Theme.of(context).colorScheme.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: isSelected
                            ? null
                            : () => onSelected(level.level),
                        borderRadius: BorderRadius.circular(14),
                        splashColor: palette.accent.withValues(alpha: 0.10),
                        highlightColor: palette.accent.withValues(alpha: 0.04),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              style: AppTheme.titleLarge.copyWith(
                                color: isSelected
                                    ? selectedPrimary
                                    : palette.textMuted,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                height: 1,
                              ),
                              child: Text(
                                level.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              style: AppTheme.bodySmall.copyWith(
                                color: isSelected
                                    ? selectedSecondary
                                    : palette.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0,
                                height: 1,
                              ),
                              child: Text(
                                isSelected
                                    ? context.l10n.active
                                    : context.l10n.listeningLevelTabDescription(
                                        level.label,
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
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
    );
  }
}

class _ListeningLevelOption {
  const _ListeningLevelOption(this.level, this.label, this.description);

  final JlptLevel level;
  final String label;
  final String description;
}

enum _ListeningStatusTone { info, success, error }

class _ListeningStatusCard extends StatelessWidget {
  const _ListeningStatusCard({
    required this.icon,
    required this.title,
    required this.message,
    this.tone = _ListeningStatusTone.success,
  });

  final IconData icon;
  final String title;
  final String message;
  final _ListeningStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = switch (tone) {
      _ListeningStatusTone.info => palette.accent,
      _ListeningStatusTone.success => colorScheme.success,
      _ListeningStatusTone.error => colorScheme.error,
    };
    final statusBackground = switch (tone) {
      _ListeningStatusTone.info => palette.accent.withValues(
        alpha: colorScheme.brightness == Brightness.dark ? 0.14 : 0.10,
      ),
      _ListeningStatusTone.success => colorScheme.successMuted,
      _ListeningStatusTone.error => colorScheme.errorMuted,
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
                    color: palette.text,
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
                    color: palette.textMuted,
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

class _StartListeningButton extends StatelessWidget {
  const _StartListeningButton({
    required this.isEnabled,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isEnabled;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final background = isEnabled ? palette.accent : palette.panelSoft;
    final foreground = isEnabled ? Colors.white : palette.textMuted;
    final borderColor = isEnabled ? palette.accent : palette.border;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: palette.panel,
        border: Border(top: BorderSide(color: palette.border, width: 0.8)),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(
              alpha: colorScheme.brightness == Brightness.dark ? 0.20 : 0.06,
            ),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ResponsiveContentRail(
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: isEnabled ? onPressed : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: background,
                disabledBackgroundColor: background,
                foregroundColor: foreground,
                disabledForegroundColor: foreground,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: borderColor),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isLoading
                        ? Icons.hourglass_top_rounded
                        : Icons.play_arrow_rounded,
                    color: foreground,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isLoading
                        ? context.l10n.loadingWordsEllipsis
                        : isEnabled
                        ? context.l10n.startListening
                        : context.l10n.noListeningWordsAvailable,
                    style: AppTheme.bodyLarge.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
