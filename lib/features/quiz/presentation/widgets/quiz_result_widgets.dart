import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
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
    required this.correctAnswers,
    required this.totalQuestions,
    this.resultLabel = 'QUIZ RESULT',
  });

  final Animation<double> animation;
  final int scorePercentage;
  final bool isPassed;
  final int correctAnswers;
  final int totalQuestions;
  final String resultLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final scoreColor = isPassed ? colorScheme.success : colorScheme.error;
    final statusColor = isPassed ? colorScheme.success : colorScheme.warning;
    final l10n = context.l10n;
    final statusLabel = isPassed ? l10n.passed : l10n.practiceStatus;
    final effectiveResultLabel = switch (resultLabel) {
      'LISTENING RESULT' => l10n.listeningResultUpper,
      'QUIZ RESULT' => l10n.quizResultUpper,
      _ => resultLabel,
    };

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return PremiumPanel(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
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
                      color: statusColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      effectiveResultLabel,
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
                    color: statusColor,
                    icon: isPassed ? Icons.check_rounded : Icons.replay_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 136,
                    height: 136,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colorScheme.transparent,
                    ),
                  ),
                  SizedBox(
                    width: 136,
                    height: 136,
                    child: CustomPaint(
                      painter: _CircularProgressPainter(
                        progress: animation.value * (scorePercentage / 100),
                        color: scoreColor,
                        trackColor: palette.border.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(animation.value * scorePercentage).round()}%',
                        style: AppTextStyles.headingLarge.copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                          letterSpacing: 0,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.accuracy,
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
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: animation.value * (scorePercentage / 100),
                  minHeight: 5,
                  color: scoreColor,
                  backgroundColor: palette.border.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    l10n.passingScore,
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
              const SizedBox(height: 14),
              Divider(color: palette.border, height: 1),
              const SizedBox(height: 14),
              _ResultEncouragementRow(isPassed: isPassed, color: scoreColor),
              const SizedBox(height: 14),
              Divider(color: palette.border, height: 1),
              const SizedBox(height: 12),
              _ResultAnswerSummaryRow(
                correctAnswers: correctAnswers,
                totalQuestions: totalQuestions,
                color: scoreColor,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ResultEncouragementRow extends StatelessWidget {
  const _ResultEncouragementRow({required this.isPassed, required this.color});

  final bool isPassed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final l10n = context.l10n;
    final title = isPassed ? l10n.excellentWork : l10n.keepPracticing;
    final message = isPassed
        ? l10n.passedKeepReviewing
        : l10n.reviewMissedWords;

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isPassed
                ? Icons.emoji_events_rounded
                : Icons.fitness_center_rounded,
            color: color,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.headingLarge.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  letterSpacing: 0,
                  height: 1.08,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: palette.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  letterSpacing: 0,
                  height: 1.25,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultAnswerSummaryRow extends StatelessWidget {
  const _ResultAnswerSummaryRow({
    required this.correctAnswers,
    required this.totalQuestions,
    required this.color,
  });

  final int correctAnswers;
  final int totalQuestions;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Row(
      children: [
        Icon(Icons.check_circle_outline_rounded, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            context.l10n.correctAnswersSummary(
              correctAnswers: correctAnswers,
              totalQuestions: totalQuestions,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleMedium.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              letterSpacing: 0,
              height: 1,
            ),
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: palette.textMuted, size: 22),
      ],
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
      child: PremiumSectionLabel(context.l10n.performanceInsights),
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
    final statusColor = isPassed ? colorScheme.success : colorScheme.error;
    final iconColor = colorScheme.tertiary;
    final palette = context.premiumColors;

    final rows = <Widget>[
      if (level != null)
        QuizResultStatisticCard(
          icon: Icons.school_rounded,
          label: context.l10n.jlptLevel,
          value: level!.toUpperCase(),
          accentColor: iconColor,
        ),
      QuizResultStatisticCard(
        icon: Icons.trending_up_rounded,
        label: context.l10n.accuracyRate,
        value: '$scorePercentage%',
        accentColor: iconColor,
        valueColor: statusColor,
        isAccentValue: true,
      ),
      QuizResultStatisticCard(
        icon: isPassed ? Icons.check_circle_rounded : Icons.timer_outlined,
        label: context.l10n.status,
        value: isPassed
            ? context.l10n.passed
            : context.l10n.keepPracticingValue,
        accentColor: iconColor,
        valueColor: statusColor,
        isPillValue: !isPassed,
        isAccentValue: isPassed,
      ),
    ];

    return FadeTransition(
      opacity: animation,
      child: PremiumPanel(
        padding: EdgeInsets.zero,
        radius: 18,
        color: palette.panel,
        borderColor: palette.border,
        shadow: false,
        child: Column(
          children: [
            for (var index = 0; index < rows.length; index++) ...[
              rows[index],
              if (index != rows.length - 1)
                Divider(
                  color: palette.border,
                  height: 1,
                  indent: 32,
                  endIndent: 0,
                ),
            ],
          ],
        ),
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
    this.valueColor,
    this.isPillValue = false,
    this.isAccentValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color? valueColor;
  final bool isPillValue;
  final bool isAccentValue;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final resolvedValueColor = valueColor ?? accentColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accentColor, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      letterSpacing: 0,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (isPillValue)
                  Container(
                    constraints: const BoxConstraints(maxWidth: 128),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: resolvedValueColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: resolvedValueColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 0,
                        height: 1,
                      ),
                    ),
                  )
                else
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: isAccentValue ? resolvedValueColor : palette.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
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
    required this.onBackToSetup,
  });

  final Animation<double> animation;
  final VoidCallback onRetakeQuiz;
  final VoidCallback onBackToSetup;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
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
              child: Row(
                children: [
                  Expanded(
                    child: _ResultActionButton(
                      icon: Icons.refresh_rounded,
                      label: context.l10n.retry,
                      onPressed: onRetakeQuiz,
                      isPrimary: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultActionButton(
                      icon: Icons.arrow_back_rounded,
                      label: context.l10n.back,
                      onPressed: onBackToSetup,
                      isPrimary: false,
                    ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final bg = isPrimary ? palette.accent : palette.panelSoft;
    final fg = isPrimary ? palette.onAccent : palette.textSoft;
    final borderColor = isPrimary
        ? palette.onAccent.withValues(alpha: 0.22)
        : palette.border.withValues(alpha: 0.92);
    final shadowColor = isPrimary ? palette.accent : colorScheme.shadow;

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        splashColor: fg.withValues(alpha: isPrimary ? 0.12 : 0.08),
        highlightColor: fg.withValues(alpha: isPrimary ? 0.08 : 0.05),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          height: 44,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: shadowColor.withValues(
                  alpha: isPrimary
                      ? colorScheme.brightness == Brightness.dark
                            ? 0.20
                            : 0.14
                      : colorScheme.brightness == Brightness.dark
                      ? 0.16
                      : 0.06,
                ),
                blurRadius: isPrimary ? 12 : 8,
                offset: const Offset(0, 5),
                spreadRadius: isPrimary ? -9 : -7,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodyLarge.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 0,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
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
