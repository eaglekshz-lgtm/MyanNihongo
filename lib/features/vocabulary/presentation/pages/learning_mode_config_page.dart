import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/routes/arguments/learning_mode_config_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../../../core/widgets/responsive_content_rail.dart';
import '../../data/models/block_progress_model.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../domain/services/learning_block_ids.dart';

/// Configuration constants for better maintenance
const int kDefaultBlockSize = 20; // Fixed size of each block (always 20 words)
const int _chapterWordCount = 200;
const String _settingsDisplayFont = AppTheme.interFontFamily;
const String _settingsTextFont = AppTheme.interFontFamily;
const List<String> _settingsFontFallback = AppTheme.appFontFallback;

final _learningSettingsProgressProvider = FutureProvider.family
    .autoDispose<int, String>((ref, level) async {
      ref.watch(blockProgressWatchProvider);

      // Let the level selector paint before scanning progress boxes. The boxes
      // are in-memory, but with hundreds of saved words this should not run
      // inside the same frame as the tap handling build.
      await Future<void>.delayed(Duration.zero);

      final blockProgressBox = ref.read(blockProgressBoxProvider);
      final normalizedLevel = level.toUpperCase();

      return blockProgressBox.values
          .where(
            (progress) =>
                progress.level.toUpperCase() == normalizedLevel &&
                LearningBlockIds.ownsBlockId(progress.blockId),
          )
          .fold<int>(0, (sum, progress) => sum + progress.completedWords);
    });

final _learningSettingsCountWarmupProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  await Future<void>.delayed(Duration.zero);

  for (final level in AppConstants.jlptLevels) {
    try {
      await ref.read(vocabularyCountByLevelProvider(level).future);
    } catch (_) {
      // Best-effort warmup only. The selected level count provider still owns
      // user-visible loading/fallback behavior.
    }
  }
});

final _currentStudyLevelProvider = Provider<String?>((ref) {
  ref.watch(blockProgressWatchProvider);

  final blockProgressBox = ref.read(blockProgressBoxProvider);
  final studiedBlocks = blockProgressBox.values
      .where(
        (progress) =>
            LearningBlockIds.ownsBlockId(progress.blockId) &&
            (progress.completedWords > 0 ||
                progress.completionCount > 0 ||
                progress.isCompleted),
      )
      .toList();

  if (studiedBlocks.isEmpty) return null;

  studiedBlocks.sort((a, b) => b.lastStudied.compareTo(a.lastStudied));
  return studiedBlocks.first.level.toUpperCase();
});

/// Learning Mode Configuration Page
/// Allows users to configure learning settings before starting
class LearningModeConfigPage extends ConsumerStatefulWidget {
  const LearningModeConfigPage({super.key});

  @override
  ConsumerState<LearningModeConfigPage> createState() =>
      _LearningModeConfigPageState();
}

class _LearningModeConfigPageState
    extends ConsumerState<LearningModeConfigPage> {
  String? _level;
  String? _wordType;
  String? _initialStudyLevel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_level == null) {
      final routeArgs = ModalRoute.of(context)?.settings.arguments;
      final args = routeArgs is LearningModeConfigArgs ? routeArgs : null;
      _level = args?.level ?? 'N5';
      _wordType = args?.wordType;
      _initialStudyLevel = _level;
    }
  }

  Future<void> _openLearningSet(
    String level,
    String learningMode,
    _SetRange set,
  ) async {
    final prefs = ref.read(appPreferencesBoxProvider);
    unawaited(prefs.put(PreferenceKeys.selectedLevel, level));
    unawaited(prefs.put(PreferenceKeys.lastStudyLevel, level));
    unawaited(prefs.put(PreferenceKeys.lastLearningMode, learningMode));
    unawaited(prefs.put(PreferenceKeys.lastStudyStartIndex, set.startIndex));
    unawaited(prefs.put(PreferenceKeys.lastStudyBatchSize, set.wordCount));

    unawaited(
      ref
          .read(
            prefetchVocabularyRangeProvider(
              VocabularyRangeRequest(
                level: level,
                offset: set.startIndex,
                limit: set.wordCount,
                wordType: _wordType,
              ),
            ).future,
          )
          .catchError((Object error, StackTrace stackTrace) => false),
    );

    await Navigator.pushNamed(
      context,
      RouteNames.vocabularyLearning,
      arguments: VocabularyLearningArgs(
        level: level,
        wordType: _wordType,
        learningMode: learningMode,
        startIndex: set.startIndex,
        batchSize: set.wordCount,
      ),
    );

    if (!mounted) return;

    ref.invalidate(_learningSettingsProgressProvider(level));
    ref.invalidate(blockProgressProvider((level: level, wordType: null)));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final selectedLevel = _level ?? 'N5';
    final selectedLevelCode = selectedLevel.toUpperCase();
    final prefs = ref.watch(appPreferencesBoxProvider);
    final latestStudiedLevel = ref.watch(_currentStudyLevelProvider);
    final storedLastLevel = prefs.get(PreferenceKeys.lastStudyLevel);
    final storedSelectedLevel = prefs.get(PreferenceKeys.selectedLevel);
    final currentLevel = latestStudiedLevel is String
        ? latestStudiedLevel
        : storedLastLevel is String
        ? storedLastLevel.toUpperCase()
        : storedSelectedLevel is String
        ? storedSelectedLevel.toUpperCase()
        : (_initialStudyLevel ?? selectedLevel).toUpperCase();
    final isCurrentStudyLevel = currentLevel == selectedLevelCode;
    final totalWordsAsync = ref.watch(
      vocabularyCountByLevelProvider(selectedLevelCode),
    );
    ref.watch(_learningSettingsCountWarmupProvider);

    final storedTotalWords = ref.watch(
      storedVocabularyCountByLevelProvider(selectedLevelCode),
    );
    final totalWords = totalWordsAsync.valueOrNull ?? storedTotalWords ?? 0;
    final learnedWords =
        ref
            .watch(_learningSettingsProgressProvider(selectedLevel))
            .valueOrNull ??
        0;
    final streakStats = ref.watch(streakStatsProvider);
    final surfacePalette = homePremiumPaletteOf(context);
    final l10n = context.l10n;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: _settingsTextFont,
          fontFamilyFallback: _settingsFontFallback,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          fontFamily: _settingsTextFont,
          fontFamilyFallback: _settingsFontFallback,
          letterSpacing: 0,
        ),
        child: Scaffold(
          backgroundColor: surfacePalette.ink,
          appBar: AppBar(title: Text(l10n.studyVocabulary)),
          body: PremiumAtmosphere(
            palette: surfacePalette,
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                      child: ResponsiveContentRail(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _CurrentStudyCard(
                              level: selectedLevelCode,
                              totalWords: totalWords,
                              learnedWords: learnedWords,
                              streak: streakStats.currentStreak,
                              isCurrentStudyLevel: isCurrentStudyLevel,
                            ),
                            const SizedBox(height: 18),
                            PremiumSectionLabel(l10n.chooseLevel),
                            const SizedBox(height: 10),
                            _LevelSelector(
                              selectedLevel: selectedLevel,
                              currentLevel: currentLevel,
                              onLevelSelected: (level) {
                                if (level.toUpperCase() == selectedLevelCode) {
                                  return;
                                }

                                AppLogger.data(
                                  'Selected learning settings level: $level',
                                  operation: 'UPDATE',
                                );
                                setState(() => _level = level);
                              },
                            ),
                            const SizedBox(height: 18),
                            _InlineSetList(
                              level: selectedLevel,
                              totalWords: totalWords,
                              blockSize: kDefaultBlockSize,
                              onSetSelected: (set) => _openLearningSet(
                                selectedLevel,
                                CardStyle.revealMode.code,
                                set,
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _CurrentStudyCard extends StatelessWidget {
  final String level;
  final int totalWords;
  final int learnedWords;
  final int streak;
  final bool isCurrentStudyLevel;

  const _CurrentStudyCard({
    required this.level,
    required this.totalWords,
    required this.learnedWords,
    required this.streak,
    required this.isCurrentStudyLevel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final studiedWords = learnedWords.clamp(0, totalWords).toInt();
    final remainingWords = totalWords == 0 ? 0 : totalWords - studiedWords;
    final completedPercent = totalWords == 0
        ? 0
        : ((studiedWords / totalWords) * 100).round();
    final progressValue = totalWords == 0 ? 0.0 : studiedWords / totalWords;
    final warmAccent = palette.borderStrong;
    final summaryBorder = palette.border.withValues(alpha: 0.82);
    final levelTextColor = cs.brightness == Brightness.dark
        ? palette.text.withValues(alpha: 0.92)
        : palette.textSoft;
    final levelSubtitleColor = cs.brightness == Brightness.dark
        ? palette.textSoft.withValues(alpha: 0.86)
        : palette.textMuted;
    final l10n = context.l10n;

    return PremiumPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      radius: 18,
      color: palette.panel,
      borderColor: cs.brightness == Brightness.dark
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
                  color: isCurrentStudyLevel ? palette.accent : warmAccent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isCurrentStudyLevel
                    ? l10n.currentStudyLevel
                    : l10n.selectedStudyLevel,
                style: AppTextStyles.eyebrow.copyWith(
                  fontFamily: _settingsDisplayFont,
                  fontFamilyFallback: _settingsFontFallback,
                  color: palette.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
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
                level,
                style: AppTextStyles.headingLarge.copyWith(
                  fontFamily: _settingsDisplayFont,
                  fontFamilyFallback: _settingsFontFallback,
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
                  context.l10n.levelSubtitle(level),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontFamily: _settingsDisplayFont,
                    fontFamilyFallback: _settingsFontFallback,
                    color: levelSubtitleColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _StreakPill(streak: streak),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            height: 62,
            decoration: BoxDecoration(
              color: cs.brightness == Brightness.dark
                  ? palette.panelElevated.withValues(alpha: 0.70)
                  : cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: summaryBorder, width: 1),
            ),
            child: Row(
              children: [
                _StudyMetric(value: '$studiedWords', label: l10n.studied),
                _MetricDivider(color: summaryBorder),
                _StudyMetric(value: '$remainingWords', label: l10n.remaining),
                _MetricDivider(color: summaryBorder),
                _StudyMetric(value: '$completedPercent%', label: l10n.complete),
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
                        color: progressValue >= 0.8
                            ? warmAccent
                            : palette.accent,
                        backgroundColor: cs.brightness == Brightness.light
                            ? palette.border
                            : palette.border.withValues(alpha: 0.72),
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
                      totalWords == 0
                          ? l10n.loadingWords
                          : l10n.studiedOutOfTotalWords(
                              studiedWords: studiedWords,
                              totalWords: _formatCount(totalWords),
                            ),
                      maxLines: 1,
                      textAlign: TextAlign.right,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontFamily: _settingsDisplayFont,
                        fontFamilyFallback: _settingsFontFallback,
                        color: palette.textSoft,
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

class _StreakPill extends StatelessWidget {
  final int streak;

  const _StreakPill({required this.streak});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Container(
      constraints: const BoxConstraints(minWidth: 92),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: palette.panelSoft.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            color: Theme.of(context).colorScheme.tertiary,
            size: 15,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.l10n.streakLabel(streak),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                fontFamily: _settingsDisplayFont,
                fontFamilyFallback: _settingsFontFallback,
                color: palette.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  final Color? color;

  const _MetricDivider({this.color});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Container(
      width: 1,
      height: double.infinity,
      color: color ?? palette.border,
    );
  }
}

class _StudyMetric extends StatelessWidget {
  final String value;
  final String label;

  const _StudyMetric({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              fontFamily: _settingsDisplayFont,
              fontFamilyFallback: _settingsFontFallback,
              color: palette.text,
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
              fontFamily: _settingsDisplayFont,
              fontFamilyFallback: _settingsFontFallback,
              color: palette.textMuted,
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

class _LevelSelector extends StatelessWidget {
  final String selectedLevel;
  final String currentLevel;
  final ValueChanged<String> onLevelSelected;

  const _LevelSelector({
    required this.selectedLevel,
    required this.currentLevel,
    required this.onLevelSelected,
  });

  static const _levels = [
    _LevelOption('N5', 'Start'),
    _LevelOption('N4', 'Basic'),
    _LevelOption('N3', 'Middle'),
    _LevelOption('N2', 'Upper'),
    _LevelOption('N1', 'Expert'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final selectedIndex = _levels.indexWhere(
      (level) => level.code == selectedLevel,
    );
    final safeSelectedIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return Container(
      height: 66,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: cs.brightness == Brightness.light
            ? palette.panel
            : palette.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / _levels.length;

          return Stack(
            children: [
              Row(
                children: _levels.map((level) {
                  final isCurrent = currentLevel.toUpperCase() == level.code;
                  final isSelected = selectedLevel == level.code;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: isCurrent && !isSelected
                              ? palette.accent.withValues(alpha: 0.10)
                              : Theme.of(context).colorScheme.transparent,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurrent && !isSelected
                                ? palette.accent.withValues(alpha: 0.18)
                                : Theme.of(context).colorScheme.transparent,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                left: safeSelectedIndex * tabWidth + 1,
                top: 0,
                width: tabWidth - 2,
                height: constraints.maxHeight,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(selectedLevel),
                  tween: Tween(begin: 0.98, end: 1),
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) {
                    return Transform.scale(
                      scaleY: 1 + ((1 - scale) * 0.16),
                      child: child,
                    );
                  },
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
                          color: cs.shadow.withValues(
                            alpha: cs.brightness == Brightness.dark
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
              ),
              Row(
                children: _levels.map((level) {
                  final isSelected = selectedLevel == level.code;
                  final isCurrent = currentLevel.toUpperCase() == level.code;
                  const selectedPrimary = Color(0xFFFFFFFF);
                  const selectedSecondary = Color(0xD9FFFFFF);
                  final primary = isSelected
                      ? selectedPrimary
                      : isCurrent
                      ? palette.text
                      : palette.textMuted;
                  final secondary = isSelected
                      ? selectedSecondary
                      : isCurrent
                      ? palette.textSoft
                      : palette.textMuted;

                  return Expanded(
                    child: Material(
                      color: Theme.of(context).colorScheme.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: isSelected
                            ? null
                            : () => onLevelSelected(level.code),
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
                                fontFamily: _settingsDisplayFont,
                                fontFamilyFallback: _settingsFontFallback,
                                color: primary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                height: 1,
                              ),
                              child: Text(level.code, maxLines: 1),
                            ),
                            const SizedBox(height: 4),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              style: AppTheme.bodySmall.copyWith(
                                fontFamily: _settingsDisplayFont,
                                fontFamilyFallback: _settingsFontFallback,
                                color: secondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0,
                                height: 1,
                              ),
                              child: Text(
                                isSelected
                                    ? context.l10n.selected
                                    : context.l10n.levelTabDescription(
                                        level.code,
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

class _InlineSetList extends ConsumerStatefulWidget {
  final String level;
  final int totalWords;
  final int blockSize;
  final ValueChanged<_SetRange> onSetSelected;

  const _InlineSetList({
    required this.level,
    required this.totalWords,
    required this.blockSize,
    required this.onSetSelected,
  });

  @override
  ConsumerState<_InlineSetList> createState() => _InlineSetListState();
}

class _InlineSetListState extends ConsumerState<_InlineSetList> {
  final Map<String, int> _expandedChapterByLevel = {};

  @override
  Widget build(BuildContext context) {
    final totalChapters = widget.totalWords == 0
        ? 0
        : (widget.totalWords / _chapterWordCount).ceil();
    ref.watch(blockProgressWatchProvider);
    final normalizedLevel = widget.level.toUpperCase();
    final progressList = ref
        .read(blockProgressBoxProvider)
        .values
        .where(
          (progress) =>
              progress.level.toUpperCase() == normalizedLevel &&
              (progress.wordType ?? 'all') == 'all' &&
              LearningBlockIds.ownsBlockId(progress.blockId),
        )
        .toList(growable: false);
    final progressSignature = _progressSignature(progressList);
    final chapters = _buildChapterData(
      totalWords: widget.totalWords,
      blockSize: widget.blockSize,
      progressList: progressList,
    );
    final expansionKey = widget.level;
    final expandedChapter = _expandedChapterByLevel[expansionKey] ?? -1;
    final listIdentity =
        '${widget.level}-${widget.totalWords}-$progressSignature';
    final palette = context.premiumColors;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          totalChapters == 0
              ? l10n.wordSets
              : l10n.wordSetsWithChapters(totalChapters),
          style: AppTextStyles.eyebrow.copyWith(
            fontFamily: _settingsDisplayFont,
            fontFamilyFallback: _settingsFontFallback,
            color: palette.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
            height: 1,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          l10n.completeEachSet,
          style: AppTextStyles.bodySmall.copyWith(
            fontFamily: _settingsTextFont,
            fontFamilyFallback: _settingsFontFallback,
            color: palette.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: TweenAnimationBuilder<double>(
            key: ValueKey(listIdentity),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 340),
            curve: Curves.linear,
            builder: (context, transitionValue, child) {
              return _ChapterListBody(
                chapters: chapters,
                expandedChapter: expandedChapter,
                transitionValue: transitionValue,
                onChapterToggled: (chapterNumber) {
                  setState(() {
                    _expandedChapterByLevel[expansionKey] =
                        expandedChapter == chapterNumber ? -1 : chapterNumber;
                  });
                },
                onSetSelected: widget.onSetSelected,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ChapterListBody extends StatelessWidget {
  final List<_ChapterData> chapters;
  final int expandedChapter;
  final double transitionValue;
  final ValueChanged<int> onChapterToggled;
  final ValueChanged<_SetRange> onSetSelected;

  const _ChapterListBody({
    required this.chapters,
    required this.expandedChapter,
    required this.transitionValue,
    required this.onChapterToggled,
    required this.onSetSelected,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Column(
        children: List.generate(chapters.length, (index) {
          final chapter = chapters[index];
          final isExpanded = expandedChapter == chapter.chapterNumber;

          return Padding(
            padding: EdgeInsets.only(
              bottom: index == chapters.length - 1 ? 0 : 8,
            ),
            child: _ChapterEntryTransition(
              index: index,
              value: transitionValue,
              child: _ChapterCard(
                chapter: chapter,
                isExpanded: isExpanded,
                onToggle: () => onChapterToggled(chapter.chapterNumber),
                onSetSelected: onSetSelected,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ChapterEntryTransition extends StatelessWidget {
  final int index;
  final double value;
  final Widget child;

  const _ChapterEntryTransition({
    required this.index,
    required this.value,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.045).clamp(0.0, 0.34);
    final localValue = ((value - start) / (1 - start)).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(localValue);

    return Opacity(
      opacity: 0.82 + (eased * 0.18),
      child: Transform.translate(
        offset: Offset(0, (1 - eased) * 6),
        child: child,
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  final _ChapterData chapter;
  final bool isExpanded;
  final VoidCallback onToggle;
  final ValueChanged<_SetRange> onSetSelected;

  const _ChapterCard({
    required this.chapter,
    required this.isExpanded,
    required this.onToggle,
    required this.onSetSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final isCompleted = chapter.isCompleted;
    final isActive = chapter.isActive;
    final isLocked = chapter.isLocked;
    final subtitle = _chapterSubtitle(chapter, context.l10n);
    final statusKey = isCompleted
        ? 'done'
        : isActive
        ? 'active'
        : 'locked';
    final accent = palette.accent;
    final activeTint = Color.alphaBlend(
      accent.withValues(alpha: cs.brightness == Brightness.dark ? 0.10 : 0.05),
      cs.brightness == Brightness.dark ? palette.panel : palette.panelElevated,
    );
    final completedTint = Color.alphaBlend(
      accent.withValues(alpha: cs.brightness == Brightness.dark ? 0.05 : 0.03),
      cs.brightness == Brightness.dark ? palette.panel : palette.panelElevated,
    );
    final background = isLocked
        ? palette.panel.withValues(alpha: 0.82)
        : isActive
        ? activeTint
        : isCompleted
        ? completedTint
        : palette.panel;
    final borderColor = isLocked
        ? palette.border.withValues(alpha: 0.70)
        : isActive
        ? accent.withValues(alpha: 0.42)
        : isCompleted
        ? accent.withValues(alpha: 0.18)
        : palette.border;
    final subtitleColor = isLocked
        ? palette.textMuted
        : isActive
        ? palette.textSoft
        : palette.textMuted;
    final titleColor = isLocked ? palette.textMuted : palette.text;
    final chevronColor = isLocked
        ? palette.textMuted
        : isActive
        ? accent.withValues(alpha: 0.78)
        : palette.textMuted;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: isActive ? 1.1 : 0.8),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: accent.withValues(
                    alpha: cs.brightness == Brightness.dark ? 0.14 : 0.08,
                  ),
                  blurRadius: 22,
                  spreadRadius: -14,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Opacity(
        opacity: isLocked ? 0.56 : 1,
        child: Column(
          children: [
            Material(
              color: Theme.of(context).colorScheme.transparent,
              child: InkWell(
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Row(
                    children: [
                      _ChapterLeadingIcon(
                        isCompleted: isCompleted,
                        isActive: isActive,
                        isLocked: isLocked,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.chapterTitle(chapter.chapterNumber),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontFamily: _settingsDisplayFont,
                                fontFamilyFallback: _settingsFontFallback,
                                color: titleColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: Text(
                                subtitle,
                                key: ValueKey(subtitle),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontFamily: _settingsDisplayFont,
                                  fontFamilyFallback: _settingsFontFallback,
                                  color: subtitleColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0,
                                  height: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 62,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: Tween<double>(
                                    begin: 0.96,
                                    end: 1,
                                  ).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                            child: _ChapterStatusPill(
                              key: ValueKey(statusKey),
                              isCompleted: isCompleted,
                              isActive: isActive,
                              isLocked: isLocked,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: chevronColor,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox(width: double.infinity),
              secondChild: _ChapterSetRows(
                chapter: chapter,
                onSetSelected: onSetSelected,
              ),
              crossFadeState: isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 240),
              firstCurve: Curves.easeOutCubic,
              secondCurve: Curves.easeOutCubic,
              sizeCurve: Curves.easeOutCubic,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterSetRows extends StatelessWidget {
  final _ChapterData chapter;
  final ValueChanged<_SetRange> onSetSelected;

  const _ChapterSetRows({required this.chapter, required this.onSetSelected});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final background = cs.brightness == Brightness.light
        ? (chapter.isActive
              ? Color.alphaBlend(
                  palette.accent.withValues(alpha: 0.03),
                  palette.panelElevated,
                )
              : palette.panelElevated)
        : (chapter.isActive
              ? Color.alphaBlend(
                  palette.accent.withValues(alpha: 0.06),
                  palette.panel,
                )
              : palette.panel);
    final topBorder = chapter.isActive
        ? palette.accent.withValues(alpha: 0.16)
        : palette.border;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border(top: BorderSide(color: topBorder, width: 0.5)),
      ),
      child: Column(
        children: List.generate(chapter.sets.length, (index) {
          final set = chapter.sets[index];
          return _ChapterSetRow(
            set: set,
            showDivider: index > 0,
            onTap: () {
              if (set.isLocked) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.l10n.unlockPreviousSet),
                    duration: const Duration(seconds: 1),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.inverseSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
                return;
              }

              onSetSelected(
                _SetRange(startIndex: set.startIndex, wordCount: set.wordCount),
              );
            },
          );
        }),
      ),
    );
  }
}

class _ChapterSetRow extends StatelessWidget {
  final _SetItemData set;
  final bool showDivider;
  final VoidCallback onTap;

  const _ChapterSetRow({
    required this.set,
    required this.showDivider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final accent = palette.accent;
    final title = context.l10n.setTitle(
      setNumber: set.setNumber,
      startWord: set.startIndex + 1,
      endWord: set.startIndex + set.wordCount,
    );
    final titleColor = set.isLocked
        ? palette.textMuted
        : set.isActive
        ? palette.text
        : palette.textSoft;
    final rowColor = set.isActive
        ? accent.withValues(
            alpha: cs.brightness == Brightness.dark ? 0.10 : 0.06,
          )
        : Theme.of(context).colorScheme.transparent;

    return Material(
      color: rowColor,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            border: showDivider
                ? Border(top: BorderSide(color: palette.border, width: 0.5))
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              _ChapterSetIcon(set: set),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontFamily: _settingsDisplayFont,
                    fontFamilyFallback: _settingsFontFallback,
                    color: titleColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    height: 1,
                  ),
                ),
              ),
              if (set.isCompleted)
                const _ChapterSetDoneBadge()
              else if (set.isActive)
                SizedBox(
                  width: 22,
                  child: Center(
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterSetIcon extends StatelessWidget {
  final _SetItemData set;

  const _ChapterSetIcon({required this.set});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final accent = palette.accent;

    final background = set.isLocked
        ? palette.panelSoft
        : set.isActive
        ? accent.withValues(
            alpha: cs.brightness == Brightness.dark ? 0.14 : 0.10,
          )
        : accent.withValues(
            alpha: cs.brightness == Brightness.dark ? 0.10 : 0.08,
          );
    final iconColor = set.isLocked ? palette.textMuted : accent;
    final icon = set.isLocked
        ? Icons.lock_outline_rounded
        : set.isActive
        ? Icons.play_arrow_rounded
        : Icons.check_rounded;

    final size = set.isLocked ? 28.0 : 32.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(set.isLocked ? 9 : 10),
        border: set.isLocked
            ? null
            : Border.all(color: accent.withValues(alpha: 0.16), width: 0.5),
      ),
      child: Icon(icon, color: iconColor, size: set.isLocked ? 16 : 19),
    );
  }
}

class _ChapterSetDoneBadge extends StatelessWidget {
  const _ChapterSetDoneBadge();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = context.premiumColors.accent;

    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(
          alpha: cs.brightness == Brightness.dark ? 0.10 : 0.07,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.18), width: 0.5),
      ),
      child: Text(
        context.l10n.done,
        style: AppTextStyles.bodySmall.copyWith(
          fontFamily: _settingsDisplayFont,
          fontFamilyFallback: _settingsFontFallback,
          color: accent,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          height: 1,
        ),
      ),
    );
  }
}

class _ChapterLeadingIcon extends StatelessWidget {
  final bool isCompleted;
  final bool isActive;
  final bool isLocked;

  const _ChapterLeadingIcon({
    required this.isCompleted,
    required this.isActive,
    required this.isLocked,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final accent = palette.accent;
    final background = isLocked
        ? palette.panelSoft
        : isActive
        ? accent.withValues(
            alpha: cs.brightness == Brightness.dark ? 0.14 : 0.10,
          )
        : accent.withValues(
            alpha: cs.brightness == Brightness.dark ? 0.10 : 0.08,
          );
    final iconColor = isLocked
        ? palette.textMuted
        : isActive
        ? accent
        : accent;
    final icon = isLocked
        ? Icons.lock_outline_rounded
        : isActive
        ? Icons.play_arrow_rounded
        : Icons.check_rounded;

    final size = isLocked ? 36.0 : 42.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(isLocked ? 12 : 14),
        border: isLocked
            ? null
            : Border.all(color: accent.withValues(alpha: 0.16), width: 0.5),
      ),
      child: Icon(icon, color: iconColor, size: isLocked ? 19 : 24),
    );
  }
}

class _ChapterStatusPill extends StatelessWidget {
  final bool isCompleted;
  final bool isActive;
  final bool isLocked;

  const _ChapterStatusPill({
    super.key,
    required this.isCompleted,
    required this.isActive,
    required this.isLocked,
  });

  @override
  Widget build(BuildContext context) {
    if (isLocked) return const SizedBox.shrink();

    final text = isCompleted ? context.l10n.done : context.l10n.next;
    final cs = Theme.of(context).colorScheme;
    final accent = context.premiumColors.accent;
    final foreground = accent;
    final border = accent.withValues(alpha: isActive ? 0.28 : 0.18);
    final background = accent.withValues(
      alpha: isActive
          ? cs.brightness == Brightness.dark
                ? 0.14
                : 0.10
          : cs.brightness == Brightness.dark
          ? 0.10
          : 0.07,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 0.5),
      ),
      child: Text(
        text,
        style: AppTextStyles.bodySmall.copyWith(
          fontFamily: _settingsDisplayFont,
          fontFamilyFallback: _settingsFontFallback,
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          height: 1,
        ),
      ),
    );
  }
}

class _ChapterData {
  final int chapterNumber;
  final int startWord;
  final int endWord;
  final int completedSets;
  final List<_SetItemData> sets;

  const _ChapterData({
    required this.chapterNumber,
    required this.startWord,
    required this.endWord,
    required this.completedSets,
    required this.sets,
  });

  bool get isCompleted => sets.isNotEmpty && completedSets == sets.length;
  bool get isLocked => sets.every((set) => set.isLocked);
  bool get isActive => !isCompleted && sets.any((set) => set.isActive);
}

class _SetItemData {
  final int setNumber;
  final int startIndex;
  final int wordCount;
  final bool isCompleted;
  final bool isLocked;
  final bool isActive;

  const _SetItemData({
    required this.setNumber,
    required this.startIndex,
    required this.wordCount,
    required this.isCompleted,
    required this.isLocked,
    required this.isActive,
  });
}

List<_ChapterData> _buildChapterData({
  required int totalWords,
  required int blockSize,
  required List<BlockProgressModel> progressList,
}) {
  if (totalWords == 0) return const [];

  final progressMap = {
    for (final progress in progressList) progress.blockNumber: progress,
  };
  final totalSets = (totalWords / blockSize).ceil();
  final sets = <_SetItemData>[];

  for (var setNumber = 1; setNumber <= totalSets; setNumber++) {
    final startIndex = (setNumber - 1) * blockSize;
    final endIndex = startIndex + blockSize > totalWords
        ? totalWords
        : startIndex + blockSize;
    final progress = progressMap[setNumber];
    final previousCompleted = setNumber == 1
        ? true
        : (progressMap[setNumber - 1]?.isCompleted ?? false);
    final isCompleted = progress?.isCompleted ?? false;
    final isLocked = !previousCompleted;

    sets.add(
      _SetItemData(
        setNumber: setNumber,
        startIndex: startIndex,
        wordCount: endIndex - startIndex,
        isCompleted: isCompleted,
        isLocked: isLocked,
        isActive: !isLocked && !isCompleted,
      ),
    );
  }

  final totalChapters = (totalWords / _chapterWordCount).ceil();
  return List.generate(totalChapters, (index) {
    final chapterNumber = index + 1;
    final chapterStartWord = index * _chapterWordCount + 1;
    final chapterEndWord = (chapterStartWord + _chapterWordCount - 1)
        .clamp(1, totalWords)
        .toInt();
    final chapterSets = sets
        .where(
          (set) =>
              set.startIndex + 1 >= chapterStartWord &&
              set.startIndex + 1 <= chapterEndWord,
        )
        .toList();

    return _ChapterData(
      chapterNumber: chapterNumber,
      startWord: chapterStartWord,
      endWord: chapterEndWord,
      completedSets: chapterSets.where((set) => set.isCompleted).length,
      sets: chapterSets,
    );
  });
}

int _progressSignature(List<BlockProgressModel> progressList) {
  var signature = progressList.length;
  for (final progress in progressList) {
    signature = Object.hash(
      signature,
      progress.blockNumber,
      progress.completedWords,
      progress.completionCount,
      progress.isCompleted,
    );
  }
  return signature;
}

String _chapterSubtitle(_ChapterData chapter, AppLocalizations l10n) {
  if (chapter.isCompleted) {
    return l10n.chapterCompletedSubtitle(
      startWord: chapter.startWord,
      endWord: chapter.endWord,
      completedSets: chapter.completedSets,
    );
  }
  if (chapter.isActive) {
    return l10n.chapterActiveSubtitle(
      startWord: chapter.startWord,
      endWord: chapter.endWord,
      completedSets: chapter.completedSets,
      totalSets: chapter.sets.length,
    );
  }
  if (chapter.isLocked) {
    return l10n.chapterLockedSubtitle();
  }
  return l10n.chapterPendingSubtitle(
    startWord: chapter.startWord,
    endWord: chapter.endWord,
    totalSets: chapter.sets.length,
  );
}

class _SetRange {
  final int startIndex;
  final int wordCount;

  const _SetRange({required this.startIndex, required this.wordCount});
}

class _LevelOption {
  final String code;
  final String description;

  const _LevelOption(this.code, this.description);
}

String _formatCount(int value) {
  final text = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final remaining = text.length - i;
    buffer.write(text[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}
