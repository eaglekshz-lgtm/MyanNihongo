import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';

// ============================================================================
// Score Circle
// ============================================================================

class QuizResultScoreCircle extends StatelessWidget {
  const QuizResultScoreCircle({
    super.key,
    required this.animation,
    required this.scorePercentage,
    required this.isPassed,
  });

  final Animation<double> animation;
  final int scorePercentage;
  final bool isPassed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final scoreColor = isPassed ? colorScheme.success : colorScheme.warning;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer glow ring
              Container(
                width: 164,
                height: 164,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scoreColor.withValues(alpha: 0.08),
                ),
              ),
              // Inner circle background
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.panelElevated,
                  boxShadow: [
                    BoxShadow(
                      color: scoreColor.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
              // Arc progress painter
              SizedBox(
                width: 140,
                height: 140,
                child: CustomPaint(
                  painter: _CircularProgressPainter(
                    progress: animation.value * (scorePercentage / 100),
                    color: scoreColor,
                    trackColor: palette.panelSoft,
                  ),
                ),
              ),
              // Score text
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(animation.value * scorePercentage).round()}%',
                    style: AppTextStyles.headingLarge.copyWith(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Your Score',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
              // Trophy badge
              if (isPassed) _CelebrationBadge(color: scoreColor),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// Message Card
// ============================================================================

class QuizResultMessageCard extends StatelessWidget {
  const QuizResultMessageCard({
    super.key,
    required this.isPassed,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.animation,
  });

  final bool isPassed;
  final int correctAnswers;
  final int totalQuestions;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final statusColor = isPassed ? colorScheme.success : colorScheme.warning;
    final statusBg = isPassed
        ? colorScheme.successMuted
        : colorScheme.warningMuted;
    final statusBorder = statusColor.withValues(alpha: 0.28);

    return FadeTransition(
      opacity: animation,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: statusBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: statusBorder, width: 0.5),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPassed
                        ? Icons.emoji_events_rounded
                        : Icons.fitness_center_rounded,
                    color: statusColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    isPassed ? 'Excellent Work!' : 'Keep Going!',
                    style: AppTextStyles.headingLarge.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      letterSpacing: 0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isPassed
                  ? "You've mastered this quiz!"
                  : 'Practice makes perfect!',
              style: AppTextStyles.bodySmall.copyWith(
                color: palette.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            // Correct / total badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: palette.ink.withValues(alpha: 0.56),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.28),
                  width: 0.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    color: statusColor,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$correctAnswers / $totalQuestions',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'correct',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Insights Header
// ============================================================================

class QuizResultInsightsHeader extends StatelessWidget {
  const QuizResultInsightsHeader({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return FadeTransition(
      opacity: animation,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 0.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colorScheme.transparent, palette.border],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(
                  Icons.analytics_outlined,
                  size: 16,
                  color: palette.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  'Performance Insights',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              height: 0.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [palette.border, colorScheme.transparent],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Statistics
// ============================================================================

class QuizResultStatistics extends StatelessWidget {
  const QuizResultStatistics({
    super.key,
    required this.animation,
    required this.scorePercentage,
    required this.isPassed,
    this.level,
  });

  final Animation<double> animation;
  final int scorePercentage;
  final bool isPassed;
  final String? level;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = isPassed ? colorScheme.success : colorScheme.warning;

    return FadeTransition(
      opacity: animation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (level != null) ...[
            QuizResultStatisticCard(
              icon: Icons.school_rounded,
              label: 'Difficulty Level',
              value: level!.toUpperCase(),
              accentColor: colorScheme.tertiary,
            ),
            const SizedBox(height: 10),
          ],
          QuizResultStatisticCard(
            icon: Icons.trending_up_rounded,
            label: 'Accuracy Rate',
            value: '$scorePercentage%',
            accentColor: statusColor,
          ),
          const SizedBox(height: 10),
          QuizResultStatisticCard(
            icon: isPassed ? Icons.emoji_events_rounded : Icons.timer_outlined,
            label: 'Result',
            value: isPassed ? 'Passed' : 'Keep Practicing',
            accentColor: statusColor,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Statistic Card
// ============================================================================

class QuizResultStatisticCard extends StatelessWidget {
  const QuizResultStatisticCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 350),
      tween: Tween(begin: 0.92, end: 1.0),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.panel.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border, width: 0.8),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.25),
                  width: 0.5,
                ),
              ),
              child: Icon(icon, color: accentColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Action Bar
// ============================================================================

class QuizResultActionBar extends StatelessWidget {
  const QuizResultActionBar({
    super.key,
    required this.animation,
    required this.onRetakeQuiz,
    required this.onBackHome,
  });

  final Animation<double> animation;
  final VoidCallback onRetakeQuiz;
  final VoidCallback onBackHome;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: palette.ink,
        border: Border(top: BorderSide(color: palette.border, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: FadeTransition(
          opacity: animation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ResultActionButton(
                icon: Icons.refresh_rounded,
                label: 'Take Another Quiz',
                onPressed: onRetakeQuiz,
                isPrimary: true,
              ),
              const SizedBox(height: 10),
              _ResultActionButton(
                icon: Icons.home_rounded,
                label: 'Back to Home',
                onPressed: onBackHome,
                isPrimary: false,
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultActionButton extends StatelessWidget {
  const _ResultActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.isPrimary,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final bg = isPrimary ? colorScheme.success : palette.panelSoft;
    final fg = isPrimary ? colorScheme.onTertiary : palette.textSoft;
    final borderColor = isPrimary ? colorScheme.success : palette.border;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: borderColor, width: 0.5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTheme.bodyLarge.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 15,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Celebration Badge
// ============================================================================

class _CelebrationBadge extends StatelessWidget {
  const _CelebrationBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -4,
      right: -4,
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 700),
        tween: Tween(begin: 0.0, end: 1.0),
        curve: Curves.elasticOut,
        builder: (context, value, child) {
          return Transform.scale(
            scale: value,
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.premiumColors.panelElevated,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                color: context.premiumColors.ink,
                size: 18,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// Circular Progress Painter
// ============================================================================

class _CircularProgressPainter extends CustomPainter {
  _CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 9;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
