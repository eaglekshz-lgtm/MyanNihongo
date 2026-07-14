import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/premium_surface.dart';
import '../../../../../core/providers/meaning_language_provider.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../data/models/vocabulary_item_model.dart';
import 'example_sentences_bottom_sheet.dart';
import 'learning_card_components.dart';

class AbsorbCardWidget extends ConsumerWidget {
  final VocabularyItemModel item;
  final bool isBookmarked;
  final AnimationController flipController;
  final Future<void> Function(String text)? onSpeak;
  final VoidCallback? onBookmarkToggle;
  final Future<void> Function(VocabularyItemModel item)? onWrite;
  final Color? stackedTopColor;

  const AbsorbCardWidget({
    super.key,
    required this.item,
    required this.isBookmarked,
    required this.flipController,
    this.onSpeak,
    this.onBookmarkToggle,
    this.onWrite,
    this.stackedTopColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meaningLanguage = ref.watch(meaningLanguageProvider);
    final palette = context.premiumColors;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: flipController,
        builder: (context, _) {
          final isFlipped = flipController.value >= 0.5;
          final angle = flipController.value * 3.14;

          final card = LearningCardShell(
            isBookmarked: isBookmarked,
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
            child: Transform(
              transform: Matrix4.rotationY(isFlipped ? 3.14 : 0),
              alignment: Alignment.center,
              child: StudyModeCardContent(
                item: item,
                isFlipped: isFlipped,
                isBookmarked: isBookmarked,
                onSpeak: onSpeak,
                onBookmarkToggle: onBookmarkToggle,
                onWrite: onWrite,
                meaningLanguage: meaningLanguage,
              ),
            ),
          );

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: CustomPaint(
              painter: OuterTopBorderPainter(
                color: stackedTopColor ?? palette.accent,
                borderRadius: 28,
                backgroundColor: palette.panelElevated,
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 3.5),
                child: card,
              ),
            ),
          );
        },
      ),
    );
  }
}

class StudyModeCardContent extends StatelessWidget {
  final VocabularyItemModel item;
  final bool isFlipped;
  final bool isBookmarked;
  final Future<void> Function(String text)? onSpeak;
  final VoidCallback? onBookmarkToggle;
  final Future<void> Function(VocabularyItemModel item)? onWrite;
  final MeaningLanguage meaningLanguage;

  const StudyModeCardContent({
    super.key,
    required this.item,
    required this.isFlipped,
    required this.isBookmarked,
    this.onSpeak,
    this.onBookmarkToggle,
    this.onWrite,
    required this.meaningLanguage,
  });

  @override
  Widget build(BuildContext context) {
    if (!isFlipped) {
      return Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryBadge(category: item.partOfSpeech),
              const Spacer(),
              _BookmarkButton(
                isBookmarked: isBookmarked,
                onPressed: onBookmarkToggle,
              ),
            ],
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(child: _buildFrontContent(context)),
                  ),
                );
              },
            ),
          ),
          Divider(
            height: 1,
            color: context.premiumColors.border.withValues(alpha: 0.78),
          ),
          const SizedBox(height: 10),
          _AbsorbActionRow(
            onSpeak: onSpeak,
            onWrite: onWrite,
            item: item,
            meaningLanguage: meaningLanguage,
            elevated: false,
          ),
        ],
      );
    } else {
      return LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedHeight = constraints.maxHeight.isFinite;
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: hasBoundedHeight ? constraints.maxHeight : 0,
              ),
              child: Center(child: _buildBack(context)),
            ),
          );
        },
      );
    }
  }

  Widget _buildFrontContent(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            item.word,
            style: AppTheme.japaneseMinchoText.copyWith(
              color: context.premiumColors.text,
              fontSize: 54,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),
        _ReadingText(reading: item.reading),
        const SizedBox(height: 16),
        _MeaningText(
          meaning: meaningLanguage == MeaningLanguage.burmese
              ? item.translations.burmese
              : item.translations.english,
          language: meaningLanguage,
        ),
      ],
    );
  }

  Widget _buildBack(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        if (item.exampleSentences.isEmpty) ...[
          const SizedBox(height: 28),
          Icon(
            Icons.info_outline,
            size: 38,
            color: context.premiumColors.textMuted.withValues(alpha: 0.62),
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.noExampleSentencesAvailable,
            style: AppTheme.bodyLarge.copyWith(
              color: context.premiumColors.textSoft,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ] else ...[
          Center(
            child: Text(
              context.l10n.exampleSentences,
              style: AppTheme.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: context.premiumColors.accent,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(height: 18),
          ...item.exampleSentences.asMap().entries.map((entry) {
            final index = entry.key;
            final sentence = entry.value;
            return _buildExampleSentence(context, index, sentence);
          }),
        ],
      ],
    );
  }

  Widget _buildExampleSentence(
    BuildContext context,
    int index,
    dynamic sentence,
  ) {
    final palette = context.premiumColors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.panel.withValues(alpha: 0.76),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.border, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildExampleBadge(context, index),
                _buildActionButtons(context, sentence),
              ],
            ),
            const SizedBox(height: 12),
            _buildJapaneseSentence(context, sentence),
            const SizedBox(height: 12),
            _buildTranslations(context, sentence),
          ],
        ),
      ),
    );
  }

  Widget _buildExampleBadge(BuildContext context, int index) {
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.24),
          width: 0.7,
        ),
      ),
      child: Text(
        context.l10n.exampleNumber(index + 1),
        style: AppTheme.bodySmall.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: palette.accent,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildJapaneseSentence(BuildContext context, dynamic sentence) {
    return Text(
      sentence.japanese,
      style: AppTheme.japaneseText.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: context.premiumColors.text,
        height: 1.4,
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, dynamic sentence) {
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.panelSoft.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: palette.border.withValues(alpha: 0.88),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.accent.withValues(alpha: 0.04),
            blurRadius: 8,
            spreadRadius: -8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onSpeak != null) ...[
            _buildIconButton(
              context: context,
              icon: Icons.volume_up_rounded,
              tooltip: context.l10n.listen,
              onTap: () => onSpeak!(sentence.japanese),
              iconColor: palette.accent,
              pressedColor: palette.accent,
            ),
            const SizedBox(width: 3),
          ],
          _buildIconButton(
            context: context,
            icon: Icons.copy_rounded,
            tooltip: context.l10n.copy,
            onTap: () => _copyToClipboard(context, sentence.japanese),
            iconColor: palette.textSoft,
            pressedColor: palette.textSoft,
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton({
    required BuildContext context,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required Color iconColor,
    required Color pressedColor,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Theme.of(context).colorScheme.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          splashColor: pressedColor.withValues(alpha: 0.12),
          highlightColor: pressedColor.withValues(alpha: 0.08),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 17, color: iconColor),
          ),
        ),
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.japaneseSentenceCopied),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildTranslations(BuildContext context, dynamic sentence) {
    final palette = context.premiumColors;
    final translationText = meaningLanguage == MeaningLanguage.burmese
        ? sentence.burmese
        : sentence.english;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.panelSoft.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.language, size: 22, color: palette.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  translationText,
                  style: meaningLanguage == MeaningLanguage.burmese
                      ? AppTheme.burmeseText.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: palette.textSoft,
                          height: 1.6,
                        )
                      : AppTheme.bodyMedium.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: palette.textSoft,
                          height: 1.5,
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

class _ReadingText extends StatelessWidget {
  final String reading;
  const _ReadingText({required this.reading});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.24),
          width: 1.0,
        ),
      ),
      child: Text(
        reading,
        style: AppTheme.japaneseText.copyWith(
          color: palette.accent,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _MeaningText extends StatelessWidget {
  final String meaning;
  final MeaningLanguage language;

  const _MeaningText({required this.meaning, required this.language});

  @override
  Widget build(BuildContext context) {
    final isBurmese = language == MeaningLanguage.burmese;

    return Text(
      meaning,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: (isBurmese ? AppTheme.burmeseText : AppTheme.bodyLarge).copyWith(
        color: context.premiumColors.text,
        fontSize: isBurmese ? 18 : 18,
        fontWeight: FontWeight.w800,
        height: isBurmese ? 1.5 : 1.24,
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  final bool isBookmarked;
  final VoidCallback? onPressed;

  const _BookmarkButton({required this.isBookmarked, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: palette.panelSoft.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.border, width: 1.0),
          ),
          child: Icon(
            isBookmarked
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            color: isBookmarked
                ? palette.accent
                : palette.textMuted.withValues(alpha: 0.62),
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _AbsorbActionRow extends StatelessWidget {
  final Future<void> Function(String text)? onSpeak;
  final Future<void> Function(VocabularyItemModel item)? onWrite;
  final VocabularyItemModel item;
  final MeaningLanguage meaningLanguage;
  final bool elevated;

  const _AbsorbActionRow({
    required this.onSpeak,
    required this.onWrite,
    required this.item,
    required this.meaningLanguage,
    required this.elevated,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final buttonWidth = ((constraints.maxWidth - (gap * 2)) / 3)
            .clamp(72.0, 96.0)
            .toDouble();

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _AbsorbUtilityButton(
              icon: Icons.volume_up_rounded,
              label: context.l10n.listen,
              elevated: elevated,
              width: buttonWidth,
              onTap: onSpeak == null ? null : () => onSpeak!(item.word),
            ),
            const SizedBox(width: gap),
            _AbsorbUtilityButton(
              icon: Icons.edit_outlined,
              label: context.l10n.trace,
              elevated: elevated,
              width: buttonWidth,
              onTap: onWrite == null ? null : () => onWrite!(item),
            ),
            const SizedBox(width: gap),
            _AbsorbUtilityButton(
              icon: Icons.format_quote_rounded,
              label: context.l10n.examples,
              elevated: elevated,
              width: buttonWidth,
              onTap: () => showExampleSentencesBottomSheet(
                context: context,
                item: item,
                meaningLanguage: meaningLanguage,
                onSpeak: onSpeak,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AbsorbUtilityButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool elevated;
  final double width;
  final VoidCallback? onTap;

  const _AbsorbUtilityButton({
    required this.icon,
    required this.label,
    required this.elevated,
    required this.width,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final cs = Theme.of(context).colorScheme;
    final currentBg = cs.brightness == Brightness.dark
        ? palette.panelSoft.withValues(alpha: 0.78)
        : cs.surfaceContainerHighest;
    final currentBorder = palette.border;
    final currentTextColor = palette.textSoft;

    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Theme.of(context).colorScheme.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: currentBg,
                  border: Border.all(color: currentBorder, width: 1.1),
                ),
                child: Icon(icon, color: currentTextColor, size: 22),
              ),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: currentTextColor,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
