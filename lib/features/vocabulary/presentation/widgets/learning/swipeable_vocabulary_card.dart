import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myan_nihongo/core/enums/app_enums.dart';
import 'package:myan_nihongo/core/theme/app_theme.dart';
import 'package:myan_nihongo/core/widgets/premium_surface.dart';
import '../../../data/models/vocabulary_item_model.dart';
import 'learning_card_components.dart';
import 'recall_card_widget.dart';
import 'absorb_card_widget.dart';

class SwipeableVocabularyCard extends StatefulWidget {
  final VocabularyItemModel item;
  final VocabularyItemModel? previousItem;
  final VocabularyItemModel? nextItem;
  final String learningMode;
  final AnimationController flipController;
  final bool isBookmarked;
  final VoidCallback onFlipTap;
  final Future<void> Function(String text)? onSpeak;
  final bool swipeEnabled;
  final bool canSwipeLeft;
  final bool canSwipeRight;
  final Color? leftSwipeColor;
  final Color? rightSwipeColor;
  final VoidCallback? onBookmarkToggle;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;
  final Function(double progress, bool isRight)? onSwipeUpdate;
  final VoidCallback? onSwipeCancel;

  const SwipeableVocabularyCard({
    super.key,
    required this.item,
    this.previousItem,
    this.nextItem,
    required this.learningMode,
    required this.flipController,
    required this.isBookmarked,
    required this.onFlipTap,
    this.onSpeak,
    this.swipeEnabled = true,
    this.canSwipeLeft = true,
    this.canSwipeRight = true,
    this.leftSwipeColor,
    this.rightSwipeColor,
    this.onBookmarkToggle,
    required this.onSwipeLeft,
    required this.onSwipeRight,
    this.onSwipeUpdate,
    this.onSwipeCancel,
  });

  @override
  State<SwipeableVocabularyCard> createState() =>
      _SwipeableVocabularyCardState();
}

class _SwipeableVocabularyCardState extends State<SwipeableVocabularyCard>
    with TickerProviderStateMixin {
  Offset _dragOffset = Offset.zero;
  bool _isSwiping = false;
  bool _isAnimatingAway = false;
  bool _hasTriggeredHaptic = false;
  AnimationController? _animController;
  Animation<Offset>? _offsetAnimation;

  static const double _swipeThreshold = 96.0;
  static const double _maxRotation = 0.16;
  static const double _cardRadius = 28.0;
  static const double _maxCardWidth = 390.0;
  static const double _minCardHeight = 340.0;
  static const double _maxCardHeight = 520.0;

  @override
  void dispose() {
    _animController?.dispose();
    super.dispose();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    if (!widget.swipeEnabled) return;
    if (_isAnimatingAway) return;
    _animController?.stop();
    _hasTriggeredHaptic = false;
    setState(() => _isSwiping = true);
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (!widget.swipeEnabled) return;
    if (_isAnimatingAway) return;
    setState(() {
      _dragOffset += Offset(details.delta.dx, 0);
    });

    if (!_hasTriggeredHaptic && _dragOffset.dx.abs() > _swipeThreshold) {
      _hasTriggeredHaptic = true;
      HapticFeedback.mediumImpact();
    }

    if (widget.onSwipeUpdate != null) {
      widget.onSwipeUpdate!(_swipeProgress, _isSwipingRight);
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (!widget.swipeEnabled) return;
    if (_isAnimatingAway) return;

    final velocity = details.velocity.pixelsPerSecond.dx;
    final isFlick = velocity.abs() > 800;
    final pastThreshold = _dragOffset.dx.abs() > _swipeThreshold;

    if (pastThreshold || isFlick) {
      final isRight = isFlick ? velocity > 0 : _dragOffset.dx > 0;
      final canSwipeDirection = isRight
          ? widget.canSwipeRight
          : widget.canSwipeLeft;
      if (!canSwipeDirection) {
        if (widget.onSwipeCancel != null) widget.onSwipeCancel!();
        _animateReturn();
        return;
      }
      _animateFlyAway(isRight);
    } else {
      if (widget.onSwipeCancel != null) widget.onSwipeCancel!();
      _animateReturn();
    }
  }

  void _onHorizontalDragCancel() {
    if (!widget.swipeEnabled) return;
    if (_isAnimatingAway) return;
    if (widget.onSwipeCancel != null) widget.onSwipeCancel!();
    _animateReturn();
  }

  void _animateReturn() {
    _animController?.dispose();
    final startOffset = _dragOffset;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _offsetAnimation = Tween<Offset>(begin: startOffset, end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _animController!, curve: Curves.easeOutCubic),
        );
    _animController!.addListener(() {
      if (mounted) setState(() => _dragOffset = _offsetAnimation!.value);
    });
    _animController!.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _isSwiping = false);
      }
    });
    _animController!.forward();
  }

  void _animateFlyAway(bool isRight) {
    _isAnimatingAway = true;
    HapticFeedback.lightImpact();
    final screenWidth = MediaQuery.of(context).size.width;
    final targetX = isRight ? screenWidth * 1.5 : -screenWidth * 1.5;

    _animController?.dispose();
    final startOffset = _dragOffset;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _offsetAnimation =
        Tween<Offset>(
          begin: startOffset,
          end: Offset(targetX, _dragOffset.dy * 0.3),
        ).animate(
          CurvedAnimation(parent: _animController!, curve: Curves.easeInCubic),
        );
    _animController!.addListener(() {
      if (mounted) setState(() => _dragOffset = _offsetAnimation!.value);
    });
    _animController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (isRight) {
          widget.onSwipeRight();
        } else {
          widget.onSwipeLeft();
        }
      }
    });
    _animController!.forward();
  }

  double get _rotation {
    final screenWidth = MediaQuery.of(context).size.width;
    return (_dragOffset.dx / screenWidth) * _maxRotation;
  }

  double get _swipeProgress {
    return (_dragOffset.dx.abs() / _swipeThreshold).clamp(0.0, 1.0);
  }

  double get _cardScale {
    return 1.0 - (_swipeProgress * 0.012);
  }

  bool get _isSwipingRight => _dragOffset.dx > 0;

  VocabularyItemModel? get _previewItem {
    if (_isSwipingRight) {
      if (!widget.canSwipeRight) return null;
      return widget.nextItem;
    }

    if (!widget.canSwipeLeft) return null;
    return widget.previousItem ?? widget.nextItem;
  }

  double get _stackRevealProgress {
    final rawProgress = (_dragOffset.dx.abs() / 72).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(rawProgress);
  }

  double _resolveCardHeight(BoxConstraints constraints, Size screenSize) {
    final availableHeight = constraints.maxHeight.isFinite
        ? constraints.maxHeight
        : screenSize.height * 0.62;
    final lowerBound = math.min(_minCardHeight, availableHeight);
    final upperBound = math.min(_maxCardHeight, availableHeight);
    final desiredHeight = availableHeight * 0.96;

    return desiredHeight.clamp(lowerBound, upperBound);
  }

  @override
  Widget build(BuildContext context) {
    final isSwipingRight = _dragOffset.dx > 0;
    final cs = Theme.of(context).colorScheme;
    final activeColor = isSwipingRight
        ? widget.rightSwipeColor ?? cs.success
        : widget.leftSwipeColor ?? cs.error;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenSize = MediaQuery.sizeOf(context);
        final cardWidth = math.min(
          constraints.maxWidth.isFinite ? constraints.maxWidth : _maxCardWidth,
          _maxCardWidth,
        );
        final cardHeight = _resolveCardHeight(constraints, screenSize);
        final previewItem = _previewItem;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: widget.onFlipTap,
          onHorizontalDragStart: widget.swipeEnabled
              ? _onHorizontalDragStart
              : null,
          onHorizontalDragUpdate: widget.swipeEnabled
              ? _onHorizontalDragUpdate
              : null,
          onHorizontalDragEnd: widget.swipeEnabled
              ? _onHorizontalDragEnd
              : null,
          onHorizontalDragCancel: widget.swipeEnabled
              ? _onHorizontalDragCancel
              : null,
          child: Center(
            child: SizedBox(
              width: cardWidth,
              height: cardHeight,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  if ((_isSwiping || _isAnimatingAway) && previewItem != null)
                    _buildBackgroundSlot(previewItem, activeColor, cs),
                  // Moving card
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0006)
                      ..translate(_dragOffset.dx, _dragOffset.dy)
                      ..rotateZ(_rotation)
                      ..scale(_cardScale),
                    child: Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.expand,
                      children: [
                        if (_isSwiping && _swipeProgress > 0.04)
                          _buildLiftShadow(activeColor, cs),
                        Positioned.fill(
                          child: _buildCard(widget.isBookmarked, activeColor),
                        ),
                        if (_isSwiping && _swipeProgress > 0.06)
                          _buildDirectionOverlay(activeColor, cs),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLiftShadow(Color activeColor, ColorScheme cs) {
    final liftProgress = Curves.easeOutCubic.transform(_swipeProgress);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_cardRadius),
        boxShadow: [
          BoxShadow(
            color: cs.fixedBlack.withValues(
              alpha: cs.learningSwipeLiftShadowAlpha * liftProgress,
            ),
            blurRadius: 10 + (liftProgress * 6),
            spreadRadius: -10,
            offset: Offset(0, 4 + (liftProgress * 4)),
          ),
          BoxShadow(
            color: activeColor.withValues(
              alpha: liftProgress * cs.learningSwipeActiveShadowAlpha,
            ),
            blurRadius: 12,
            spreadRadius: -8,
            offset: Offset(_dragOffset.dx.sign * 6, 5),
          ),
        ],
      ),
    );
  }

  /// Background slot: if a next card exists, render its front face preview;
  /// otherwise show a plain shaped slot. Both scale up from the bottom as
  /// the swipe progresses to simulate a physical card stack.
  Widget _buildBackgroundSlot(
    VocabularyItemModel previewItem,
    Color color,
    ColorScheme cs,
  ) {
    final revealProgress = _stackRevealProgress;
    final slotScale = 0.955 + (revealProgress * 0.045);
    final verticalOffset = 18.0 - (revealProgress * 18.0);
    final opacity = (0.18 + revealProgress * 0.82).clamp(0.0, 1.0);

    return Positioned.fill(
      child: Opacity(
        opacity: opacity,
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            ..translate(0.0, verticalOffset)
            ..scale(slotScale),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_cardRadius),
              boxShadow: [
                BoxShadow(
                  color: cs.fixedBlack.withValues(
                    alpha: cs.learningSwipeSlotPrimaryShadowAlpha,
                  ),
                  blurRadius: 10,
                  spreadRadius: -8,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: color.withValues(alpha: revealProgress * 0.06),
                  blurRadius: 10,
                  spreadRadius: -8,
                  offset: Offset(_dragOffset.dx.sign * 4, 4),
                ),
              ],
            ),
            child: _buildNextCardPreview(previewItem, revealProgress),
          ),
        ),
      ),
    );
  }

  /// Renders a non-interactive preview of the next card's front face.
  Widget _buildNextCardPreview(
    VocabularyItemModel nextItem,
    double revealProgress,
  ) {
    final cs = Theme.of(context).colorScheme;

    return LearningCardShell(
      isBookmarked: false,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
      child: IgnorePointer(
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Icon(
                Icons.bookmark_border_rounded,
                size: 22,
                color: cs.learningWordForeground.withValues(alpha: 0.16),
              ),
            ),
            Center(
              child: Transform.translate(
                offset: Offset(0, (1 - revealProgress) * 8),
                child: Text(
                  nextItem.word,
                  style: AppTheme.japaneseMinchoText.copyWith(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    height: 1.08,
                    letterSpacing: 0,
                    color: cs.learningWordForeground.withValues(alpha: 0.64),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectionOverlay(Color color, ColorScheme cs) {
    final overlayOpacity = _swipeProgress * cs.learningSwipeOverlayAlpha;
    final borderOpacity = (0.18 + (_swipeProgress * 0.34)).clamp(0.0, 0.52);
    final borderWidth = 1.2 + (_swipeProgress * 2.2);

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: overlayOpacity),
          borderRadius: BorderRadius.circular(_cardRadius),
          border: Border.all(
            color: color.withValues(alpha: borderOpacity),
            width: borderWidth,
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _buildCard(bool isBookmarked, Color activeColor) {
    final baseColor = context.premiumColors.accent;
    final stackedTopColor = _isSwiping && _swipeProgress > 0
        ? Color.lerp(baseColor, activeColor, _swipeProgress.clamp(0.0, 1.0)) ??
              baseColor
        : baseColor;

    return widget.learningMode == CardStyle.recallMode.code
        ? RecallCardWidget(
            item: widget.item,
            isBookmarked: isBookmarked,
            flipController: widget.flipController,
            onSpeak: widget.onSpeak,
            onBookmarkToggle: widget.onBookmarkToggle,
            stackedTopColor: stackedTopColor,
          )
        : AbsorbCardWidget(
            item: widget.item,
            isBookmarked: isBookmarked,
            flipController: widget.flipController,
            onSpeak: widget.onSpeak,
            onBookmarkToggle: widget.onBookmarkToggle,
            stackedTopColor: stackedTopColor,
          );
  }
}
