import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myan_nihongo/core/enums/app_enums.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/routes/arguments/batch_selection_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../data/models/block_progress_model.dart';
import '../../domain/services/vocabulary_study_flow.dart';

final String _batchDisplayFont = AppTheme.interFontFamily;
final String _batchTextFont = AppTheme.interFontFamily;
final List<String> _batchFontFallback = [
  AppTheme.notoSansJpFontFamily,
  AppTheme.notoSansMyanmarFontFamily,
  'Arial',
  'sans-serif',
];
const double _batchGridSpacing = 10;
const double _batchGridCompactBreakpoint = 560;
const double _batchGridTargetTileWidth = 174;

int _batchGridColumnCount(double availableWidth) {
  if (availableWidth < _batchGridCompactBreakpoint) return 2;

  final count =
      ((availableWidth + _batchGridSpacing) /
              (_batchGridTargetTileWidth + _batchGridSpacing))
          .floor();
  return count < 2 ? 2 : count;
}

class BatchSelectionPage extends ConsumerWidget {
  const BatchSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args =
        ModalRoute.of(context)!.settings.arguments as BatchSelectionArgs?;
    final level = args?.level ?? 'N5';
    final learningMode = args?.learningMode ?? CardStyle.recallMode.code;
    final studyFlow = VocabularyStudyFlow.normalize(args?.studyFlow);
    final blockSize = args?.blockSize ?? 50;

    final vocabularyCountAsync = ref.watch(
      vocabularyCountByLevelProvider(level),
    );

    ref.watch(
      prefetchVocabularyRangeProvider((
        level: level,
        offset: 0,
        limit: blockSize,
      )),
    );

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: _batchTextFont,
          fontFamilyFallback: _batchFontFallback,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: _batchTextFont,
          fontFamilyFallback: _batchFontFallback,
          letterSpacing: 0,
        ),
        child: Scaffold(
          backgroundColor: context.premiumColors.ink,
          appBar: AppBar(
            title: Text(
              '${level.toUpperCase()} Vocabulary',
              style: AppTheme.titleLarge.copyWith(
                fontFamily: _batchDisplayFont,
                fontFamilyFallback: _batchFontFallback,
                color: context.premiumColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
          body: PremiumAtmosphere(
            child: vocabularyCountAsync.when(
              data: (totalWords) {
                if (totalWords == 0) {
                  return const Center(
                    child: Text('No vocabulary items available'),
                  );
                }

                final totalBlocks = (totalWords / blockSize).ceil();

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TopBannerCard(
                            totalWords: totalWords,
                            totalBlocks: totalBlocks,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                            child: Text(
                              'YOUR PROGRESS',
                              style: AppTheme.bodySmall.copyWith(
                                fontFamily: _batchDisplayFont,
                                fontFamilyFallback: _batchFontFallback,
                                color: context.premiumColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0,
                                height: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      sliver: _BlocksGridWithProgress(
                        level: level,
                        totalBlocks: totalBlocks,
                        blockSize: blockSize,
                        totalWords: totalWords,
                        learningMode: learningMode,
                        studyFlow: studyFlow,
                        onNavigate: (ctx, startIndex, count) =>
                            _navigateToLearning(
                              ctx,
                              ref,
                              level,
                              learningMode,
                              studyFlow,
                              startIndex,
                              count,
                            ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 64,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading vocabulary',
                        style: AppTheme.titleMedium.copyWith(
                          color: context.premiumColors.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error.toString(),
                        style: AppTheme.bodySmall.copyWith(
                          color: context.premiumColors.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToLearning(
    BuildContext context,
    WidgetRef ref,
    String level,
    String learningMode,
    String studyFlow,
    int startIndex,
    int count,
  ) async {
    final prefs = ref.read(appPreferencesBoxProvider);
    unawaited(prefs.put(PreferenceKeys.selectedLevel, level));
    unawaited(prefs.put(PreferenceKeys.lastStudyLevel, level));
    unawaited(prefs.put(PreferenceKeys.lastLearningMode, learningMode));
    unawaited(prefs.put(PreferenceKeys.lastStudyFlow, studyFlow));
    unawaited(prefs.put(PreferenceKeys.lastStudyStartIndex, startIndex));
    unawaited(prefs.put(PreferenceKeys.lastStudyBatchSize, count));

    unawaited(
      ref
          .read(
            prefetchVocabularyRangeProvider((
              level: level,
              offset: startIndex,
              limit: count,
            )).future,
          )
          .catchError((Object error, StackTrace stackTrace) => false),
    );

    if (context.mounted) {
      await Navigator.pushNamed(
        context,
        RouteNames.vocabularyLearning,
        arguments: VocabularyLearningArgs(
          level: level,
          wordType: null,
          learningMode: learningMode,
          studyFlow: studyFlow,
          startIndex: startIndex,
          batchSize: count,
        ),
      );
      if (!context.mounted) return;
      ref.invalidate(blockProgressProvider((level: level, wordType: null)));
    }
  }
}

class _BlocksGridWithProgress extends ConsumerWidget {
  final String level;
  final int totalBlocks;
  final int blockSize;
  final int totalWords;
  final String learningMode;
  final String studyFlow;
  final void Function(BuildContext, int, int) onNavigate;

  const _BlocksGridWithProgress({
    required this.level,
    required this.totalBlocks,
    required this.blockSize,
    required this.totalWords,
    required this.learningMode,
    required this.studyFlow,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockProgressAsync = ref.watch(
      blockProgressProvider((level: level, wordType: null)),
    );

    return blockProgressAsync.when(
      data: (progressList) {
        final filteredProgressList = progressList
            .where(
              (progress) =>
                  VocabularyStudyFlow.ownsBlockId(progress.blockId, studyFlow),
            )
            .toList(growable: false);
        final progressMap = {
          for (var progress in filteredProgressList)
            progress.blockNumber: progress,
        };

        return SliverLayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = _batchGridColumnCount(
              constraints.crossAxisExtent,
            );

            return SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: _batchGridSpacing,
                mainAxisSpacing: _batchGridSpacing,
                childAspectRatio: 1.02,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final blockNumber = index + 1;
                final startIndex = index * blockSize;
                final endIndex = (startIndex + blockSize > totalWords)
                    ? totalWords
                    : startIndex + blockSize;
                final wordsInBlock = endIndex - startIndex;

                final blockProgress = progressMap[blockNumber];

                final prevCompleted = blockNumber == 1
                    ? true
                    : (progressMap[blockNumber - 1]?.isCompleted ?? false);

                return _BlockCard(
                  blockNumber: blockNumber,
                  startIndex: startIndex,
                  wordCount: wordsInBlock,
                  totalWords: totalWords,
                  progress: blockProgress,
                  isLocked: !prevCompleted,
                  onTap: () => onNavigate(context, startIndex, wordsInBlock),
                );
              }, childCount: totalBlocks),
            );
          },
        );
      },
      loading: () => const SliverToBoxAdapter(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => SliverLayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = _batchGridColumnCount(
            constraints.crossAxisExtent,
          );

          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: _batchGridSpacing,
              mainAxisSpacing: _batchGridSpacing,
              childAspectRatio: 1.02,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final blockNumber = index + 1;
              final startIndex = index * blockSize;
              final endIndex = (startIndex + blockSize > totalWords)
                  ? totalWords
                  : startIndex + blockSize;
              final wordsInBlock = endIndex - startIndex;

              return _BlockCard(
                blockNumber: blockNumber,
                startIndex: startIndex,
                wordCount: wordsInBlock,
                totalWords: totalWords,
                progress: null,
                onTap: () => onNavigate(context, startIndex, wordsInBlock),
              );
            }, childCount: totalBlocks),
          );
        },
      ),
    );
  }
}

class _BlockCard extends StatelessWidget {
  final int blockNumber;
  final int startIndex;
  final int wordCount;
  final int totalWords;
  final BlockProgressModel? progress;
  final VoidCallback onTap;
  final bool isLocked;

  const _BlockCard({
    required this.blockNumber,
    required this.startIndex,
    required this.wordCount,
    required this.totalWords,
    this.progress,
    required this.onTap,
    this.isLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = progress?.isCompleted ?? false;
    final progressValue = progress?.progress ?? 0.0;
    final hasProgress = progress != null && progressValue > 0 && !isCompleted;
    final isActive = !isLocked && !isCompleted;
    final cs = Theme.of(context).colorScheme;

    Color bgColor;
    Color borderColor;
    Color circleBgColor;
    Color circleTextColor;
    Color titleColor;
    Color subtitleColor;

    if (isLocked) {
      bgColor = cs.batchLockedSurface;
      borderColor = cs.batchLockedContainer;
      circleBgColor = cs.batchLockedCircle;
      circleTextColor = cs.batchLockedText;
      titleColor = cs.batchLockedTitle;
      subtitleColor = cs.batchLockedText;
    } else if (isCompleted) {
      bgColor = cs.batchCompletedSurface;
      borderColor = cs.batchCompletedOutline;
      circleBgColor = cs.batchCompletedContainer;
      circleTextColor = cs.batchCompletedForeground;
      titleColor = cs.onSurface;
      subtitleColor = cs.onSurfaceVariant;
    } else {
      bgColor = cs.batchActiveSurface;
      borderColor = cs.batchActiveOutline;
      circleBgColor = cs.batchActiveContainer;
      circleTextColor = cs.batchActiveForeground;
      titleColor = cs.onSurface;
      subtitleColor = cs.onSurfaceVariant;
    }

    return Material(
      color: cs.transparent,
      child: InkWell(
        onTap: isLocked
            ? () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Complete previous set to unlock this one',
                      style: TextStyle(color: cs.batchLockedSnackForeground),
                    ),
                    duration: const Duration(seconds: 1),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: cs.batchLockedSnackBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                );
              }
            : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: isActive ? 1.8 : 1),
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: circleBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$blockNumber',
                        style: AppTheme.titleMedium
                            .copyWith(
                              fontFamily: _batchDisplayFont,
                              fontFamilyFallback: _batchFontFallback,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                              height: 1.0,
                            )
                            .copyWith(color: circleTextColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topRight,
                      child: _SetStatusMark(
                        isCompleted: isCompleted,
                        isLocked: isLocked,
                        isActive: isActive,
                        activeColor: circleTextColor,
                        completedColor: cs.batchCompletedForeground,
                        lockedColor: cs.batchLockedText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Set $blockNumber',
                style: AppTheme.titleMedium
                    .copyWith(
                      fontFamily: _batchDisplayFont,
                      fontFamilyFallback: _batchFontFallback,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      height: 1.08,
                    )
                    .copyWith(color: titleColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 5),
              Text(
                '$wordCount words',
                style: AppTheme.bodySmall
                    .copyWith(
                      fontFamily: _batchTextFont,
                      fontFamilyFallback: _batchFontFallback,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                      height: 1.15,
                    )
                    .copyWith(color: subtitleColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              if (isCompleted)
                _SetPill(
                  text: '${progress?.completionCount ?? 1}× done',
                  foreground: cs.batchCompletedForeground,
                  background: cs.batchCompletedContainer,
                )
              else if (hasProgress)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        minHeight: 5,
                        value: progressValue,
                        backgroundColor: circleBgColor,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          circleTextColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SetPill(
                      text: '${(progressValue * 100).toInt()}%',
                      foreground: circleTextColor,
                      background: circleBgColor,
                    ),
                  ],
                )
              else
                _SetPill(
                  text: '${startIndex + 1}-${startIndex + wordCount}',
                  foreground: isLocked ? cs.batchLockedText : circleTextColor,
                  background: isLocked ? cs.batchLockedCircle : circleBgColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetStatusMark extends StatelessWidget {
  final bool isCompleted;
  final bool isLocked;
  final bool isActive;
  final Color activeColor;
  final Color completedColor;
  final Color lockedColor;

  const _SetStatusMark({
    required this.isCompleted,
    required this.isLocked,
    required this.isActive,
    required this.activeColor,
    required this.completedColor,
    required this.lockedColor,
  });

  @override
  Widget build(BuildContext context) {
    if (isCompleted) {
      return Icon(Icons.check_rounded, color: completedColor, size: 24);
    }

    if (isLocked) {
      return Icon(Icons.lock_outline_rounded, color: lockedColor, size: 20);
    }

    if (isActive) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 48),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: activeColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              'Active',
              maxLines: 1,
              style: AppTheme.bodySmall.copyWith(
                fontFamily: _batchDisplayFont,
                fontFamilyFallback: _batchFontFallback,
                color: activeColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                height: 1,
              ),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _SetPill extends StatelessWidget {
  final String text;
  final Color foreground;
  final Color background;

  const _SetPill({
    required this.text,
    required this.foreground,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: AppTheme.bodySmall.copyWith(
          fontFamily: _batchDisplayFont,
          fontFamilyFallback: _batchFontFallback,
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          height: 1,
        ),
      ),
    );
  }
}

class _TopBannerCard extends StatelessWidget {
  final int totalWords;
  final int totalBlocks;

  const _TopBannerCard({required this.totalWords, required this.totalBlocks});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.panelElevated,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colorScheme.tertiary.withValues(alpha: 0.12),
                    palette.panelElevated.withValues(alpha: 0.0),
                    colorScheme.warning.withValues(alpha: 0.06),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SELECT SET',
                  style: AppTheme.bodySmall.copyWith(
                    fontFamily: _batchDisplayFont,
                    fontFamilyFallback: _batchFontFallback,
                    color: palette.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$totalWords words · $totalBlocks sets',
                  style: AppTheme.headlineLarge.copyWith(
                    fontFamily: _batchDisplayFont,
                    fontFamilyFallback: _batchFontFallback,
                    color: palette.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Choose a set to study today',
                  style: AppTheme.titleMedium.copyWith(
                    fontFamily: _batchTextFont,
                    fontFamilyFallback: _batchFontFallback,
                    color: palette.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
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
