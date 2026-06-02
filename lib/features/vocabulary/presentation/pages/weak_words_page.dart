import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/meaning_language_provider.dart';
import '../../../../core/theme/app_colors.dart';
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
      backgroundColor: PremiumColors.ink,
      body: PremiumAtmosphere(
        child: SafeArea(
          child: Column(
            children: [
              PremiumAppBar(
                title: 'Weak Words',
                onBack: () => Navigator.of(context).pop(),
                actions: [
                  weakWordsAsync.maybeWhen(
                    data: (entries) => _WeakCountPill(count: entries.length),
                    orElse: () => const SizedBox(width: 40),
                  ),
                ],
              ),
              Expanded(
                child: weakWordsAsync.when(
                  data: (entries) {
                    if (entries.isEmpty) {
                      return const _WeakWordsEmptyState();
                    }

                    final highRiskCount = entries
                        .where(
                          (entry) =>
                              entry.hasLowAccuracy || entry.hardCount > 0,
                        )
                        .length;

                    return RefreshIndicator(
                      color: AppColors.greenLight,
                      backgroundColor: PremiumColors.panelElevated,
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
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.greenLight,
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
          backgroundColor: PremiumColors.panelElevated,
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
    return Container(
      constraints: const BoxConstraints(minWidth: 40),
      height: 36,
      margin: const EdgeInsets.only(right: 2),
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: AppColors.greenLight.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.greenLight.withValues(alpha: 0.22),
          width: 0.8,
        ),
      ),
      child: Center(
        child: Text(
          count.toString(),
          style: AppTheme.titleMedium.copyWith(
            color: AppColors.greenLight,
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
    return PremiumPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      radius: 22,
      color: PremiumColors.panelElevated.withValues(alpha: 0.88),
      borderColor: PremiumColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FOCUS QUEUE',
            style: AppTheme.bodySmall.copyWith(
              color: PremiumColors.textMuted,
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
                color: AppColors.greenLight,
              ),
              const SizedBox(width: 10),
              _SummaryMetric(
                value: highRiskCount.toString(),
                label: 'High risk',
                color: AppColors.amber,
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
    return Expanded(
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: PremiumColors.ink.withValues(alpha: 0.48),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PremiumColors.border, width: 0.8),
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
                color: PremiumColors.textMuted,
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
        color: PremiumColors.panelElevated.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scoreColor.withValues(alpha: 0.28),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 26,
            offset: const Offset(0, 14),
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
                        color: PremiumColors.text,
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
                        color: PremiumColors.textMuted,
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
              color: PremiumColors.textSoft,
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
                  color: AppColors.amber,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _WeakWordMetric(
                  label: 'Accuracy',
                  value: entry.accuracyLabel,
                  color: AppColors.greenLight,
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
                  foreground: AppColors.greenLight,
                  background: AppColors.greenLight.withValues(alpha: 0.13),
                  border: AppColors.greenLight.withValues(alpha: 0.30),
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
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: PremiumColors.ink.withValues(alpha: 0.46),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.16), width: 0.8),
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
              color: PremiumColors.textMuted,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: PremiumPanel(
          color: PremiumColors.panel.withValues(alpha: 0.80),
          borderColor: PremiumColors.border,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.greenLight.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.greenLight.withValues(alpha: 0.24),
                    width: 0.8,
                  ),
                ),
                child: const Icon(
                  Icons.task_alt_rounded,
                  color: AppColors.greenLight,
                  size: 38,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'No weak words yet',
                style: AppTheme.titleLarge.copyWith(
                  color: PremiumColors.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Words that need extra review will appear here after quizzes and SRS sessions.',
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(
                  color: PremiumColors.textMuted,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: PremiumPanel(
          shadow: false,
          color: PremiumColors.panel.withValues(alpha: 0.80),
          borderColor: PremiumColors.border,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.amber, size: 38),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTheme.titleMedium.copyWith(
                  color: PremiumColors.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(
                  color: PremiumColors.textMuted,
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
