import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/bookmark_providers.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../constants/vocabulary_learning_constants.dart';
import '../widgets/learning/absorb_card_widget.dart';

class BookmarkedVocabularyPage extends ConsumerWidget {
  const BookmarkedVocabularyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarkedVocabularyAsync = ref.watch(bookmarkedVocabularyProvider);
    final bookmarkCountAsync = ref.watch(bookmarkCountProvider);

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        title: bookmarkCountAsync.when(
          data: (count) => Text('Bookmarked Words ($count)'),
          loading: () => const Text('Bookmarked Words'),
          error: (_, __) => const Text('Bookmarked Words'),
        ),
        centerTitle: true,
        backgroundColor: context.premiumColors.ink,
        foregroundColor: context.premiumColors.text,
        surfaceTintColor: Theme.of(context).colorScheme.transparent,
        actions: [
          bookmarkedVocabularyAsync.when(
            data: (vocabulary) => vocabulary.isNotEmpty
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: HugeIcon(
                          icon: HugeIcons.strokeRoundedCode,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        tooltip: 'Extract Bookmarks',
                        onPressed: () =>
                            _showExtractDialog(context, vocabulary),
                      ),
                      IconButton(
                        icon: HugeIcon(
                          icon: HugeIcons.strokeRoundedDelete02,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        tooltip: 'Clear all bookmarks',
                        onPressed: () => _showClearConfirmation(context, ref),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: bookmarkedVocabularyAsync.when(
          data: (vocabulary) {
            if (vocabulary.isEmpty) {
              return const _EmptyStateWidget();
            }
            return _VocabularyListWidget(vocabulary: vocabulary);
          },
          loading: () => const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Loading bookmarked words...'),
              ],
            ),
          ),
          error: (error, stack) => _ErrorStateWidget(error: error.toString()),
        ),
      ),
    );
  }

  void _showClearConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Bookmarks?'),
        content: const Text(
          'Are you sure you want to remove all bookmarked words? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final repository = ref.read(bookmarkRepositoryProvider);
              await repository.clearAllBookmarks();

              ref.invalidate(allBookmarksProvider);
              ref.invalidate(bookmarkCountProvider);
              ref.invalidate(bookmarkedVocabularyProvider);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('All bookmarks cleared'),
                    backgroundColor: Theme.of(context).colorScheme.success,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(
              'Clear All',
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Extracted Bookmarks'),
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
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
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
                      const Text('Copied to clipboard'),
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
            label: const Text('Copy All'),
          ),
        ],
      ),
    );
  }
}

// Private Widget Classes

class _EmptyStateWidget extends StatelessWidget {
  const _EmptyStateWidget();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedBookmark01,
              size: 120.0,
              color: Theme.of(
                context,
              ).colorScheme.outline.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            Text(
              'No Bookmarks Yet',
              style: AppTheme.headlineMedium.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Bookmark words while learning to review them later',
              style: AppTheme.bodyMedium.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowLeft01,
                color: Theme.of(context).colorScheme.primary,
              ),
              label: const Text('Back to Home'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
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
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedAlertCircle,
              size: 80.0,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error Loading Bookmarks',
              style: AppTheme.titleLarge.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.errorContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.error.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Error Details',
                    style: AppTheme.bodySmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error,
                    style: AppTheme.bodySmall.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowLeft01,
                color: Theme.of(context).colorScheme.primary,
              ),
              label: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vocabulary list widget with header and scrollable items
class _VocabularyListWidget extends StatefulWidget {
  const _VocabularyListWidget({required this.vocabulary});

  final List<VocabularyItemModel> vocabulary;

  @override
  State<_VocabularyListWidget> createState() => _VocabularyListWidgetState();
}

class _VocabularyListWidgetState extends State<_VocabularyListWidget> {
  String _selectedFilter = 'All';

  List<String> get _availableFilters {
    final filters = <String>{};
    for (final item in widget.vocabulary) {
      filters.add(_VocabularyCardWidget._getJlptLevel(item));
      if (item.partOfSpeech.isNotEmpty) {
        filters.add(item.partOfSpeech.trim());
      }
    }

    final jlptOrder = ['N5', 'N4', 'N3', 'N2', 'N1'];
    final sortedFilters = filters.toList()
      ..sort((a, b) {
        final aIsJlpt = a.startsWith('N') && a.length == 2;
        final bIsJlpt = b.startsWith('N') && b.length == 2;

        if (aIsJlpt && bIsJlpt) {
          return jlptOrder.indexOf(a).compareTo(jlptOrder.indexOf(b));
        } else if (aIsJlpt) {
          return -1;
        } else if (bIsJlpt) {
          return 1;
        }
        return a.compareTo(b);
      });

    return ['All', ...sortedFilters];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final filteredVocabulary = widget.vocabulary.where((item) {
      if (_selectedFilter == 'All') return true;
      if (_selectedFilter.startsWith('N') && _selectedFilter.length == 2) {
        return _VocabularyCardWidget._getJlptLevel(item) == _selectedFilter;
      }
      return item.partOfSpeech.trim() == _selectedFilter;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header with count and Filter button
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: cs.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${filteredVocabulary.length} words bookmarked',
                style: AppTheme.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: cs.primary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedSlidersHorizontal,
                      size: 16.0,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Filter',
                      style: AppTheme.labelLarge.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Filter chips row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            children: _availableFilters.map((filter) {
              final isSelected = filter == _selectedFilter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedFilter = filter),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? cs.primary
                          : cs.surfaceContainerHighest.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isSelected
                            ? cs.primary
                            : cs.outline.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Text(
                      filter,
                      style: AppTheme.labelLarge.copyWith(
                        color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        // List of vocabulary
        Expanded(
          child: filteredVocabulary.isEmpty
              ? Center(
                  child: Text(
                    'No words found for this filter.',
                    style: AppTheme.bodyLarge.copyWith(
                      color: cs.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: filteredVocabulary.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = filteredVocabulary[index];
                    return _VocabularyCardWidget(
                      item: item,
                      vocabulary: filteredVocabulary,
                      index: index,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Individual vocabulary card widget with detailed information
class _VocabularyCardWidget extends StatelessWidget {
  const _VocabularyCardWidget({
    required this.item,
    required this.vocabulary,
    required this.index,
  });

  final VocabularyItemModel item;
  final List<VocabularyItemModel> vocabulary;
  final int index;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final level = _getJlptLevel(item);

    return Material(
      color: cs.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _openDetail(context),
        child: GlassContainer(
          blur: 0.0,
          tintColor: cs.primary,
          tintOpacity: 0.10,
          borderRadius: BorderRadius.circular(24),
          borderColor: cs.primary.withValues(alpha: 0.15),
          borderWidth: 1.0,
          shadow: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _BookmarkListText(item: item)),
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: _JlptChip(level: level),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _PartOfSpeechChip(label: item.partOfSpeech),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _BookmarkedVocabularyDetailPage(
          vocabulary: vocabulary,
          initialIndex: index,
        ),
      ),
    );
  }

  static String _getJlptLevel(VocabularyItemModel item) {
    final tag = item.tag.trim().toUpperCase();
    if (RegExp(r'^N[1-5]$').hasMatch(tag)) return tag;

    if (item.id < 1000) {
      return 'N5';
    } else if (item.id < 2000) {
      return 'N4';
    } else if (item.id < 3000) {
      return 'N3';
    } else if (item.id < 4000) {
      return 'N2';
    } else {
      return 'N1';
    }
  }
}

class _BookmarkListText extends StatelessWidget {
  const _BookmarkListText({required this.item});

  final VocabularyItemModel item;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final displayWord = item.word.trim().isEmpty
        ? item.reading.trim()
        : item.word.trim();
    final subtitle = item.translations.burmese.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          displayWord,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.japaneseText.copyWith(
            color: cs.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            height: 1.2,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.burmeseText.copyWith(
              color: cs.onSurface.withValues(alpha: 0.62),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

class _PartOfSpeechChip extends StatelessWidget {
  const _PartOfSpeechChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final trimmedLabel = label.trim();

    if (trimmedLabel.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        trimmedLabel,
        style: AppTheme.bodySmall.copyWith(
          color: cs.primary.withValues(alpha: 0.82),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _JlptChip extends StatelessWidget {
  const _JlptChip({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (level) {
      'N1' => cs.jlptN1,
      'N2' => cs.jlptN2,
      'N3' => cs.jlptN3,
      'N4' => cs.jlptN4,
      _ => cs.jlptN5,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.26)),
      ),
      child: Text(
        level,
        style: AppTheme.bodySmall.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12,
          height: 1,
        ),
      ),
    );
  }
}

class _BookmarkedVocabularyDetailPage extends ConsumerStatefulWidget {
  const _BookmarkedVocabularyDetailPage({
    required this.vocabulary,
    required this.initialIndex,
  });

  final List<VocabularyItemModel> vocabulary;
  final int initialIndex;

  @override
  ConsumerState<_BookmarkedVocabularyDetailPage> createState() =>
      _BookmarkedVocabularyDetailPageState();
}

class _BookmarkedVocabularyDetailPageState
    extends ConsumerState<_BookmarkedVocabularyDetailPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late int _currentIndex;

  VocabularyItemModel get _currentItem => widget.vocabulary[_currentIndex];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _flipController = AnimationController(
      vsync: this,
      duration: VocabularyLearningConstants.flipDuration,
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = _currentItem;
    final isBookmarkedAsync = ref.watch(
      isVocabularyBookmarkedProvider(item.id.toString()),
    );
    final isBookmarked = isBookmarkedAsync.valueOrNull ?? true;

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        title: const Text('Card Detail'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: _JlptChip(
                level: _VocabularyCardWidget._getJlptLevel(item),
              ),
            ),
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _FlashcardDetailHeader(
                  reading: item.reading,
                  currentIndex: _currentIndex + 1,
                  totalCount: widget.vocabulary.length,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _toggleFlip,
                    child: Center(
                      child: AbsorbCardWidget(
                        key: ValueKey('bookmark-absorb-${item.id}'),
                        item: item,
                        isBookmarked: isBookmarked,
                        flipController: _flipController,
                        stackedTopColor: context.premiumColors.accent,
                        onBookmarkToggle: () {
                          final notifier = ref.read(
                            bookmarkNotifierProvider.notifier,
                          );
                          notifier.toggleBookmark(item.id.toString());
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _BookmarkCardNavigation(
                canGoPrevious: _currentIndex > 0,
                canGoNext: _currentIndex < widget.vocabulary.length - 1,
                onPrevious: () => _goTo(_currentIndex - 1),
                onNext: () => _goTo(_currentIndex + 1),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleFlip() {
    if (_flipController.status == AnimationStatus.dismissed ||
        _flipController.value == 0) {
      _flipController.forward();
    } else if (_flipController.status == AnimationStatus.completed ||
        _flipController.value == 1) {
      _flipController.reverse();
    } else {
      if (_flipController.value < 0.5) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    }
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.vocabulary.length) return;

    setState(() {
      _currentIndex = index;
      _flipController.value = 0;
    });
  }
}

class _FlashcardDetailHeader extends StatelessWidget {
  const _FlashcardDetailHeader({
    required this.reading,
    required this.currentIndex,
    required this.totalCount,
  });

  final String reading;
  final int currentIndex;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return PremiumPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      radius: 22,
      color: colorScheme.brightness == Brightness.dark
          ? palette.panel.withValues(alpha: 0.74)
          : palette.panel,
      shadow: false,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colorScheme.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colorScheme.success.withValues(alpha: 0.20),
                width: 0.8,
              ),
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: colorScheme.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reading,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.japaneseText.copyWith(
                    color: palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Tap the card to flip',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: palette.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.brightness == Brightness.dark
                  ? palette.panelSoft.withValues(alpha: 0.82)
                  : palette.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.border, width: 0.8),
            ),
            child: Text(
              '$currentIndex/$totalCount',
              style: AppTheme.bodySmall.copyWith(
                color: colorScheme.success,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookmarkCardNavigation extends StatelessWidget {
  const _BookmarkCardNavigation({
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.panel.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: colorScheme.success.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _NavigationButton(
              icon: HugeIcons.strokeRoundedArrowLeft01,
              label: 'Previous',
              enabled: canGoPrevious,
              onTap: onPrevious,
            ),
          ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: palette.borderStrong,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: _NavigationButton(
              icon: HugeIcons.strokeRoundedArrowRight01,
              label: 'Next',
              enabled: canGoNext,
              trailingIcon: true,
              onTap: onNext,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.trailingIcon = false,
  });

  final List<List<dynamic>> icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final color = enabled
        ? colorScheme.success
        : palette.textMuted.withValues(alpha: 0.45);
    final iconWidget = HugeIcon(icon: icon, color: color, size: 24.0);
    final labelWidget = Text(
      label,
      style: AppTheme.bodyLarge.copyWith(
        color: color,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    );

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: trailingIcon
                ? [labelWidget, const SizedBox(width: 6), iconWidget]
                : [iconWidget, const SizedBox(width: 6), labelWidget],
          ),
        ),
      ),
    );
  }
}
