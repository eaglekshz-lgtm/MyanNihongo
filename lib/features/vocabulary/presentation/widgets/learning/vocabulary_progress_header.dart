import 'package:flutter/material.dart';
import '../../../../../core/localization/app_localizations.dart';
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
    final palette = context.premiumColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: PremiumPanel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        radius: 22,
        color: palette.panel.withValues(alpha: 0.74),
        borderColor: palette.border,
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
    final palette = context.premiumColors;

    return RichText(
      text: TextSpan(
        style: AppTheme.bodyMedium.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: palette.textMuted,
          letterSpacing: 0,
          height: 1,
        ),
        children: [
          TextSpan(
            text: '${displayIndex + 1}',
            style: AppTheme.titleMedium.copyWith(
              color: palette.accent,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
              height: 1,
            ),
          ),
          const TextSpan(text: ' / '),
          TextSpan(text: context.l10n.progressWords(totalCount)),
        ],
      ),
    );
  }

  Widget _buildLevel() {
    return Builder(
      builder: (context) {
        final palette = context.premiumColors;

        return Container(
          constraints: const BoxConstraints(minWidth: 58),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: palette.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.accent.withValues(alpha: 0.26)),
          ),
          child: Text(
            level,
            style: AppTheme.labelLarge.copyWith(
              color: palette.accent,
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
        final palette = context.premiumColors;
        final colorScheme = Theme.of(context).colorScheme;
        final isDark = colorScheme.brightness == Brightness.dark;
        final progressColor = palette.accent;
        final trackColor = Color.alphaBlend(
          palette.textMuted.withValues(alpha: isDark ? 0.22 : 0.14),
          palette.panelSoft.withValues(alpha: isDark ? 0.84 : 0.92),
        );
        final trackBorderColor = palette.border.withValues(
          alpha: isDark ? 0.70 : 0.88,
        );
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
                  border: isFilled
                      ? null
                      : Border.all(color: trackBorderColor, width: 0.7),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
