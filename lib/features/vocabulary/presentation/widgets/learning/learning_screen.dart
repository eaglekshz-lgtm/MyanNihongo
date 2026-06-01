import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myan_nihongo/core/enums/app_enums.dart';
import 'package:myan_nihongo/core/theme/app_colors.dart';
import 'package:myan_nihongo/core/widgets/premium_surface.dart';
import '../../../../../core/providers/meaning_language_provider.dart';
import '../../../../../core/widgets/mesh_background.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../data/models/vocabulary_item_model.dart';
import '../../../data/providers/bookmark_providers.dart';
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
  final AnimationController flipController;
  final Future<void> Function(String text)? onSpeak;
  final VoidCallback onFlipTap;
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
    required this.flipController,
    this.onSpeak,
    required this.onFlipTap,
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
            _buildRecallChoiceBar(context, cs),
            const SizedBox(height: 16),
            _buildActionHint(context),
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
        padding: const EdgeInsets.symmetric(horizontal: 12),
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
    const hardColor = AppColors.red;
    const easyColor = AppColors.greenLight;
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
              backgroundColor: PremiumColors.panel.withValues(alpha: 0.72),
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
              backgroundColor: PremiumColors.panel.withValues(alpha: 0.72),
              borderColor: easyColor.withValues(alpha: 0.30),
              isActive: activeChoice == _RecallChoice.easy,
              onTap: () => _handleRecallChoice(_RecallChoice.easy),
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
          color: PremiumColors.textMuted.withValues(alpha: 0.44),
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
          height: 1,
        ),
      ),
    );
  }

  Widget _buildVocabularyCard(VocabularyItemModel item, bool isBookmarked) {
    final nextItem = (widget.viewingIndex + 1 < widget.vocabulary.length)
        ? widget.vocabulary[widget.viewingIndex + 1]
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SwipeableVocabularyCard(
        key: ValueKey('card-${widget.viewingIndex}'),
        item: item,
        nextItem: nextItem,
        learningMode: widget.learningMode ?? CardStyle.recallMode.code,
        flipController: widget.flipController,
        isBookmarked: isBookmarked,
        onFlipTap: widget.onFlipTap,
        onSpeak: widget.onSpeak,
        onBookmarkToggle: () {
          final notifier = ref.read(bookmarkNotifierProvider.notifier);
          notifier.toggleBookmark(item.id.toString());
        },
        onSwipeLeft: () {
          setState(() {
            _isSwiping = false;
            _swipeProgress = 0.0;
          });
          widget.onSwipeLeft();
        },
        onSwipeRight: () {
          setState(() {
            _isSwiping = false;
            _swipeProgress = 0.0;
          });
          widget.onSwipeRight();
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
    final effectiveForeground = PremiumColors.textMuted.withValues(alpha: 0.70);
    final effectiveSurface = PremiumColors.panel.withValues(alpha: 0.64);
    final effectiveBorder = PremiumColors.border.withValues(alpha: 0.62);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: effectiveForeground.withValues(alpha: 0.12),
        highlightColor: effectiveForeground.withValues(alpha: 0.08),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          height: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            color: effectiveSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: effectiveBorder, width: 0.9),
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
              Icon(icon, color: effectiveForeground, size: 20),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: effectiveForeground,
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
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: color.withValues(alpha: 0.14),
        highlightColor: color.withValues(alpha: 0.12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          height: 58,
          decoration: BoxDecoration(
            color: isActive ? color.withValues(alpha: 0.16) : backgroundColor,
            borderRadius: BorderRadius.circular(20),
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
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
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
