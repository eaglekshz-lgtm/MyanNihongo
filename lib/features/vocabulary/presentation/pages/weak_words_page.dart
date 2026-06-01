import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/meaning_language_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../../../core/utils/logger.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../data/providers/weak_words_provider.dart';
import '../../domain/services/srs_scheduler.dart';

class WeakWordsPage extends ConsumerWidget {
  const WeakWordsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weakWordsAsync = ref.watch(weakWordsProvider);
    final language = ref.watch(meaningLanguageProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: PremiumColors.ink,
      appBar: AppBar(
        title: const Text('Weak Words'),
        backgroundColor: PremiumColors.ink,
        foregroundColor: PremiumColors.text,
        surfaceTintColor: Colors.transparent,
        actions: [
          weakWordsAsync.maybeWhen(
            data: (entries) => Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  entries.length.toString(),
                  style: AppTheme.titleMedium.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: weakWordsAsync.when(
          data: (entries) {
            if (entries.isEmpty) {
              return const _WeakWordsEmptyState();
            }

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(weakWordsProvider),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return _WeakWordCard(
                    entry: entry,
                    language: language,
                    onHard: () =>
                        _recordReview(context, ref, entry, SrsRating.hard),
                    onEasy: () =>
                        _recordReview(context, ref, entry, SrsRating.easy),
                  );
                },
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemCount: entries.length,
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load weak words.',
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(color: PremiumColors.text),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _recordReview(
    BuildContext context,
    WidgetRef ref,
    WeakWordEntry entry,
    SrsRating rating,
  ) async {
    final isEasy = rating == SrsRating.easy;
    final vocabularyId = entry.item.id.toString();

    try {
      final repository = ref.read(vocabularyRepositoryProvider);
      await repository.updateUserProgress(vocabularyId, isEasy);
      ref.invalidate(userProgressProvider(vocabularyId));
    } catch (e) {
      AppLogger.warning('Progress save error: $e', 'WeakWords');
    }

    try {
      await ref
          .read(srsReviewRecorderProvider)
          .record(
            vocabularyId: vocabularyId,
            rating: rating,
            level: entry.item.tag,
            wordType: entry.item.partOfSpeech,
          );
      await ref.read(userStreakProvider.notifier).recordStudySession();
      ref.invalidate(weakWordsProvider);
      ref.invalidate(weakWordsCountProvider);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEasy ? 'Marked easy' : 'Marked hard')),
      );
    } catch (e) {
      AppLogger.warning('SRS review save error: $e', 'WeakWords');
    }
  }
}

class _WeakWordCard extends StatelessWidget {
  const _WeakWordCard({
    required this.entry,
    required this.language,
    required this.onHard,
    required this.onEasy,
  });

  final WeakWordEntry entry;
  final MeaningLanguage language;
  final VoidCallback onHard;
  final VoidCallback onEasy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final meaning = language == MeaningLanguage.burmese
        ? entry.item.translations.burmese
        : entry.item.translations.english;
    final scoreColor = entry.hasLowAccuracy || entry.hardCount > 0
        ? cs.error
        : cs.warning;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: PremiumColors.panel.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scoreColor.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.item.word,
                      style: AppTheme.japaneseText.copyWith(
                        color: PremiumColors.text,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.item.reading,
                      style: AppTheme.bodyMedium.copyWith(
                        color: PremiumColors.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'Score ${entry.score}',
                  style: AppTheme.bodySmall.copyWith(
                    color: scoreColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            meaning.isEmpty ? entry.item.translations.english : meaning,
            style: AppTheme.bodyMedium.copyWith(
              color: PremiumColors.textSoft,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _WeakWordMetric(
                  label: 'Mistakes',
                  value: entry.mistakeCount.toString(),
                  color: cs.error,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _WeakWordMetric(
                  label: 'Hard',
                  value: entry.hardCount.toString(),
                  color: cs.warning,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _WeakWordMetric(
                  label: 'Accuracy',
                  value: entry.accuracyLabel,
                  color: cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onHard,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Hard'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onEasy,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Easy'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeakWordMetric extends StatelessWidget {
  const _WeakWordMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.titleMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.bodySmall.copyWith(
              color: cs.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeakWordsEmptyState extends StatelessWidget {
  const _WeakWordsEmptyState();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.task_alt_rounded, color: cs.success, size: 58),
            const SizedBox(height: 16),
            Text(
              'No weak words yet',
              style: AppTheme.titleLarge.copyWith(
                color: cs.onSurface,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
