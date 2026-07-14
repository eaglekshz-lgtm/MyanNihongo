import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/providers/meaning_language_provider.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/romaji_converter.dart';
import '../../../../../core/widgets/premium_surface.dart';
import '../../../data/models/vocabulary_item_model.dart';
import 'learning_card_components.dart';

// ─────────────────────────────────────────────────────────────────────────────
// RevealCardWidget
// ─────────────────────────────────────────────────────────────────────────────
// Layout:
//
//  ┌──────────────────────────────────────────┐
//  │  blue backing card top                   │
//  │  ┌────────────────────────────────────┐  │
//  │  │  white foreground card             │  │
//  │  │  …content…                         │  │
//  │  └────────────────────────────────────┘  │
//  └──────────────────────────────────────────┘
// ─────────────────────────────────────────────────────────────────────────────

class RevealCardWidget extends ConsumerWidget {
  final VocabularyItemModel item;
  final bool isBookmarked;
  final AnimationController flipController;
  final Future<void> Function(String text)? onSpeak;
  final VoidCallback? onBookmarkToggle;
  final Color? stackedTopColor;

  const RevealCardWidget({
    super.key,
    required this.item,
    required this.isBookmarked,
    required this.flipController,
    this.onSpeak,
    this.onBookmarkToggle,
    this.stackedTopColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meaningLanguage = ref.watch(meaningLanguageProvider);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: flipController,
        builder: (context, _) {
          final revealValue = Curves.easeOutCubic.transform(
            flipController.value.clamp(0.0, 1.0),
          );

          return RevealCardContent(
            item: item,
            isBookmarked: isBookmarked,
            revealValue: revealValue,
            meaningLanguage: meaningLanguage,
            onSpeak: onSpeak,
            onBookmarkToggle: onBookmarkToggle,
            stackedTopColor: stackedTopColor,
          );
        },
      ),
    );
  }
}

class RevealCardContent extends StatelessWidget {
  final VocabularyItemModel item;
  final bool isBookmarked;
  final double revealValue;
  final MeaningLanguage meaningLanguage;
  final Future<void> Function(String text)? onSpeak;
  final VoidCallback? onBookmarkToggle;
  final Color? stackedTopColor;

  const RevealCardContent({
    super.key,
    required this.item,
    required this.isBookmarked,
    required this.revealValue,
    required this.meaningLanguage,
    this.onSpeak,
    this.onBookmarkToggle,
    this.stackedTopColor,
  });

  @override
  Widget build(BuildContext context) {
    final isRevealed = revealValue > 0.5;
    final palette = context.premiumColors;
    final neutralText = palette.text;

    return LearningCardShell(
      isBookmarked: isBookmarked,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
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
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 12),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.word,
                            style: AppTheme.japaneseMinchoText.copyWith(
                              color: neutralText,
                              fontSize: 52,
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Reading subtitle — always visible
                        Text(
                          '${item.reading} · ${RomajiConverter.toRomaji(item.reading)}',
                          style: AppTheme.japaneseText.copyWith(
                            color: palette.textMuted,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 26),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          child: isRevealed
                              ? _RevealedContent(
                                  key: const ValueKey('revealed'),
                                  meaning: _meaning,
                                  language: meaningLanguage,
                                )
                              : const _RevealPrompt(key: ValueKey('prompt')),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String get _meaning {
    return meaningLanguage == MeaningLanguage.burmese
        ? item.translations.burmese
        : item.translations.english;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Internal widgets
// ─────────────────────────────────────────────────────────────────────────────

class _RevealedContent extends StatelessWidget {
  final String meaning;
  final MeaningLanguage language;

  const _RevealedContent({
    super.key,
    required this.meaning,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [_MeaningText(meaning: meaning, language: language)],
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
    final neutralText = context.premiumColors.text;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 72,
          height: 1.5,
          decoration: BoxDecoration(
            color: neutralText.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          meaning,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: (isBurmese ? AppTheme.burmeseText : AppTheme.bodyLarge)
              .copyWith(
                color: neutralText,
                fontSize: isBurmese ? 20 : 18,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _RevealPrompt extends StatelessWidget {
  const _RevealPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final promptColor = context.premiumColors.textMuted.withValues(alpha: 0.72);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.keyboard_arrow_down_rounded, color: promptColor, size: 20),
        const SizedBox(width: 4),
        Text(
          context.l10n.tapToRevealMeaning,
          style: AppTheme.bodyLarge.copyWith(
            color: promptColor,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: palette.panelSoft.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(14),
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
