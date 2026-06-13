import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myan_nihongo/core/enums/app_enums.dart';
import 'package:myan_nihongo/core/widgets/premium_surface.dart';
import '../../../../../core/providers/meaning_language_provider.dart';
import '../../../../../core/widgets/mesh_background.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../data/models/vocabulary_item_model.dart';
import '../../../data/providers/bookmark_providers.dart';
import '../../../domain/services/vocabulary_study_flow.dart';
import 'example_sentences_bottom_sheet.dart';
import 'swipeable_vocabulary_card.dart';
import 'vocabulary_progress_header.dart';

class LearningScreen extends ConsumerStatefulWidget {
  final List<VocabularyItemModel> vocabulary;
  final int viewingIndex;
  final int lastCompletedCount;
  final bool isFinishing;
  final String? level;
  final String? learningMode;
  final String? studyFlow;
  final AnimationController flipController;
  final Future<void> Function(String text)? onSpeak;
  final VoidCallback onFlipTap;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;

  const LearningScreen({
    super.key,
    required this.vocabulary,
    required this.viewingIndex,
    required this.lastCompletedCount,
    required this.isFinishing,
    this.level,
    this.learningMode,
    this.studyFlow,
    required this.flipController,
    this.onSpeak,
    required this.onFlipTap,
    this.onPrevious,
    this.onNext,
    required this.onSwipeLeft,
    required this.onSwipeRight,
  });

  @override
  ConsumerState<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends ConsumerState<LearningScreen> {
  double _swipeProgress = 0.0;
  bool _isSwipingRight = false;
  bool _isSwiping = false;
  _RecallChoice? _activeRecallChoice;

  @override
  void didUpdateWidget(covariant LearningScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewingIndex != widget.viewingIndex) {
      _activeRecallChoice = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = widget.vocabulary[widget.viewingIndex];
    final cs = Theme.of(context).colorScheme;
    final isBookmarkedAsync = ref.watch(
      isVocabularyBookmarkedProvider(currentItem.id.toString()),
    );
    final isBookmarked = isBookmarkedAsync.valueOrNull ?? false;
    final effectiveLearningMode =
        widget.learningMode ?? CardStyle.recallMode.code;
    final isRecallMode = effectiveLearningMode == CardStyle.recallMode.code;
    final isCardStudyFlow = VocabularyStudyFlow.isCards(widget.studyFlow);
    final meaningLanguage = ref.watch(meaningLanguageProvider);

    final content = SafeArea(
      top: false,
      child: Column(
        children: [
          VocabularyProgressHeader(
            displayIndex: widget.viewingIndex,
            completedCount: widget.lastCompletedCount,
            totalCount: widget.vocabulary.length,
            level: widget.level ?? 'N5',
            highlightSuccess: widget.isFinishing,
            animate: widget.isFinishing,
            forcedProgress: widget.isFinishing ? 1.0 : null,
            swipeProgress: _swipeProgress,
            isSwipingRight: _isSwipingRight,
            isSwiping: _isSwiping,
          ),
          Expanded(child: _buildVocabularyCard(currentItem, isBookmarked)),
          if (isRecallMode) ...[
            _buildRecallUtilityBar(context, currentItem, meaningLanguage),
            const SizedBox(height: 12),
            if (isCardStudyFlow)
              _buildCardNavigationBar(context, cs)
            else ...[
              _buildRecallChoiceBar(context, cs),
              const SizedBox(height: 16),
              _buildActionHint(context),
            ],
          ],
          if (!isRecallMode) const SizedBox(height: 24),
        ],
      ),
    );

    return !isRecallMode && cs.usesLearningMesh
        ? MeshBackground(child: content)
        : content;
  }

  Widget _buildRecallUtilityBar(
    BuildContext context,
    VocabularyItemModel item,
    MeaningLanguage meaningLanguage,
  ) {
    return SizedBox(
      height: 58,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Row(
          children: [
            Expanded(
              child: _RecallUtilityTab(
                icon: Icons.volume_up_rounded,
                label: 'Listen',
                onTap: widget.onSpeak == null
                    ? null
                    : () => widget.onSpeak!(item.word),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: _RecallUtilityTab(
                icon: Icons.edit_outlined,
                label: 'Write',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RecallUtilityTab(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Example',
                onTap: () => showExampleSentencesBottomSheet(
                  context: context,
                  item: item,
                  meaningLanguage: meaningLanguage,
                  onSpeak: widget.onSpeak,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecallChoiceBar(BuildContext context, ColorScheme cs) {
    final palette = context.premiumColors;
    final hardColor = cs.error;
    final easyColor = palette.accent;
    final activeChoice = _activeRecallChoice;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _RecallRatingButton(
              label: 'Hard',
              icon: Icons.close_rounded,
              color: hardColor,
              backgroundColor: hardColor.withValues(alpha: 0.08),
              borderColor: hardColor.withValues(alpha: 0.24),
              isActive: activeChoice == _RecallChoice.hard,
              onTap: () => _handleRecallChoice(_RecallChoice.hard),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: _RecallRatingButton(
              label: 'Easy',
              icon: Icons.check_rounded,
              color: easyColor,
              backgroundColor: easyColor.withValues(alpha: 0.10),
              borderColor: easyColor.withValues(alpha: 0.30),
              isActive: activeChoice == _RecallChoice.easy,
              onTap: () => _handleRecallChoice(_RecallChoice.easy),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardNavigationBar(BuildContext context, ColorScheme cs) {
    final blue = cs.primary;
    final canGoPrevious = widget.viewingIndex > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: _CardNavigationButton(
              label: 'Prev',
              icon: Icons.chevron_left_rounded,
              color: cs.previousCardText,
              backgroundColor: cs.previousCardFill,
              borderColor: cs.previousCardBorder,
              onTap: canGoPrevious ? widget.onPrevious : null,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: _CardNavigationButton(
              label: 'Next',
              icon: Icons.chevron_right_rounded,
              iconAfterLabel: true,
              color: blue,
              backgroundColor: blue.withValues(alpha: 0.10),
              borderColor: blue.withValues(alpha: 0.30),
              onTap: widget.onNext,
            ),
          ),
        ],
      ),
    );
  }

  void _handleRecallChoice(_RecallChoice choice) {
    setState(() {
      _activeRecallChoice = choice;
    });

    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (!mounted || _activeRecallChoice != choice) return;
      setState(() {
        _activeRecallChoice = null;
      });
    });

    switch (choice) {
      case _RecallChoice.hard:
        widget.onSwipeLeft();
      case _RecallChoice.easy:
        widget.onSwipeRight();
    }
  }

  Widget _buildActionHint(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        '← SWIPE OR TAP HARD / EASY →',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.bodySmall.copyWith(
          color: context.premiumColors.textMuted.withValues(alpha: 0.44),
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
          height: 1,
        ),
      ),
    );
  }

  Widget _buildVocabularyCard(VocabularyItemModel item, bool isBookmarked) {
    final cs = Theme.of(context).colorScheme;
    final isCardStudyFlow = VocabularyStudyFlow.isCards(widget.studyFlow);
    final canGoPrevious = widget.viewingIndex > 0;
    final nextItem = (widget.viewingIndex + 1 < widget.vocabulary.length)
        ? widget.vocabulary[widget.viewingIndex + 1]
        : null;
    final previousItem = canGoPrevious
        ? widget.vocabulary[widget.viewingIndex - 1]
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SwipeableVocabularyCard(
        key: ValueKey('card-${widget.viewingIndex}'),
        item: item,
        previousItem: isCardStudyFlow ? previousItem : null,
        nextItem: nextItem,
        learningMode: widget.learningMode ?? CardStyle.recallMode.code,
        flipController: widget.flipController,
        isBookmarked: isBookmarked,
        onFlipTap: widget.onFlipTap,
        onSpeak: widget.onSpeak,
        swipeEnabled: true,
        canSwipeLeft: isCardStudyFlow ? canGoPrevious : true,
        canSwipeRight: isCardStudyFlow ? widget.onNext != null : true,
        leftSwipeColor: isCardStudyFlow ? cs.previousCardText : null,
        rightSwipeColor: isCardStudyFlow ? cs.primary : null,
        onBookmarkToggle: () {
          final notifier = ref.read(bookmarkNotifierProvider.notifier);
          notifier.toggleBookmark(item.id.toString());
        },
        onSwipeLeft: () {
          setState(() {
            _isSwiping = false;
            _swipeProgress = 0.0;
          });
          if (isCardStudyFlow) {
            widget.onPrevious?.call();
          } else {
            widget.onSwipeLeft();
          }
        },
        onSwipeRight: () {
          setState(() {
            _isSwiping = false;
            _swipeProgress = 0.0;
          });
          if (isCardStudyFlow) {
            widget.onNext?.call();
          } else {
            widget.onSwipeRight();
          }
        },
        onSwipeUpdate: (progress, isRight) {
          setState(() {
            _isSwiping = true;
            _swipeProgress = progress;
            _isSwipingRight = isRight;
          });
        },
        onSwipeCancel: () {
          setState(() {
            _isSwiping = false;
            _swipeProgress = 0.0;
          });
        },
      ),
    );
  }
}

enum _RecallChoice { hard, easy }

class _RecallUtilityTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _RecallUtilityTab({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final effectiveForeground = cs.brightness == Brightness.dark
        ? palette.textMuted.withValues(alpha: 0.70)
        : palette.textSoft;
    final effectiveSurface = cs.brightness == Brightness.dark
        ? palette.panel.withValues(alpha: 0.64)
        : cs.surface;
    final effectiveBorder = cs.brightness == Brightness.dark
        ? palette.border.withValues(alpha: 0.62)
        : palette.border;

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: effectiveForeground.withValues(alpha: 0.12),
        highlightColor: effectiveForeground.withValues(alpha: 0.08),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
          decoration: BoxDecoration(
            color: effectiveSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: effectiveBorder, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: cs.fixedBlack.withValues(alpha: 0.22),
                blurRadius: 14,
                spreadRadius: -9,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                    height: 1,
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

class _RecallRatingButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final bool isActive;
  final VoidCallback onTap;

  const _RecallRatingButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.borderColor,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: color.withValues(alpha: 0.14),
        highlightColor: color.withValues(alpha: 0.12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          height: 58,
          decoration: BoxDecoration(
            color: isActive ? color.withValues(alpha: 0.16) : backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? color.withValues(alpha: 0.52) : borderColor,
              width: isActive ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Text(
                label,
                style: AppTheme.titleMedium.copyWith(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardNavigationButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool iconAfterLabel;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;

  const _CardNavigationButton({
    required this.label,
    required this.icon,
    this.iconAfterLabel = false,
    required this.color,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null;
    final effectiveColor = isEnabled ? color : color.withValues(alpha: 0.58);
    final effectiveBackground = isEnabled
        ? backgroundColor
        : backgroundColor.withValues(alpha: 0.08);
    final effectiveBorder = isEnabled
        ? borderColor
        : borderColor.withValues(alpha: 0.36);

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: effectiveColor.withValues(alpha: 0.12),
        highlightColor: effectiveColor.withValues(alpha: 0.08),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          height: 58,
          decoration: BoxDecoration(
            color: effectiveBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: effectiveBorder, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconAfterLabel) const SizedBox(width: 32),
              if (!iconAfterLabel) ...[
                Icon(icon, color: effectiveColor, size: 22),
                const SizedBox(width: 10),
              ],
              Text(
                label,
                style: AppTheme.titleMedium.copyWith(
                  color: effectiveColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                  height: 1,
                ),
              ),
              if (iconAfterLabel) ...[
                const SizedBox(width: 10),
                Icon(icon, color: effectiveColor, size: 22),
              ],
              if (!iconAfterLabel) const SizedBox(width: 32),
            ],
          ),
        ),
      ),
    );
  }
}
