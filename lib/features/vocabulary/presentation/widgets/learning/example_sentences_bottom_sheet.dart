import 'package:flutter/material.dart';

import '../../../../../core/providers/meaning_language_provider.dart';
import '../../../../../core/theme/app_colors.dart';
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
    backgroundColor: Colors.transparent,
    builder: (context) {
      return DraggableScrollableSheet(
        initialChildSize: 0.82,
        minChildSize: 0.48,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, scrollController) {
          return Theme(
            data: AppTheme.premiumTheme,
            child: ExampleSentencesBottomSheet(
              item: item,
              meaningLanguage: meaningLanguage,
              onSpeak: onSpeak,
              scrollController: scrollController,
            ),
          );
        },
      );
    },
  );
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
    final dividerColor = PremiumColors.border.withValues(alpha: 0.82);
    const mutedText = PremiumColors.textMuted;
    final meaning = meaningLanguage == MeaningLanguage.burmese
        ? item.translations.burmese
        : item.translations.english;

    return Container(
      decoration: const BoxDecoration(
        color: PremiumColors.panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 22),
          Container(
            width: 64,
            height: 5,
            decoration: BoxDecoration(
              color: dividerColor,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Expanded(
            child: ListView(
              controller: scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 28),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Example sentences',
                          style: AppTheme.titleLarge.copyWith(
                            color: PremiumColors.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _CloseButton(onTap: () => Navigator.of(context).pop()),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: _WordSummary(
                    item: item,
                    meaning: meaning,
                    mutedText: mutedText,
                  ),
                ),
                const SizedBox(height: 34),
                Divider(height: 1, color: dividerColor),
                if (item.exampleSentences.isEmpty)
                  const _EmptyExamples(mutedText: mutedText)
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

class _WordSummary extends StatelessWidget {
  final VocabularyItemModel item;
  final String meaning;
  final Color mutedText;

  const _WordSummary({
    required this.item,
    required this.meaning,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    final meaningStyle =
        (meaning.contains(RegExp(r'[\u1000-\u109F]'))
                ? AppTheme.burmeseText
                : AppTheme.titleMedium)
            .copyWith(
              color: mutedText,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.45,
            );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.word,
          style: AppTheme.japaneseMinchoText.copyWith(
            color: PremiumColors.text,
            fontSize: 34,
            fontWeight: FontWeight.w900,
            height: 1.12,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          item.reading,
          style: AppTheme.japaneseText.copyWith(
            color: AppColors.greenLight,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(meaning, style: meaningStyle),
      ],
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
    const accentColor = AppColors.greenLight;
    const exampleTitleColor = AppColors.greenLight;
    const mutedText = PremiumColors.textSoft;
    final quietText = PremiumColors.textMuted.withValues(alpha: 0.54);
    final dividerColor = PremiumColors.border.withValues(alpha: 0.82);
    final translation = meaningLanguage == MeaningLanguage.burmese
        ? sentence.burmese
        : sentence.english;

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 18, 24, 0),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: PremiumColors.panelElevated.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: dividerColor, width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'EXAMPLE ${index + 1}',
                  style: AppTheme.bodySmall.copyWith(
                    color: exampleTitleColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.2,
                    height: 1,
                  ),
                ),
              ),
              _ExampleListenButton(
                onPressed: onSpeak == null
                    ? null
                    : () => onSpeak!(sentence.japanese),
                enabledColor: accentColor,
                disabledColor: quietText,
              ),
            ],
          ),
          const SizedBox(height: 18),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HighlightedJapaneseText(
                        text: sentence.japanese,
                        target: item.word,
                        reading: item.reading,
                        partOfSpeech: item.partOfSpeech,
                        foregroundColor: PremiumColors.text,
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
                                  height: 1.35,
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
}

class _ExampleListenButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Color enabledColor;
  final Color disabledColor;

  const _ExampleListenButton({
    required this.onPressed,
    required this.enabledColor,
    required this.disabledColor,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled ? enabledColor : disabledColor;

    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(Icons.volume_up_rounded, size: 18, color: foreground),
      label: Text(
        'Listen',
        style: AppTheme.bodySmall.copyWith(
          color: foreground,
          fontSize: 13,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: foreground,
        disabledForegroundColor: disabledColor,
        backgroundColor: enabledColor.withValues(alpha: enabled ? 0.10 : 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: enabledColor.withValues(alpha: enabled ? 0.22 : 0.10),
            width: 0.8,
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

    return RichText(
      text: TextSpan(
        style: AppTheme.japaneseText.copyWith(
          color: foregroundColor,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          height: 1.7,
        ),
        children: segments.map((segment) {
          return TextSpan(
            text: segment.text,
            style: segment.highlighted
                ? TextStyle(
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
        'No example sentences available',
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
    const borderColor = PremiumColors.border;
    final iconColor = PremiumColors.textMuted.withValues(alpha: 0.82);
    return Material(
      color: PremiumColors.panelSoft.withValues(alpha: 0.78),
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
