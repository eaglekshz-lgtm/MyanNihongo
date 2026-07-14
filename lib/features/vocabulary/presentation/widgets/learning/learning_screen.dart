import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myan_nihongo/core/enums/app_enums.dart';
import 'package:myan_nihongo/core/localization/app_localizations.dart';
import 'package:myan_nihongo/core/widgets/premium_surface.dart';
import '../../../../../core/providers/meaning_language_provider.dart';
import '../../../../../core/widgets/mesh_background.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../data/models/vocabulary_item_model.dart';
import '../../../data/providers/bookmark_providers.dart';
import '../../../data/providers/vocabulary_provider.dart';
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
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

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
    this.onPrevious,
    this.onNext,
  });

  @override
  ConsumerState<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends ConsumerState<LearningScreen> {
  double _swipeProgress = 0.0;
  bool _isSwipingRight = false;
  bool _isSwiping = false;

  @override
  Widget build(BuildContext context) {
    final currentItem = widget.vocabulary[widget.viewingIndex];
    final cs = Theme.of(context).colorScheme;
    final isBookmarkedAsync = ref.watch(
      isVocabularyBookmarkedProvider(currentItem.id.toString()),
    );
    final isBookmarked = isBookmarkedAsync.valueOrNull ?? false;
    final effectiveLearningMode =
        widget.learningMode ?? CardStyle.revealMode.code;
    final isRevealMode = effectiveLearningMode == CardStyle.revealMode.code;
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
          if (isRevealMode) ...[
            _buildRevealUtilityBar(context, currentItem, meaningLanguage),
            const SizedBox(height: 12),
            _buildCardNavigationBar(context),
          ],
          if (!isRevealMode) const SizedBox(height: 24),
        ],
      ),
    );

    return !isRevealMode && cs.usesLearningMesh
        ? MeshBackground(child: content)
        : content;
  }

  Widget _buildRevealUtilityBar(
    BuildContext context,
    VocabularyItemModel item,
    MeaningLanguage meaningLanguage,
  ) {
    final l10n = context.l10n;

    return SizedBox(
      height: 58,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Row(
          children: [
            Expanded(
              child: _RevealUtilityTab(
                icon: Icons.volume_up_rounded,
                label: l10n.listen,
                onTap: widget.onSpeak == null
                    ? null
                    : () => widget.onSpeak!(item.word),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RevealUtilityTab(
                icon: Icons.edit_outlined,
                label: l10n.trace,
                onTap: () => _openWritingPractice(item),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RevealUtilityTab(
                icon: Icons.chat_bubble_outline_rounded,
                label: l10n.example,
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

  Widget _buildCardNavigationBar(BuildContext context) {
    final palette = context.premiumColors;
    final accent = palette.accent;
    final canGoPrevious = widget.viewingIndex > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: _CardNavigationButton(
              label: context.l10n.previousShort,
              icon: Icons.chevron_left_rounded,
              color: palette.textSoft,
              backgroundColor: palette.panelSoft.withValues(alpha: 0.72),
              borderColor: palette.border,
              onTap: canGoPrevious ? widget.onPrevious : null,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: _CardNavigationButton(
              label: context.l10n.next,
              icon: Icons.chevron_right_rounded,
              iconAfterLabel: true,
              color: accent,
              backgroundColor: accent.withValues(alpha: 0.10),
              borderColor: accent.withValues(alpha: 0.30),
              onTap: widget.onNext,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVocabularyCard(VocabularyItemModel item, bool isBookmarked) {
    final cs = Theme.of(context).colorScheme;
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
        previousItem: previousItem,
        nextItem: nextItem,
        learningMode: widget.learningMode ?? CardStyle.revealMode.code,
        flipController: widget.flipController,
        isBookmarked: isBookmarked,
        onFlipTap: widget.onFlipTap,
        onSpeak: widget.onSpeak,
        swipeEnabled: true,
        canSwipeLeft: canGoPrevious,
        canSwipeRight: widget.onNext != null,
        leftSwipeColor: cs.previousCardText,
        rightSwipeColor: context.premiumColors.accent,
        onBookmarkToggle: () {
          final notifier = ref.read(bookmarkNotifierProvider.notifier);
          notifier.toggleBookmark(item.id.toString());
        },
        onWrite: _openWritingPractice,
        onSwipeLeft: () {
          setState(() {
            _isSwiping = false;
            _swipeProgress = 0.0;
          });
          widget.onPrevious?.call();
        },
        onSwipeRight: () {
          setState(() {
            _isSwiping = false;
            _swipeProgress = 0.0;
          });
          widget.onNext?.call();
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

  Future<void> _openWritingPractice(VocabularyItemModel item) {
    return showDialog<void>(
      context: context,
      builder: (context) => _WritingPracticeDialog(item: item),
    );
  }
}

String _writingPracticeKey(String vocabularyId) =>
    'writing_practice_strokes_$vocabularyId';

class _WritingPracticeDialog extends ConsumerStatefulWidget {
  final VocabularyItemModel item;

  const _WritingPracticeDialog({required this.item});

  @override
  ConsumerState<_WritingPracticeDialog> createState() =>
      _WritingPracticeDialogState();
}

class _WritingPracticeDialogState
    extends ConsumerState<_WritingPracticeDialog> {
  final List<List<Offset>> _strokes = [];
  bool _hasLoadedSavedStrokes = false;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasLoadedSavedStrokes) return;
    _hasLoadedSavedStrokes = true;
    _loadSavedStrokes();
  }

  void _loadSavedStrokes() {
    final prefs = ref.read(appPreferencesBoxProvider);
    final saved = prefs.get(_writingPracticeKey(widget.item.id.toString()));
    final parsed = _decodeStrokes(saved);
    if (parsed.isEmpty) return;
    setState(() {
      _strokes
        ..clear()
        ..addAll(parsed);
    });
  }

  Future<void> _saveStrokes({required bool closeAfterSave}) async {
    setState(() => _isSaving = true);

    final prefs = ref.read(appPreferencesBoxProvider);
    await prefs.put(
      _writingPracticeKey(widget.item.id.toString()),
      _encodeStrokes(_strokes),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.writingPracticeSaved),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.inverseSurface,
      ),
    );

    if (closeAfterSave && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _clearStrokes() async {
    setState(() {
      _strokes.clear();
    });
    final prefs = ref.read(appPreferencesBoxProvider);
    await prefs.delete(_writingPracticeKey(widget.item.id.toString()));
  }

  void _startStroke(DragStartDetails details) {
    setState(() {
      _strokes.add([details.localPosition]);
    });
  }

  void _extendStroke(DragUpdateDetails details) {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.last.add(details.localPosition);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final word = widget.item.word.trim().isEmpty
        ? widget.item.reading
        : widget.item.word;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      backgroundColor: palette.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.writingPractice,
                          style: AppTheme.titleLarge.copyWith(
                            color: palette.text,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: palette.accent, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: cs.shadow.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: _startStroke,
                          onPanUpdate: _extendStroke,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(
                                painter: _WhiteboardPainter(
                                  strokes: _strokes,
                                  guideText: word,
                                  inkColor: palette.accent,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.writingPracticeInstruction,
                textAlign: TextAlign.center,
                style: AppTheme.bodySmall.copyWith(
                  color: palette.textMuted,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _WritingActionButton(
                      label: context.l10n.clear,
                      icon: Icons.delete_outline_rounded,
                      onPressed: _strokes.isEmpty ? null : _clearStrokes,
                      backgroundColor: palette.panelSoft,
                      foregroundColor: palette.text,
                      borderColor: palette.border,
                      shadowColor: cs.shadow,
                      disabledBackgroundColor: palette.panelSoft.withValues(
                        alpha: 0.68,
                      ),
                      disabledForegroundColor: palette.textMuted.withValues(
                        alpha: 0.72,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _WritingActionButton(
                      label: _isSaving
                          ? context.l10n.saving
                          : context.l10n.save,
                      icon: Icons.save_rounded,
                      onPressed: _isSaving || _strokes.isEmpty
                          ? null
                          : () => _saveStrokes(closeAfterSave: true),
                      isLoading: _isSaving,
                      backgroundColor: palette.accent,
                      foregroundColor: palette.onAccent,
                      borderColor: palette.onAccent.withValues(alpha: 0.24),
                      shadowColor: palette.accent,
                      disabledBackgroundColor: palette.accent.withValues(
                        alpha: 0.42,
                      ),
                      disabledForegroundColor: palette.onAccent.withValues(
                        alpha: 0.82,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WritingActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final Color shadowColor;
  final Color disabledBackgroundColor;
  final Color disabledForegroundColor;

  const _WritingActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.shadowColor,
    required this.disabledBackgroundColor,
    required this.disabledForegroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null || isLoading;
    final effectiveBackground = isEnabled
        ? backgroundColor
        : disabledBackgroundColor;
    final effectiveForeground = isEnabled
        ? foregroundColor
        : disabledForegroundColor;
    final effectiveBorder = isEnabled
        ? borderColor
        : Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.36);
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          height: 52,
          decoration: BoxDecoration(
            color: effectiveBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: effectiveBorder, width: 1.15),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: cs.shadow.withValues(
                        alpha: cs.brightness == Brightness.dark ? 0.20 : 0.08,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                      spreadRadius: -8,
                    ),
                    BoxShadow(
                      color: shadowColor.withValues(
                        alpha: cs.brightness == Brightness.dark ? 0.18 : 0.14,
                      ),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                      spreadRadius: -11,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: effectiveForeground,
                  ),
                )
              else
                Icon(icon, size: 19, color: effectiveForeground),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodyMedium.copyWith(
                    color: effectiveForeground,
                    fontSize: 15,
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

class _WhiteboardPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final String guideText;
  final Color inkColor;

  const _WhiteboardPainter({
    required this.strokes,
    required this.guideText,
    required this.inkColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE8E8EF)
      ..strokeWidth = 1;
    const gridSpacing = 32.0;

    for (var x = gridSpacing; x < size.width; x += gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = gridSpacing; y < size.height; y += gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final guidePaint = Paint()
      ..color = const Color(0xFFD7D8E0)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      guidePaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      guidePaint,
    );

    final trimmedGuide = guideText.trim();
    if (trimmedGuide.isNotEmpty) {
      final guidePainter = TextPainter(
        text: TextSpan(
          text: trimmedGuide,
          style: AppTheme.japaneseMinchoText.copyWith(
            color: const Color(0xFF1D1B25).withValues(alpha: 0.085),
            fontSize: (size.width * 0.26).clamp(52.0, 92.0),
            fontWeight: FontWeight.w900,
            height: 1.05,
            letterSpacing: 0,
          ),
        ),
        maxLines: 2,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width - 32);

      guidePainter.paint(
        canvas,
        Offset(
          (size.width - guidePainter.width) / 2,
          (size.height - guidePainter.height) / 2,
        ),
      );
    }

    final inkPaint = Paint()
      ..color = inkColor
      ..strokeWidth = 4.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 2.2, inkPaint);
        continue;
      }

      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var index = 1; index < stroke.length; index++) {
        path.lineTo(stroke[index].dx, stroke[index].dy);
      }
      canvas.drawPath(path, inkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WhiteboardPainter oldDelegate) {
    return true;
  }
}

List<List<Map<String, double>>> _encodeStrokes(List<List<Offset>> strokes) {
  return strokes
      .map(
        (stroke) =>
            stroke.map((point) => {'x': point.dx, 'y': point.dy}).toList(),
      )
      .toList();
}

List<List<Offset>> _decodeStrokes(Object? raw) {
  if (raw is! List) return const [];

  final strokes = <List<Offset>>[];
  for (final rawStroke in raw) {
    if (rawStroke is! List) continue;

    final stroke = <Offset>[];
    for (final rawPoint in rawStroke) {
      if (rawPoint is! Map) continue;
      final x = rawPoint['x'];
      final y = rawPoint['y'];
      if (x is num && y is num) {
        stroke.add(Offset(x.toDouble(), y.toDouble()));
      }
    }
    if (stroke.isNotEmpty) strokes.add(stroke);
  }

  return strokes;
}

class _RevealUtilityTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _RevealUtilityTab({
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
