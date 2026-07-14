import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/providers/meaning_language_provider.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/premium_surface.dart';
import '../../../data/models/vocabulary_item_model.dart';
import '../../../domain/services/japanese_highlight_matcher.dart';

Future<void> showExampleSentencesBottomSheet({
  required BuildContext context,
  required VocabularyItemModel item,
  required MeaningLanguage meaningLanguage,
  required Future<void> Function(String text)? onSpeak,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.transparent,
    builder: (context) {
      final mediaQuery = MediaQuery.of(context);
      final availableHeight =
          mediaQuery.size.height -
          mediaQuery.padding.top -
          mediaQuery.padding.bottom;
      final sheetSize = _exampleSheetSizeFor(
        context: context,
        item: item,
        meaningLanguage: meaningLanguage,
        availableHeight: availableHeight,
      );

      return DraggableScrollableSheet(
        initialChildSize: sheetSize,
        minChildSize: sheetSize,
        maxChildSize: sheetSize,
        expand: false,
        builder: (context, scrollController) {
          return ExampleSentencesBottomSheet(
            item: item,
            meaningLanguage: meaningLanguage,
            onSpeak: onSpeak,
            scrollController: scrollController,
          );
        },
      );
    },
  );
}

double _exampleSheetSizeFor({
  required BuildContext context,
  required VocabularyItemModel item,
  required MeaningLanguage meaningLanguage,
  required double availableHeight,
}) {
  final cappedCount = item.exampleSentences.length.clamp(1, 2);
  if (cappedCount == 1) return 0.40;

  final mediaQuery = MediaQuery.of(context);
  final textScaler = MediaQuery.textScalerOf(context);
  final sheetWidth = mediaQuery.size.width;
  final bodyTextWidth = math.max(180.0, sheetWidth - 97.0);
  const sheetHeaderHeight = 89.0;
  const listChromeHeight = 66.0;
  const sheetBreathingRoom = 10.0;

  final measuredCardsHeight = item.exampleSentences
      .take(cappedCount)
      .fold<double>(0, (height, sentence) {
        final translation = meaningLanguage == MeaningLanguage.burmese
            ? sentence.burmese
            : sentence.english;
        return height +
            _measureExampleCardHeight(
              japanese: sentence.japanese,
              translation: translation,
              meaningLanguage: meaningLanguage,
              textWidth: bodyTextWidth,
              textScaler: textScaler,
            );
      });

  final targetHeight =
      sheetHeaderHeight +
      listChromeHeight +
      measuredCardsHeight +
      sheetBreathingRoom;

  return (targetHeight / availableHeight).clamp(0.54, 0.94);
}

double _measureExampleCardHeight({
  required String japanese,
  required String translation,
  required MeaningLanguage meaningLanguage,
  required double textWidth,
  required TextScaler textScaler,
}) {
  final japaneseHeight = _measureTextHeight(
    japanese,
    AppTheme.japaneseText.copyWith(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      height: 1.55,
    ),
    textWidth,
    textScaler,
  );
  final translationHeight = _measureTextHeight(
    translation,
    (meaningLanguage == MeaningLanguage.burmese
            ? AppTheme.burmeseText
            : AppTheme.titleMedium)
        .copyWith(
          fontSize: 16,
          fontStyle: meaningLanguage == MeaningLanguage.english
              ? FontStyle.italic
              : FontStyle.normal,
          fontWeight: FontWeight.w500,
          height: 1.42,
        ),
    textWidth,
    textScaler,
  );
  const cardMarginTop = 12.0;
  const cardVerticalPadding = 38.0;
  const headerHeight = 38.0;
  const headerToBodyGap = 28.0;
  const sentenceToTranslationGap = 18.0;

  return cardMarginTop +
      cardVerticalPadding +
      headerHeight +
      headerToBodyGap +
      japaneseHeight +
      sentenceToTranslationGap +
      translationHeight;
}

double _measureTextHeight(
  String text,
  TextStyle style,
  double width,
  TextScaler textScaler,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout(maxWidth: width);

  return painter.height;
}

class ExampleSentencesBottomSheet extends StatelessWidget {
  final VocabularyItemModel item;
  final MeaningLanguage meaningLanguage;
  final Future<void> Function(String text)? onSpeak;
  final ScrollController scrollController;

  const ExampleSentencesBottomSheet({
    super.key,
    required this.item,
    required this.meaningLanguage,
    required this.onSpeak,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final dividerColor = palette.border.withValues(alpha: 0.82);
    final mutedText = palette.textMuted;

    return Container(
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(top: BorderSide(color: dividerColor, width: 0.8)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 14),
          Container(
            width: 46,
            height: 4,
            decoration: BoxDecoration(
              color: dividerColor,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          context.l10n.exampleSentences,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.titleLarge.copyWith(
                            color: palette.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _CloseButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
          Divider(height: 1, color: dividerColor),
          Expanded(
            child: ListView(
              controller: scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 28),
              children: [
                if (item.exampleSentences.isEmpty)
                  _EmptyExamples(mutedText: mutedText)
                else
                  ...item.exampleSentences.asMap().entries.map((entry) {
                    return _ExampleBlock(
                      index: entry.key,
                      item: item,
                      sentence: entry.value,
                      meaningLanguage: meaningLanguage,
                      onSpeak: onSpeak,
                    );
                  }),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExampleBlock extends StatelessWidget {
  final int index;
  final VocabularyItemModel item;
  final ExampleSentenceModel sentence;
  final MeaningLanguage meaningLanguage;
  final Future<void> Function(String text)? onSpeak;

  const _ExampleBlock({
    required this.index,
    required this.item,
    required this.sentence,
    required this.meaningLanguage,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final accentColor = palette.accent;
    final mutedText = palette.textSoft;
    final quietText = palette.textMuted.withValues(alpha: 0.54);
    final dividerColor = palette.border.withValues(alpha: 0.82);
    final translation = meaningLanguage == MeaningLanguage.burmese
        ? sentence.burmese
        : sentence.english;

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: cs.brightness == Brightness.dark
            ? palette.panelElevated.withValues(alpha: 0.92)
            : Color.alphaBlend(
                accentColor.withValues(alpha: 0.025),
                palette.panel,
              ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: dividerColor, width: 0.7),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(
              alpha: cs.brightness == Brightness.dark ? 0.12 : 0.05,
            ),
            blurRadius: 18,
            offset: const Offset(0, 8),
            spreadRadius: -14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.exampleNumberUpper(index + 1),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: accentColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _ExampleActionButton(
                icon: Icons.copy_rounded,
                tooltip: context.l10n.copy,
                onPressed: () => _copyExampleSentence(context, translation),
                enabledColor: accentColor,
                disabledColor: quietText,
              ),
              const SizedBox(width: 8),
              _ExampleActionButton(
                icon: Icons.volume_up_rounded,
                tooltip: context.l10n.listen,
                onPressed: onSpeak == null
                    ? null
                    : () => onSpeak!(sentence.japanese),
                enabledColor: accentColor,
                disabledColor: quietText,
              ),
            ],
          ),
          const SizedBox(height: 28),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HighlightedJapaneseText(
                        text: sentence.japanese,
                        target: item.word,
                        reading: item.reading,
                        partOfSpeech: item.partOfSpeech,
                        foregroundColor: palette.text,
                        highlightColor: accentColor,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        translation,
                        style:
                            (meaningLanguage == MeaningLanguage.burmese
                                    ? AppTheme.burmeseText
                                    : AppTheme.titleMedium)
                                .copyWith(
                                  color: mutedText,
                                  fontSize: 16,
                                  fontStyle:
                                      meaningLanguage == MeaningLanguage.english
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                  fontWeight: FontWeight.w500,
                                  height: 1.42,
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyExampleSentence(
    BuildContext context,
    String translation,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final copiedMessage = context.l10n.exampleCopied;
    await Clipboard.setData(
      ClipboardData(text: '${sentence.japanese}\n$translation'),
    );

    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            copiedMessage,
            style: AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1200),
        ),
      );
  }
}

class _ExampleActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color enabledColor;
  final Color disabledColor;

  const _ExampleActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.enabledColor,
    required this.disabledColor,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled ? enabledColor : disabledColor;
    final cs = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: cs.brightness == Brightness.dark
            ? enabledColor.withValues(alpha: enabled ? 0.10 : 0.04)
            : enabledColor.withValues(alpha: enabled ? 0.08 : 0.04),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 42,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: enabledColor.withValues(alpha: enabled ? 0.22 : 0.10),
                width: 0.8,
              ),
            ),
            child: Icon(icon, size: 19, color: foreground),
          ),
        ),
      ),
    );
  }
}

class _HighlightedJapaneseText extends StatelessWidget {
  final String text;
  final String target;
  final String reading;
  final String partOfSpeech;
  final Color foregroundColor;
  final Color highlightColor;

  const _HighlightedJapaneseText({
    required this.text,
    required this.target,
    required this.reading,
    required this.partOfSpeech,
    required this.foregroundColor,
    required this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final segments = _splitByHighlightRanges(
      text,
      JapaneseHighlightMatcher.findRanges(
        sentence: text,
        target: target,
        reading: reading,
        partOfSpeech: partOfSpeech,
        dictionaryForm: target,
      ),
    );
    final baseStyle = AppTheme.japaneseText.copyWith(
      color: foregroundColor,
      fontSize: 21,
      fontWeight: FontWeight.w700,
      height: 1.55,
    );

    return RichText(
      text: TextSpan(
        style: baseStyle,
        children: segments.map((segment) {
          return TextSpan(
            text: segment.text,
            style: segment.highlighted
                ? baseStyle.copyWith(
                    color: highlightColor,
                    fontWeight: FontWeight.w900,
                    decoration: TextDecoration.underline,
                    decorationColor: highlightColor.withValues(alpha: 0.22),
                    decorationThickness: 3,
                  )
                : null,
          );
        }).toList(),
      ),
    );
  }

  List<_JapaneseTextSegment> _splitByHighlightRanges(
    String value,
    List<JapaneseHighlightRange> ranges,
  ) {
    if (ranges.isEmpty) return [_JapaneseTextSegment(value, false)];
    final segments = <_JapaneseTextSegment>[];
    var cursor = 0;

    for (final range in ranges) {
      if (range.start > cursor) {
        segments.add(
          _JapaneseTextSegment(value.substring(cursor, range.start), false),
        );
      }
      segments.add(
        _JapaneseTextSegment(value.substring(range.start, range.end), true),
      );
      cursor = range.end;
    }

    if (cursor < value.length) {
      segments.add(_JapaneseTextSegment(value.substring(cursor), false));
    }
    return segments;
  }
}

class _JapaneseTextSegment {
  final String text;
  final bool highlighted;

  const _JapaneseTextSegment(this.text, this.highlighted);
}

class _EmptyExamples extends StatelessWidget {
  final Color mutedText;

  const _EmptyExamples({required this.mutedText});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Text(
        context.l10n.noExampleSentencesAvailable,
        style: AppTheme.titleMedium.copyWith(
          color: mutedText,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CloseButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final borderColor = palette.border;
    final iconColor = palette.textMuted.withValues(alpha: 0.82);
    return Material(
      color: palette.panelSoft.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Icon(Icons.close_rounded, color: iconColor, size: 24),
        ),
      ),
    );
  }
}
