import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/providers/streak_provider.dart';

const Color _streakSurface = Color(0xFFFFFFFF);
const Color _streakPrimary = Color(0xFF121A7D);
const Color _streakBlue = Color(0xFF3357D6);
const Color _streakMuted = Color(0xFF6272B3);
const Color _streakTrack = Color(0xFFE9EDF8);
const Color _streakFire = Color(0xFFFFB43D);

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
    final weekProgress = List.generate(7, (index) => false);

    for (int i = 0; i < 7; i++) {
      final date = startOfWeekDate.add(Duration(days: i));
      final hasStudied = studyDates.any(
        (d) =>
            d.year == date.year && d.month == date.month && d.day == date.day,
      );
      weekProgress[i] = hasStudied;
      if (hasStudied) daysStudiedThisWeek++;
    }

    return Column(
      children: [
        _StreakHeroCard(stats: stats),
        const SizedBox(height: 14),
        _WeekProgressCard(
          daysStudiedThisWeek: daysStudiedThisWeek,
          weekProgress: weekProgress,
          todayIndex: now.weekday - 1,
        ),
      ],
    );
  }
}

class _StreakHeroCard extends StatelessWidget {
  final StreakStats stats;

  const _StreakHeroCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _streakBlue,
        borderRadius: BorderRadius.circular(22),
        boxShadow: _streakShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🔥', style: TextStyle(fontSize: 23)),
                const SizedBox(height: 2),
                Text(
                  stats.currentStreak > 0 ? '${stats.currentStreak}' : '0',
                  style: AppTheme.bodySmall.copyWith(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.currentStreak > 0
                      ? 'Keep your streak alive!'
                      : 'Start your streak today!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Study daily to build momentum',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(6, (index) {
                    final isLit = index < stats.currentStreak.clamp(0, 6);
                    return Container(
                      width: 8,
                      height: 8,
                      margin: EdgeInsets.only(right: index == 5 ? 0 : 6),
                      decoration: BoxDecoration(
                        color: isLit
                            ? _streakFire
                            : Colors.white.withValues(alpha: 0.32),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekProgressCard extends StatelessWidget {
  final int daysStudiedThisWeek;
  final List<bool> weekProgress;
  final int todayIndex;

  const _WeekProgressCard({
    required this.daysStudiedThisWeek,
    required this.weekProgress,
    required this.todayIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
      decoration: BoxDecoration(
        color: _streakSurface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: _streakShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'THIS WEEK',
                  style: AppTheme.bodySmall.copyWith(
                    color: _streakMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(7, (index) {
                    final isCompleted = weekProgress[index];
                    final isToday = index == todayIndex;
                    final color = isCompleted || isToday
                        ? _streakBlue
                        : _streakTrack;

                    return Expanded(
                      child: Container(
                        height: 5,
                        margin: EdgeInsets.only(right: index == 6 ? 0 : 6),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '$daysStudiedThisWeek / 7 days',
            style: AppTheme.titleMedium.copyWith(
              color: _streakPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

List<BoxShadow> get _streakShadow => [
  BoxShadow(
    color: const Color(0xFF7283B1).withValues(alpha: 0.08),
    blurRadius: 14,
    offset: const Offset(0, 6),
  ),
];
