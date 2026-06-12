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

    return Scaffold(
      backgroundColor: context.premiumColors.ink,
      appBar: AppBar(
        title: const Text('Weak Words'),
        actions: [
          weakWordsAsync.maybeWhen(
            data: (entries) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(child: _WeakCountPill(count: entries.length)),
            ),
            orElse: () => const SizedBox(width: 52),
          ),
        ],
      ),
      body: PremiumAtmosphere(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: weakWordsAsync.when(
                  data: (entries) {
                    if (entries.isEmpty) {
                      return const _WeakWordsEmptyState();
                    }

                    final colorScheme = Theme.of(context).colorScheme;
                    final palette = context.premiumColors;
                    final highRiskCount = entries
                        .where(
                          (entry) =>
                              entry.hasLowAccuracy || entry.hardCount > 0,
                        )
                        .length;

                    return RefreshIndicator(
                      color: colorScheme.success,
                      backgroundColor: palette.panelElevated,
                      onRefresh: () async => ref.invalidate(weakWordsProvider),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _WeakWordsSummary(
                              totalCount: entries.length,
                              highRiskCount: highRiskCount,
                            );
                          }

                          final entry = entries[index - 1];
                          return _WeakWordCard(
                            entry: entry,
                            language: language,
                            onHard: () => _recordReview(
                              context,
                              ref,
                              entry,
                              SrsRating.hard,
                            ),
                            onEasy: () => _recordReview(
                              context,
                              ref,
                              entry,
                              SrsRating.easy,
                            ),
                          );
                        },
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemCount: entries.length + 1,
                      ),
                    );
                  },
                  loading: () => Center(
                    child: CircularProgressIndicator(
                      color: Theme.of(context).colorScheme.success,
                    ),
                  ),
                  error: (error, _) => const _WeakWordsMessage(
                    icon: Icons.error_outline_rounded,
                    title: 'Unable to load weak words',
                    message: 'Refresh the page or try again later.',
                  ),
                ),
              ),
            ],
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
        SnackBar(
          content: Text(isEasy ? 'Marked easy' : 'Marked hard'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: context.premiumColors.panelElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } catch (e) {
      AppLogger.warning('SRS review save error: $e', 'WeakWords');
    }
  }
}

class _WeakCountPill extends StatelessWidget {
  const _WeakCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final accent = colorScheme.primary;
    final background = Color.alphaBlend(
      accent.withValues(
        alpha: colorScheme.brightness == Brightness.dark ? 0.18 : 0.10,
      ),
      palette.panelSoft,
    );

    return Container(
      constraints: const BoxConstraints(minWidth: 40),
      height: 36,
      margin: const EdgeInsets.only(right: 2),
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(
            alpha: colorScheme.brightness == Brightness.dark ? 0.30 : 0.22,
          ),
          width: 0.8,
        ),
      ),
      child: Center(
        child: Text(
          count.toString(),
          style: AppTheme.titleMedium.copyWith(
            color: colorScheme.brightness == Brightness.dark
                ? palette.text
                : accent,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class _WeakWordsSummary extends StatelessWidget {
  const _WeakWordsSummary({
    required this.totalCount,
    required this.highRiskCount,
  });

  final int totalCount;
  final int highRiskCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return PremiumPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      radius: 22,
      color: palette.panelElevated.withValues(alpha: 0.88),
      borderColor: palette.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FOCUS QUEUE',
            style: AppTheme.bodySmall.copyWith(
              color: palette.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
              height: 1,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _SummaryMetric(
                value: totalCount.toString(),
                label: 'Weak',
                color: colorScheme.success,
              ),
              const SizedBox(width: 10),
              _SummaryMetric(
                value: highRiskCount.toString(),
                label: 'High risk',
                color: colorScheme.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Expanded(
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: palette.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.border, width: 0.8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.titleLarge.copyWith(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
                height: 1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodySmall.copyWith(
                color: palette.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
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
    final palette = context.premiumColors;
    final meaning = language == MeaningLanguage.burmese
        ? entry.item.translations.burmese
        : entry.item.translations.english;
    final scoreColor = entry.hasLowAccuracy || entry.hardCount > 0
        ? cs.error
        : cs.warning;
    final statusLabel = entry.hasLowAccuracy || entry.hardCount > 0
        ? 'High risk'
        : 'Watch';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: palette.panelElevated.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.japaneseMinchoText.copyWith(
                        color: palette.text,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        height: 1.08,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      entry.item.reading,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyMedium.copyWith(
                        color: palette.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: scoreColor.withValues(alpha: 0.20),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      statusLabel,
                      style: AppTheme.bodySmall.copyWith(
                        color: scoreColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      entry.score.toString(),
                      style: AppTheme.titleMedium.copyWith(
                        color: scoreColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            meaning.isEmpty ? entry.item.translations.english : meaning,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.bodyMedium.copyWith(
              color: palette.textSoft,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.35,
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
                  color: cs.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _WeakWordActionButton(
                  onPressed: onHard,
                  icon: Icons.close_rounded,
                  label: 'Hard',
                  foreground: cs.error,
                  background: cs.error.withValues(alpha: 0.10),
                  border: cs.error.withValues(alpha: 0.28),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WeakWordActionButton(
                  onPressed: onEasy,
                  icon: Icons.check_rounded,
                  label: 'Easy',
                  foreground: cs.success,
                  background: cs.success.withValues(alpha: 0.13),
                  border: cs.success.withValues(alpha: 0.30),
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
    final palette = context.premiumColors;

    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.titleMedium.copyWith(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
              height: 1,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.bodySmall.copyWith(
              color: palette.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeakWordActionButton extends StatelessWidget {
  const _WeakWordActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    required this.foreground,
    required this.background,
    required this.border,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: 0.8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: foreground, size: 19),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: AppTheme.bodyMedium.copyWith(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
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

class _WeakWordsEmptyState extends StatelessWidget {
  const _WeakWordsEmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: PremiumPanel(
          color: palette.panel.withValues(alpha: 0.80),
          borderColor: palette.border,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colorScheme.success.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: colorScheme.success.withValues(alpha: 0.24),
                    width: 0.8,
                  ),
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  color: colorScheme.success,
                  size: 38,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'No weak words yet',
                style: AppTheme.titleLarge.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Words that need extra review will appear here after quizzes and SRS sessions.',
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(
                  color: palette.textMuted,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeakWordsMessage extends StatelessWidget {
  const _WeakWordsMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: PremiumPanel(
          shadow: false,
          color: palette.panel.withValues(alpha: 0.80),
          borderColor: palette.border,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: colorScheme.warning, size: 38),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTheme.titleMedium.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(
                  color: palette.textMuted,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
