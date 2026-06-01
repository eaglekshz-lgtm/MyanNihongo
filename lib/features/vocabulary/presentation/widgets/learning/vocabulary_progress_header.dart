import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/premium_surface.dart';

class VocabularyProgressHeader extends StatelessWidget {
  final int displayIndex;
  final int completedCount;
  final int totalCount;
  final String level;
  final bool highlightSuccess;
  final bool animate;
  final double? forcedProgress;
  final double swipeProgress;
  final bool isSwipingRight;
  final bool isSwiping;

  const VocabularyProgressHeader({
    super.key,
    required this.displayIndex,
    required this.completedCount,
    required this.totalCount,
    required this.level,
    this.highlightSuccess = false,
    this.animate = false,
    this.forcedProgress,
    this.swipeProgress = 0.0,
    this.isSwipingRight = false,
    this.isSwiping = false,
  });

  @override
  Widget build(BuildContext context) {
    // Use displayIndex for visual progress (shows current card position)
    // This ensures progress bar updates when going back
    final progress = forcedProgress ?? (displayIndex + 1) / totalCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: PremiumPanel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        radius: 22,
        color: PremiumColors.panel.withValues(alpha: 0.74),
        borderColor: PremiumColors.border,
        shadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildProgressText(context), _buildLevel()],
            ),
            const SizedBox(height: 14),
            _buildProgressBar(progress),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressText(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final neutralText = isDark
        ? PremiumColors.text
        : colorScheme.learningWordForeground;

    return RichText(
      text: TextSpan(
        style: AppTheme.bodyMedium.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: isDark
              ? PremiumColors.textMuted
              : neutralText.withValues(alpha: 0.42),
          letterSpacing: 0,
          height: 1,
        ),
        children: [
          TextSpan(
            text: '${displayIndex + 1}',
            style: AppTheme.titleMedium.copyWith(
              color: isDark ? AppColors.greenLight : neutralText,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
              height: 1,
            ),
          ),
          const TextSpan(text: ' / '),
          TextSpan(text: '$totalCount words'),
        ],
      ),
    );
  }

  Widget _buildLevel() {
    return Builder(
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return Container(
          constraints: const BoxConstraints(minWidth: 58),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: colorScheme.brightness == Brightness.dark
                ? AppColors.greenLight.withValues(alpha: 0.12)
                : colorScheme.learningLevelPillSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colorScheme.brightness == Brightness.dark
                  ? AppColors.greenLight.withValues(alpha: 0.26)
                  : colorScheme.learningLevelPillBorder,
            ),
          ),
          child: Text(
            level,
            style: TextStyle(
              color: colorScheme.brightness == Brightness.dark
                  ? AppColors.greenLight
                  : colorScheme.learningLevelPillForeground,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
              height: 1,
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressBar(double progress) {
    return TweenAnimationBuilder<double>(
      duration: animate
          ? const Duration(milliseconds: 1500)
          : const Duration(milliseconds: 300),
      tween: Tween<double>(begin: 0, end: progress),
      curve: animate ? Curves.easeOutCubic : Curves.easeInOut,
      builder: (context, value, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final isDark = colorScheme.brightness == Brightness.dark;
        final progressColor = isDark
            ? AppColors.greenLight
            : colorScheme.learningProgressFill(highlightSuccess);
        final trackColor = isDark
            ? PremiumColors.panelSoft.withValues(alpha: 0.82)
            : colorScheme.learningProgressTrack;
        final segmentCount = totalCount < 5 ? totalCount : 5;
        final filledSegments = (value * segmentCount).ceil();

        return Row(
          children: List.generate(segmentCount, (index) {
            final isFilled = index < filledSegments;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                margin: EdgeInsets.only(
                  right: index == segmentCount - 1 ? 0 : 6,
                ),
                decoration: BoxDecoration(
                  color: isFilled ? progressColor : trackColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
