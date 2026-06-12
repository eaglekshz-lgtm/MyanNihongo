import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../data/providers/streak_provider.dart';

class StreakCardWidget extends ConsumerWidget {
  const StreakCardWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(streakStatsProvider);
    final streakAsync = ref.watch(userStreakProvider);
    final studyDates = streakAsync.valueOrNull?.studyDates ?? [];

    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeekDate = DateTime(
      startOfWeek.year,
      startOfWeek.month,
      startOfWeek.day,
    );

    int daysStudiedThisWeek = 0;
    for (int i = 0; i < 7; i++) {
      final date = startOfWeekDate.add(Duration(days: i));
      final hasStudied = studyDates.any(
        (d) =>
            d.year == date.year && d.month == date.month && d.day == date.day,
      );
      if (hasStudied) daysStudiedThisWeek++;
    }

    return Column(
      children: [
        _StreakHeroCard(stats: stats),
        const SizedBox(height: 12),
        _WeekStreakSummary(daysStudiedThisWeek: daysStudiedThisWeek),
      ],
    );
  }
}

class _StreakHeroCard extends StatelessWidget {
  final StreakStats stats;

  const _StreakHeroCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 17),
      decoration: BoxDecoration(
        color: palette.panelElevated,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border, width: 0.8),
        boxShadow: _streakCardShadow(context),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colorScheme.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: colorScheme.warning.withValues(alpha: 0.28),
                width: 0.8,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.local_fire_department_outlined,
              color: colorScheme.warning,
              size: 23,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.currentStreak > 0
                      ? 'Keep your streak alive'
                      : 'Start your streak today',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingLarge.copyWith(
                    color: palette.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Study daily to build momentum',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: palette.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            height: 42,
            constraints: const BoxConstraints(minWidth: 54),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: colorScheme.successMuted,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: colorScheme.success.withValues(alpha: 0.22),
                width: 0.8,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '${stats.currentStreak}d',
              style: AppTextStyles.titleMedium.copyWith(
                color: colorScheme.success,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekStreakSummary extends StatelessWidget {
  final int daysStudiedThisWeek;

  const _WeekStreakSummary({required this.daysStudiedThisWeek});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colorScheme.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'THIS WEEK STREAK',
            style: AppTextStyles.eyebrow.copyWith(
              color: palette.textMuted,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
          const Spacer(),
          Text(
            '$daysStudiedThisWeek / 7 days',
            style: AppTextStyles.titleMedium.copyWith(
              color: palette.text,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

List<BoxShadow> _streakCardShadow(BuildContext context) => [
  BoxShadow(
    color: Theme.of(context).colorScheme.success.withValues(alpha: 0.04),
    blurRadius: 10,
    offset: const Offset(0, 3),
  ),
];
