import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/routes/arguments/learning_mode_config_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../data/models/block_progress_model.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../domain/services/vocabulary_study_flow.dart';

/// Configuration constants for better maintenance
const int kDefaultBlockSize = 20; // Fixed size of each block (always 20 words)
const int _chapterWordCount = 200;
final String _settingsDisplayFont = AppTheme.interFontFamily;
final String _settingsTextFont = AppTheme.interFontFamily;
final List<String> _settingsFontFallback = [
  AppTheme.notoSansJpFontFamily,
  AppTheme.notoSansMyanmarFontFamily,
  'Arial',
  'sans-serif',
];

final _learningSettingsProgressProvider = FutureProvider.family
    .autoDispose<_LevelProgressSnapshot, ({String level, String studyFlow})>((
      ref,
      request,
    ) async {
      ref.watch(blockProgressWatchProvider);
      if (VocabularyStudyFlow.isReview(request.studyFlow)) {
        ref.watch(srsProgressWatchProvider);
      }

      // Let the level selector paint before scanning progress boxes. The boxes
      // are in-memory, but with hundreds of reviewed words this should not run
      // inside the same frame as the tap handling build.
      await Future<void>.delayed(Duration.zero);

      final blockProgressBox = ref.read(blockProgressBoxProvider);
      final normalizedLevel = request.level.toUpperCase();

      final learnedFromBlocks = blockProgressBox.values
          .where(
            (progress) =>
                progress.level.toUpperCase() == normalizedLevel &&
                VocabularyStudyFlow.ownsBlockId(
                  progress.blockId,
                  request.studyFlow,
                ),
          )
          .fold<int>(0, (sum, progress) => sum + progress.completedWords);

      if (VocabularyStudyFlow.isCards(request.studyFlow)) {
        return _LevelProgressSnapshot(
          learnedWords: learnedFromBlocks,
          trackedWords: learnedFromBlocks,
        );
      }

      final srsProgressBox = ref.read(srsProgressBoxProvider);
      final trackedIds = srsProgressBox.values
          .where(
            (progress) =>
                progress.level?.toUpperCase() == normalizedLevel &&
                (progress.reviewCount > 0 || progress.lastReviewedAt != null),
          )
          .map((progress) => progress.vocabularyId)
          .toSet();

      final learnedWords = learnedFromBlocks > 0
          ? learnedFromBlocks
          : trackedIds.length;
      final trackedWords = trackedIds.length > learnedWords
          ? trackedIds.length
          : learnedWords;

      return _LevelProgressSnapshot(
        learnedWords: learnedWords,
        trackedWords: trackedWords,
      );
    });

const _emptyLevelProgressSnapshot = _LevelProgressSnapshot(
  learnedWords: 0,
  trackedWords: 0,
);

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

final _currentStudyLevelProvider = Provider.family<String?, String>((
  ref,
  studyFlow,
) {
  ref.watch(blockProgressWatchProvider);

  final blockProgressBox = ref.read(blockProgressBoxProvider);
  final studiedBlocks = blockProgressBox.values
      .where(
        (progress) =>
            VocabularyStudyFlow.ownsBlockId(progress.blockId, studyFlow) &&
            (progress.completedWords > 0 ||
                progress.completionCount > 0 ||
                progress.isCompleted),
      )
      .toList();

  if (studiedBlocks.isEmpty) return null;

  studiedBlocks.sort((a, b) => b.lastStudied.compareTo(a.lastStudied));
  return studiedBlocks.first.level.toUpperCase();
});

class _LevelProgressSnapshot {
  final int learnedWords;
  final int trackedWords;

  const _LevelProgressSnapshot({
    required this.learnedWords,
    required this.trackedWords,
  });
}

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
  String? _studyFlow;
  String? _initialStudyLevel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_level == null) {
      final args =
          ModalRoute.of(context)!.settings.arguments as LearningModeConfigArgs?;
      _level = args?.level ?? 'N5';
      _wordType = args?.wordType;
      _studyFlow = VocabularyStudyFlow.normalize(args?.studyFlow);
      _initialStudyLevel = _level;
    }
  }

  Future<void> _openLearningSet(
    String level,
    String learningMode,
    String studyFlow,
    _SetRange set,
  ) async {
    final prefs = ref.read(appPreferencesBoxProvider);
    unawaited(prefs.put(PreferenceKeys.selectedLevel, level));
    unawaited(prefs.put(PreferenceKeys.lastStudyLevel, level));
    unawaited(prefs.put(PreferenceKeys.lastLearningMode, learningMode));
    unawaited(prefs.put(PreferenceKeys.lastStudyFlow, studyFlow));
    unawaited(prefs.put(PreferenceKeys.lastStudyStartIndex, set.startIndex));
    unawaited(prefs.put(PreferenceKeys.lastStudyBatchSize, set.wordCount));

    unawaited(
      ref
          .read(
            prefetchVocabularyRangeProvider((
              level: level,
              offset: set.startIndex,
              limit: set.wordCount,
            )).future,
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
        studyFlow: studyFlow,
        startIndex: set.startIndex,
        batchSize: set.wordCount,
      ),
    );

    if (!mounted) return;

    ref.invalidate(
      _learningSettingsProgressProvider((level: level, studyFlow: studyFlow)),
    );
    ref.invalidate(blockProgressProvider((level: level, wordType: null)));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final selectedLevel = _level ?? 'N5';
    final studyFlow = VocabularyStudyFlow.normalize(_studyFlow);
    final selectedLevelCode = selectedLevel.toUpperCase();
    final prefs = ref.watch(appPreferencesBoxProvider);
    final latestStudiedLevel = ref.watch(_currentStudyLevelProvider(studyFlow));
    final storedLastLevel = prefs.get(PreferenceKeys.lastStudyLevel);
    final storedLastStudyFlow = prefs.get(PreferenceKeys.lastStudyFlow);
    final storedSelectedLevel = prefs.get(PreferenceKeys.selectedLevel);
    final canUseStoredLastLevel =
        storedLastStudyFlow is String &&
        VocabularyStudyFlow.normalize(storedLastStudyFlow) == studyFlow;
    final currentLevel = latestStudiedLevel is String
        ? latestStudiedLevel
        : canUseStoredLastLevel && storedLastLevel is String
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
    final progress =
        ref
            .watch(
              _learningSettingsProgressProvider((
                level: selectedLevel,
                studyFlow: studyFlow,
              )),
            )
            .valueOrNull ??
        _emptyLevelProgressSnapshot;
    final streakStats = ref.watch(streakStatsProvider);

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: _settingsTextFont,
          fontFamilyFallback: _settingsFontFallback,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: _settingsTextFont,
          fontFamilyFallback: _settingsFontFallback,
          letterSpacing: 0,
        ),
        child: Scaffold(
          backgroundColor: context.premiumColors.ink,
          appBar: AppBar(title: Text(VocabularyStudyFlow.title(studyFlow))),
          body: PremiumAtmosphere(
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _CurrentStudyCard(
                                level: selectedLevelCode,
                                totalWords: totalWords,
                                progress: progress,
                                streak: streakStats.currentStreak,
                                isCurrentStudyLevel: isCurrentStudyLevel,
                              ),
                              const SizedBox(height: 18),
                              const _SectionLabel('Choose Level'),
                              const SizedBox(height: 10),
                              _LevelSelector(
                                selectedLevel: selectedLevel,
                                currentLevel: currentLevel,
                                onLevelSelected: (level) {
                                  if (level.toUpperCase() ==
                                      selectedLevelCode) {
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
                                studyFlow: studyFlow,
                                onSetSelected: (set) => _openLearningSet(
                                  selectedLevel,
                                  CardStyle.recallMode.code,
                                  studyFlow,
                                  set,
                                ),
                              ),
                            ],
                          ),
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
  final _LevelProgressSnapshot progress;
  final int streak;
  final bool isCurrentStudyLevel;

  const _CurrentStudyCard({
    required this.level,
    required this.totalWords,
    required this.progress,
    required this.streak,
    required this.isCurrentStudyLevel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final learnedWords = progress.learnedWords.clamp(0, totalWords).toInt();
    final trackedWords = progress.trackedWords.clamp(0, totalWords).toInt();
    final completedPercent = totalWords == 0
        ? 0
        : ((learnedWords / totalWords) * 100).round();
    final progressValue = totalWords == 0 ? 0.0 : learnedWords / totalWords;
    final warmAccent = cs.tertiary;
    final summaryBorder = palette.border.withValues(alpha: 0.82);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cs.brightness == Brightness.dark
              ? cs.primary.withValues(alpha: 0.24)
              : palette.border,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(
              alpha: cs.brightness == Brightness.dark ? 0.28 : 0.08,
            ),
            blurRadius: 26,
            spreadRadius: -16,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isCurrentStudyLevel ? cs.primary : warmAccent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isCurrentStudyLevel ? 'YOUR CURRENT LEVEL' : 'SELECTED LEVEL',
                style: AppTextStyles.eyebrow.copyWith(
                  fontFamily: _settingsDisplayFont,
                  fontFamilyFallback: _settingsFontFallback,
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
                level,
                style: AppTextStyles.headingLarge.copyWith(
                  fontFamily: _settingsDisplayFont,
                  fontFamilyFallback: _settingsFontFallback,
                  color: palette.text,
                  fontSize: 29,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _levelSubtitle(level),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontFamily: _settingsDisplayFont,
                    fontFamilyFallback: _settingsFontFallback,
                    color: palette.textSoft,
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
                _StudyMetric(value: '$learnedWords', label: 'Learned'),
                _MetricDivider(color: summaryBorder),
                _StudyMetric(value: '$trackedWords', label: 'Tracked'),
                _MetricDivider(color: summaryBorder),
                _StudyMetric(value: '$completedPercent%', label: 'Complete'),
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
                        color: progressValue >= 0.8 ? warmAccent : cs.primary,
                        backgroundColor: cs.brightness == Brightness.light
                            ? palette.border
                            : palette.border.withValues(alpha: 0.72),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 118,
                child: Text(
                  totalWords == 0
                      ? 'Loading words'
                      : '$learnedWords of ${_formatCount(totalWords)} words',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
              '$streak streak',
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
    _LevelOption('N5', 'Beg'),
    _LevelOption('N4', 'Elem'),
    _LevelOption('N3', 'Active'),
    _LevelOption('N2', 'Adv'),
    _LevelOption('N1', 'Pro'),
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
                  final primary = isSelected
                      ? palette.onAccent
                      : isCurrent
                      ? palette.text
                      : palette.textMuted;
                  final secondary = isSelected
                      ? palette.onAccent.withValues(alpha: 0.72)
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
                                isSelected ? 'Active' : level.description,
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
  final String studyFlow;
  final ValueChanged<_SetRange> onSetSelected;

  const _InlineSetList({
    required this.level,
    required this.totalWords,
    required this.blockSize,
    required this.studyFlow,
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
              VocabularyStudyFlow.ownsBlockId(
                progress.blockId,
                widget.studyFlow,
              ),
        )
        .toList(growable: false);
    final progressSignature = _progressSignature(progressList);
    final chapters = _buildChapterData(
      totalWords: widget.totalWords,
      blockSize: widget.blockSize,
      progressList: progressList,
    );
    final expansionKey = '${widget.level}-${widget.studyFlow}';
    final expandedChapter = _expandedChapterByLevel[expansionKey] ?? -1;
    final listIdentity =
        '${widget.level}-${widget.studyFlow}-${widget.totalWords}-$progressSignature';
    final palette = context.premiumColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CHAPTERS · $totalChapters TOTAL',
          style: AppTextStyles.eyebrow.copyWith(
            fontFamily: _settingsDisplayFont,
            fontFamilyFallback: _settingsFontFallback,
            color: palette.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
            height: 1,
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
    final subtitle = _chapterSubtitle(chapter);
    final statusKey = isCompleted
        ? 'done'
        : isActive
        ? 'active'
        : 'locked';
    final accent = cs.primary;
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
                              'Chapter ${chapter.chapterNumber}',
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
                cs.primary.withValues(alpha: 0.03),
                palette.panelElevated,
              )
            : palette.panelElevated)
        : (chapter.isActive
            ? Color.alphaBlend(
                cs.primary.withValues(alpha: 0.06),
                palette.panel,
              )
            : palette.panel);
    final topBorder = chapter.isActive
        ? cs.primary.withValues(alpha: 0.16)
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
                    content: const Text(
                      'Complete previous set to unlock this one',
                    ),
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
    final accent = cs.primary;
    final title =
        'Words ${set.startIndex + 1}-${set.startIndex + set.wordCount}';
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
    final accent = cs.primary;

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
        ? Icons.play_arrow_outlined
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
    final accent = cs.primary;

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
        'Done',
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
    final accent = cs.primary;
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
        ? Icons.play_arrow_outlined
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

    final text = isCompleted ? 'Done' : 'Active';
    final cs = Theme.of(context).colorScheme;
    final accent = cs.primary;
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

String _chapterSubtitle(_ChapterData chapter) {
  if (chapter.isCompleted) {
    return 'Words ${chapter.startWord}-${chapter.endWord} · ${chapter.completedSets} sets done';
  }
  if (chapter.isActive) {
    return 'Words ${chapter.startWord}-${chapter.endWord} · ${chapter.completedSets} of ${chapter.sets.length} done';
  }
  return 'Words ${chapter.startWord}-${chapter.endWord} · ${chapter.sets.length} sets';
}

class _SetRange {
  final int startIndex;
  final int wordCount;

  const _SetRange({required this.startIndex, required this.wordCount});
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppTextStyles.eyebrow.copyWith(
        fontFamily: _settingsDisplayFont,
        fontFamilyFallback: _settingsFontFallback,
        color: context.premiumColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        height: 1,
      ),
    );
  }
}

class _LevelOption {
  final String code;
  final String description;

  const _LevelOption(this.code, this.description);
}

String _levelSubtitle(String level) => switch (level) {
  'N4' => 'Elementary · JLPT 4',
  'N3' => 'Intermediate · JLPT 3',
  'N2' => 'Upper-int · JLPT 2',
  'N1' => 'Advanced · JLPT 1',
  _ => 'Beginner · JLPT 5',
};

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
