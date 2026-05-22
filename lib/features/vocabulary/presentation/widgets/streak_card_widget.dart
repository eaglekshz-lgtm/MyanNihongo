import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../data/providers/streak_provider.dart';

/// Modern streak display card for home page
class StreakCardWidget extends ConsumerWidget {
  const StreakCardWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(streakStatsProvider);
    final streakAsync = ref.watch(userStreakProvider);
    final studyDates = streakAsync.valueOrNull?.studyDates ?? [];

    final now = DateTime.now();
    // Calculate start of the week (Monday)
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
        _buildTopCard(context, stats),
        const SizedBox(height: 16),
        _buildBottomCard(
          context,
          daysStudiedThisWeek,
          weekProgress,
          now.weekday - 1,
        ),
      ],
    );
  }

  Widget _buildTopCard(BuildContext context, StreakStats stats) {
    final cs = Theme.of(context).colorScheme;
    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: const Color(0xFFFF8C00), // Premium orange tint
      tintOpacity: 0.16,
      borderColor: const Color(0xFFFF8C00).withValues(alpha: 0.35),
      borderWidth: 1.2,
      shadow: true,
      child: Stack(
        children: [
          // Background glowing circle
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFF8C00).withValues(alpha: 0.12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Icon Container
                Container(
                  width: 56,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF8C00).withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🔥', style: TextStyle(fontSize: 24)),
                      if (stats.currentStreak > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${stats.currentStreak}',
                          style: TextStyle(
                            color: cs.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 4),
                        Container(
                          width: 16,
                          height: 4,
                          decoration: BoxDecoration(
                            color: cs.onSurface.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Text Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stats.currentStreak > 0
                            ? 'Keep your streak alive!'
                            : 'Start your streak today!',
                        style: TextStyle(
                          color: cs.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Study daily to build momentum',
                        style: TextStyle(
                          color: cs.onSurfaceVariant.withValues(alpha: 0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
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

  Widget _buildBottomCard(
    BuildContext context,
    int daysStudiedThisWeek,
    List<bool> weekProgress,
    int todayIndex,
  ) {
    final cs = Theme.of(context).colorScheme;

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintOpacity: 0.08,
      shadow: true,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'This Week',
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  '$daysStudiedThisWeek / 7 days',
                  style: TextStyle(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: List.generate(7, (index) {
                final isCompleted = weekProgress[index];
                final isToday = index == todayIndex;

                Color dashColor;
                List<BoxShadow>? shadows;

                if (isCompleted) {
                  dashColor = const Color(0xFFFF8C00);
                } else if (isToday) {
                  dashColor = const Color(0xFFFF8C00);
                  shadows = [
                    BoxShadow(
                      color: const Color(0xFFFF8C00).withValues(alpha: 0.4),
                      blurRadius: 6,
                      spreadRadius: 0.5,
                    ),
                  ];
                } else {
                  // High contrast unstudied day indicator color
                  dashColor = cs.onSurface.withValues(alpha: 0.22);
                }

                return Expanded(
                  child: Container(
                    height: 7,
                    margin: EdgeInsets.only(right: index == 6 ? 0 : 8),
                    decoration: BoxDecoration(
                      color: dashColor,
                      borderRadius: BorderRadius.circular(3.5),
                      boxShadow: shadows,
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
