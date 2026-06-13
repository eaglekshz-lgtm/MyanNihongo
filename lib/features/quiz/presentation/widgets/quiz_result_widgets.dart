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
    final statusLabel = isPassed ? 'Passed' : 'Practice';

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return PremiumPanel(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          radius: 18,
          color: palette.panel,
          borderColor: colorScheme.brightness == Brightness.dark
              ? scoreColor.withValues(alpha: 0.24)
              : palette.border,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: scoreColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'QUIZ RESULT',
                      style: AppTextStyles.eyebrow.copyWith(
                        color: palette.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        height: 1,
                      ),
                    ),
                  ),
                  _ResultStatusPill(
                    label: statusLabel,
                    color: scoreColor,
                    icon: isPassed ? Icons.check_rounded : Icons.replay_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 146,
                    height: 146,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.panelElevated,
                      border: Border.all(color: palette.border, width: 1),
                    ),
                  ),
                  SizedBox(
                    width: 146,
                    height: 146,
                    child: CustomPaint(
                      painter: _CircularProgressPainter(
                        progress: animation.value * (scorePercentage / 100),
                        color: scoreColor,
                        trackColor: palette.panelSoft,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(animation.value * scorePercentage).round()}%',
                        style: AppTextStyles.headingLarge.copyWith(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                          letterSpacing: 0,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Accuracy',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: palette.textMuted,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          letterSpacing: 0,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: animation.value * (scorePercentage / 100),
                  minHeight: 5,
                  color: scoreColor,
                  backgroundColor: palette.border.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Passing score',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '70%',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                ],
              ),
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

    return FadeTransition(
      opacity: animation,
      child: PremiumPanel(
        padding: const EdgeInsets.all(18),
        radius: 18,
        color: palette.panelElevated,
        borderColor: palette.border,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                Expanded(
                  child: Text(
                    isPassed ? 'Excellent Work!' : 'Keep Going!',
                    style: AppTextStyles.headingLarge.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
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
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: palette.ink.withValues(alpha: 0.56),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.border, width: 0.8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: statusColor,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$correctAnswers / $totalQuestions',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'correct answers',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: palette.textMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  Icon(
                    isPassed
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.chevron_right_rounded,
                    color: statusColor,
                    size: 18,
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

class _ResultStatusPill extends StatelessWidget {
  const _ResultStatusPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: color.withValues(alpha: 0.24), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: palette.text,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
              height: 1,
            ),
          ),
        ],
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
    return FadeTransition(
      opacity: animation,
      child: const PremiumSectionLabel('Performance insights'),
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
            icon: isPassed ? Icons.check_circle_rounded : Icons.timer_outlined,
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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.panelElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.22),
                width: 0.8,
              ),
            ),
            child: Icon(icon, color: accentColor, size: 21),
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
                    height: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: 0,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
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
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: palette.panel,
        border: Border(top: BorderSide(color: palette.border, width: 0.8)),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(
              alpha: colorScheme.brightness == Brightness.dark ? 0.20 : 0.06,
            ),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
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
                ],
              ),
            ),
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
    final palette = context.premiumColors;
    final bg = isPrimary ? palette.accent : palette.panelSoft;
    final fg = isPrimary ? palette.onAccent : palette.textSoft;
    final borderColor = isPrimary ? palette.accent : palette.border;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: borderColor),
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
                fontWeight: FontWeight.w800,
                fontSize: 16,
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
