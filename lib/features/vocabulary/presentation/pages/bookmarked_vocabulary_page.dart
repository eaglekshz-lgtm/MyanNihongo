import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/app_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/bookmark_providers.dart';
import '../constants/vocabulary_learning_constants.dart';
import '../widgets/learning/learning_screen.dart';

class BookmarkedVocabularyPage extends ConsumerWidget {
  const BookmarkedVocabularyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarkedVocabularyAsync = ref.watch(bookmarkedVocabularyProvider);

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        title: Text(context.l10n.savedWords),
        centerTitle: true,
        backgroundColor: context.premiumColors.ink,
        foregroundColor: context.premiumColors.text,
        surfaceTintColor: Theme.of(context).colorScheme.transparent,
        actions: [
          bookmarkedVocabularyAsync.when(
            data: (vocabulary) => vocabulary.isNotEmpty
                ? PopupMenuButton<_SavedWordsAction>(
                    tooltip: context.l10n.savedWordsActions,
                    color: context.premiumColors.panelElevated,
                    surfaceTintColor: Theme.of(context).colorScheme.transparent,
                    onSelected: (action) {
                      switch (action) {
                        case _SavedWordsAction.copy:
                          _showExtractDialog(context, vocabulary);
                        case _SavedWordsAction.clear:
                          _showClearConfirmation(context, ref);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _SavedWordsAction.copy,
                        child: Row(
                          children: [
                            const Icon(Icons.copy_rounded),
                            const SizedBox(width: 12),
                            Text(context.l10n.copyList),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: _SavedWordsAction.clear,
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              context.l10n.clearSavedWords,
                              style: AppTheme.bodyMedium.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        context.l10n.edit,
                        style: AppTheme.titleMedium.copyWith(
                          color: context.premiumColors.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: bookmarkedVocabularyAsync.when(
          data: (vocabulary) {
            if (vocabulary.isEmpty) {
              return const _EmptyStateWidget();
            }
            return _SavedWordsListView(vocabulary: vocabulary);
          },
          loading: () => const _LoadingStateWidget(),
          error: (error, _) => _ErrorStateWidget(error: error.toString()),
        ),
      ),
    );
  }

  void _showClearConfirmation(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.clearSavedWordsQuestion),
        content: Text(context.l10n.clearSavedWordsContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final repository = ref.read(bookmarkRepositoryProvider);
              await repository.clearAllBookmarks();

              ref.invalidate(allBookmarksProvider);
              ref.invalidate(bookmarkCountProvider);
              ref.invalidate(bookmarkedVocabularyProvider);
              ref.invalidate(bookmarkedIdsProvider);
              ref.invalidate(bookmarkNotifierProvider);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.l10n.savedWordsCleared),
                    backgroundColor: Theme.of(context).colorScheme.success,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(
              context.l10n.clear,
              style: AppTheme.bodyMedium.copyWith(
                color: Theme.of(context).colorScheme.fixedWhite,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showExtractDialog(
    BuildContext context,
    List<VocabularyItemModel> vocabulary,
  ) {
    final buffer = StringBuffer();
    for (final item in vocabulary) {
      buffer.writeln('- `${item.id}` **${item.word}** (${item.reading})');
    }
    final markdownContent = buffer.toString();

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.copySavedWords),
        content: Container(
          width: double.maxFinite,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              markdownContent,
              style: AppTheme.bodySmall.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.close),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: markdownContent));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                        color: Theme.of(context).colorScheme.onInverseSurface,
                      ),
                      const SizedBox(width: 8),
                      Text(context.l10n.savedWordsCopied),
                    ],
                  ),
                  backgroundColor: Theme.of(context).colorScheme.inverseSurface,
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              Navigator.pop(context);
            },
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedCopy01,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            label: Text(context.l10n.copyList),
          ),
        ],
      ),
    );
  }
}

enum _SavedWordsAction { copy, clear }

enum _SavedWordsSort {
  recentlyAdded('Recently added'),
  reading('A-Z by reading'),
  level('By level');

  const _SavedWordsSort(this.label);

  final String label;
}

class _SavedWordsListView extends StatefulWidget {
  const _SavedWordsListView({required this.vocabulary});

  final List<VocabularyItemModel> vocabulary;

  @override
  State<_SavedWordsListView> createState() => _SavedWordsListViewState();
}

class _SavedWordsListViewState extends State<_SavedWordsListView> {
  final TextEditingController _searchController = TextEditingController();
  _SavedWordsSort _sort = _SavedWordsSort.recentlyAdded;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleVocabulary = _visibleVocabulary;
    final wordCount = widget.vocabulary.length;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              22,
              14,
              22,
              visibleVocabulary.isEmpty ? 28 : 16,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SavedWordsSummary(count: wordCount),
                      const SizedBox(height: 24),
                      _SavedWordsSearchField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(height: 30),
                      _SavedWordsToolbar(
                        sort: _sort,
                        visibleCount: visibleVocabulary.length,
                        totalCount: wordCount,
                        onSortChanged: (sort) => setState(() => _sort = sort),
                      ),
                      const SizedBox(height: 16),
                      if (visibleVocabulary.isEmpty)
                        _NoSearchResults(query: _query),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (visibleVocabulary.isNotEmpty)
            _SavedWordsGroupedList(
              vocabulary: visibleVocabulary,
              onTap: (item) => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _SavedWordsDetailPage(
                    vocabulary: visibleVocabulary,
                    initialIndex: visibleVocabulary.indexOf(item),
                  ),
                ),
              ),
            ),
          if (visibleVocabulary.isNotEmpty)
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
        ],
      ),
    );
  }

  List<VocabularyItemModel> get _visibleVocabulary {
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = normalizedQuery.isEmpty
        ? List<VocabularyItemModel>.of(widget.vocabulary)
        : widget.vocabulary.where((item) {
            final searchableText = [
              item.word,
              item.reading,
              item.tag,
              item.partOfSpeech,
              item.translations.english,
              item.translations.burmese,
            ].join(' ').toLowerCase();
            return searchableText.contains(normalizedQuery);
          }).toList();

    switch (_sort) {
      case _SavedWordsSort.recentlyAdded:
        return filtered;
      case _SavedWordsSort.reading:
        return filtered..sort((a, b) {
          final readingComparison = a.reading.compareTo(b.reading);
          if (readingComparison != 0) return readingComparison;
          return a.word.compareTo(b.word);
        });
      case _SavedWordsSort.level:
        return filtered..sort((a, b) {
          final levelComparison = a.tag.compareTo(b.tag);
          if (levelComparison != 0) return levelComparison;
          return a.reading.compareTo(b.reading);
        });
    }
  }
}

class _SavedWordsSummary extends StatelessWidget {
  const _SavedWordsSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final summary = context.l10n.savedWordsSummary(count);
    final countText = '$count';
    final suffix = summary.startsWith(countText)
        ? summary.substring(countText.length)
        : ' $summary';

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$count',
            style: AppTextStyles.titleMedium.copyWith(
              color: palette.accent,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          TextSpan(text: suffix),
        ],
      ),
      style: AppTextStyles.titleMedium.copyWith(
        color: palette.textMuted,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
    );
  }
}

class _SavedWordsSearchField extends StatelessWidget {
  const _SavedWordsSearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return SizedBox(
      height: 54,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTheme.bodyLarge.copyWith(
          color: palette.text,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: context.l10n.searchSavedWords,
          hintStyle: AppTheme.bodyLarge.copyWith(
            color: palette.textMuted,
            fontWeight: FontWeight.w700,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: palette.textMuted,
            size: 24,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 50,
            minHeight: 54,
          ),
          filled: true,
          fillColor: palette.panel,
          contentPadding: const EdgeInsets.fromLTRB(0, 0, 16, 1),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: palette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: palette.accent, width: 1.2),
          ),
        ),
      ),
    );
  }
}

class _SavedWordsToolbar extends StatelessWidget {
  const _SavedWordsToolbar({
    required this.sort,
    required this.visibleCount,
    required this.totalCount,
    required this.onSortChanged,
  });

  final _SavedWordsSort sort;
  final int visibleCount;
  final int totalCount;
  final ValueChanged<_SavedWordsSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final resultLabel = visibleCount == totalCount
        ? context.l10n.wordCount(totalCount)
        : context.l10n.visibleWordCount(
            visibleCount: visibleCount,
            totalCount: totalCount,
          );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.allWordsUpper,
                style: AppTextStyles.eyebrow.copyWith(
                  color: palette.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$resultLabel • ${context.l10n.savedWordsSortLabel(sort)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: palette.textSoft,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        PopupMenuButton<_SavedWordsSort>(
          initialValue: sort,
          tooltip: context.l10n.filterSavedWords,
          color: palette.panelElevated,
          elevation: 0,
          constraints: const BoxConstraints(minWidth: 244, maxWidth: 270),
          offset: const Offset(0, 8),
          position: PopupMenuPosition.under,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: palette.border, width: 1),
          ),
          surfaceTintColor: Theme.of(context).colorScheme.transparent,
          onSelected: onSortChanged,
          itemBuilder: (context) => _SavedWordsSort.values.map((option) {
            final isSelected = option == sort;
            return PopupMenuItem(
              value: option,
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: isSelected
                      ? palette.accent.withValues(alpha: 0.20)
                      : Theme.of(context).colorScheme.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      _sortIcon(option),
                      color: isSelected ? palette.accent : palette.textMuted,
                      size: 18,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        context.l10n.savedWordsSortLabel(option),
                        style: AppTheme.titleMedium.copyWith(
                          color: isSelected ? palette.text : palette.textSoft,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.check_rounded,
                        color: palette.accent,
                        size: 18,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.accent.withValues(alpha: 0.22)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.tune_rounded, color: palette.accent, size: 20),
                const SizedBox(width: 7),
                Text(
                  context.l10n.filter,
                  style: AppTheme.titleMedium.copyWith(
                    color: palette.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: palette.textMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  IconData _sortIcon(_SavedWordsSort sort) {
    switch (sort) {
      case _SavedWordsSort.recentlyAdded:
        return Icons.schedule_rounded;
      case _SavedWordsSort.reading:
        return Icons.sort_by_alpha_rounded;
      case _SavedWordsSort.level:
        return Icons.layers_outlined;
    }
  }
}

class _SavedWordsGroupedList extends StatelessWidget {
  const _SavedWordsGroupedList({required this.vocabulary, required this.onTap});

  final List<VocabularyItemModel> vocabulary;
  final ValueChanged<VocabularyItemModel> onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      sliver: SliverList.builder(
        itemCount: vocabulary.length,
        itemBuilder: (context, index) {
          final isFirst = index == 0;
          final isLast = index == vocabulary.length - 1;
          final radius = BorderRadius.vertical(
            top: isFirst ? const Radius.circular(18) : Radius.zero,
            bottom: isLast ? const Radius.circular(18) : Radius.zero,
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.panel,
                  borderRadius: radius,
                  border: Border.all(color: palette.border),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: _SavedWordTile(
                    item: vocabulary[index],
                    onTap: () => onTap(vocabulary[index]),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return PremiumPanel(
      radius: 18,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Text(
        query.trim().isEmpty
            ? context.l10n.noSavedWordsFound
            : context.l10n.noSavedWordsMatch(query.trim()),
        textAlign: TextAlign.center,
        style: AppTheme.bodyMedium.copyWith(
          color: palette.textMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.18),
          width: 0.8,
        ),
      ),
      child: Text(
        level.trim().isEmpty ? 'N?' : level.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.titleMedium.copyWith(
          color: palette.accent,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

class _SavedWordTile extends StatelessWidget {
  const _SavedWordTile({required this.item, required this.onTap});

  final VocabularyItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final word = item.word.trim().isEmpty ? item.reading : item.word;
    final reading = item.reading.trim();
    final meaning = item.translations.burmese.trim().isNotEmpty
        ? item.translations.burmese.trim()
        : item.translations.english.trim();

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 80,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _LevelBadge(level: item.tag),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.japaneseText.copyWith(
                        color: palette.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _tileSubtitle(reading: reading, meaning: meaning),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: palette.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.chevron_right_rounded,
                color: palette.textMuted,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _tileSubtitle({required String reading, required String meaning}) {
    if (reading.isEmpty) return meaning;
    if (meaning.isEmpty) return reading;
    return '$reading · $meaning';
  }
}

class _SavedWordsDetailPage extends StatefulWidget {
  const _SavedWordsDetailPage({
    required this.vocabulary,
    required this.initialIndex,
  });

  final List<VocabularyItemModel> vocabulary;
  final int initialIndex;

  @override
  State<_SavedWordsDetailPage> createState() => _SavedWordsDetailPageState();
}

class _SavedWordsDetailPageState extends State<_SavedWordsDetailPage> {
  bool _autoRevealMeaning = false;

  void _toggleAutoRevealMeaning() {
    setState(() => _autoRevealMeaning = !_autoRevealMeaning);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        title: Text(context.l10n.savedWord),
        backgroundColor: context.premiumColors.ink,
        foregroundColor: context.premiumColors.text,
        surfaceTintColor: Theme.of(context).colorScheme.transparent,
        actions: [
          IconButton(
            tooltip: _autoRevealMeaning
                ? context.l10n.hideMeaningsTooltip
                : context.l10n.revealMeaningsTooltip,
            onPressed: _toggleAutoRevealMeaning,
            icon: Icon(
              _autoRevealMeaning
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
            ),
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: _SavedWordsLearningView(
          vocabulary: widget.vocabulary,
          initialIndex: widget.initialIndex,
          autoRevealMeaning: _autoRevealMeaning,
        ),
      ),
    );
  }
}

class _SavedWordsLearningView extends ConsumerStatefulWidget {
  const _SavedWordsLearningView({
    required this.vocabulary,
    required this.initialIndex,
    required this.autoRevealMeaning,
  });

  final List<VocabularyItemModel> vocabulary;
  final int initialIndex;
  final bool autoRevealMeaning;

  @override
  ConsumerState<_SavedWordsLearningView> createState() =>
      _SavedWordsLearningViewState();
}

class _SavedWordsLearningViewState
    extends ConsumerState<_SavedWordsLearningView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  final FlutterTts _tts = FlutterTts();
  int _viewingIndex = 0;

  @override
  void initState() {
    super.initState();
    _viewingIndex = widget.initialIndex.clamp(0, widget.vocabulary.length - 1);
    _flipController = AnimationController(
      vsync: this,
      duration: VocabularyLearningConstants.flipDuration,
    );
    _flipController.value = widget.autoRevealMeaning ? 1 : 0;
    _initializeTts();
  }

  @override
  void didUpdateWidget(covariant _SavedWordsLearningView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_viewingIndex >= widget.vocabulary.length) {
      _viewingIndex = (widget.vocabulary.length - 1).clamp(0, 1 << 30);
      _flipController.value = widget.autoRevealMeaning ? 1 : 0;
    }

    if (oldWidget.autoRevealMeaning != widget.autoRevealMeaning) {
      if (widget.autoRevealMeaning) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _tts.stop();
    _flipController.dispose();
    super.dispose();
  }

  Future<void> _initializeTts() async {
    try {
      await _tts.setLanguage(VocabularyLearningConstants.japaneseLanguage);
      await _tts.setSpeechRate(VocabularyLearningConstants.ttsSpeechRate);
      await _tts.setVolume(VocabularyLearningConstants.ttsVolume);
      await _tts.setPitch(VocabularyLearningConstants.ttsPitch);
    } catch (e) {
      AppLogger.warning('TTS init error: $e', 'SavedWords');
    }
  }

  Future<void> _speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      AppLogger.warning('TTS speak error: $e', 'SavedWords');
    }
  }

  @override
  Widget build(BuildContext context) {
    return LearningScreen(
      vocabulary: widget.vocabulary,
      viewingIndex: _viewingIndex,
      lastCompletedCount: _viewingIndex,
      isFinishing: false,
      level: context.l10n.saved,
      learningMode: CardStyle.revealMode.code,
      flipController: _flipController,
      onSpeak: _speak,
      onFlipTap: _handleFlipTap,
      onPrevious: _viewingIndex > 0 ? _goPrevious : null,
      onNext: _viewingIndex < widget.vocabulary.length - 1 ? _goNext : null,
    );
  }

  void _handleFlipTap() {
    if (_flipController.value < 1) {
      _flipController.forward();
      return;
    }
    _flipController.reverse();
  }

  void _goPrevious() {
    if (_viewingIndex <= 0) return;
    setState(() {
      _viewingIndex -= 1;
      _flipController.value = widget.autoRevealMeaning ? 1 : 0;
    });
  }

  void _goNext() {
    if (_viewingIndex >= widget.vocabulary.length - 1) return;
    setState(() {
      _viewingIndex += 1;
      _flipController.value = widget.autoRevealMeaning ? 1 : 0;
    });
  }
}

class _LoadingStateWidget extends StatelessWidget {
  const _LoadingStateWidget();

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: PremiumPanel(
            radius: 20,
            shadow: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: 34,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: 16),
                Text(
                  context.l10n.loadingSavedWords,
                  style: AppTheme.bodyMedium.copyWith(
                    color: palette.textSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyStateWidget extends StatelessWidget {
  const _EmptyStateWidget();

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: PremiumPanel(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Icon(
                      Icons.bookmark_border_rounded,
                      size: 30,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    context.l10n.noSavedWordsYet,
                    textAlign: TextAlign.center,
                    style: AppTheme.titleLarge.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.savedVocabularyAppearHere,
                    textAlign: TextAlign.center,
                    style: AppTheme.bodyMedium.copyWith(
                      color: palette.textMuted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: Text(context.l10n.back),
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

class _ErrorStateWidget extends StatelessWidget {
  const _ErrorStateWidget({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: PremiumPanel(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              borderColor: cs.error.withValues(alpha: 0.24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: cs.error.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: cs.error.withValues(alpha: 0.18),
                      ),
                    ),
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedAlertCircle,
                      size: 28.0,
                      color: cs.error,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    context.l10n.couldNotLoadSavedWords,
                    textAlign: TextAlign.center,
                    style: AppTheme.titleLarge.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTheme.bodySmall.copyWith(
                      color: palette.textMuted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: Text(context.l10n.back),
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
