import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';

/// Quiz progress header widget — only used externally if needed.
class QuizProgressHeader extends StatelessWidget {
  final int currentQuestion;
  final int totalQuestions;
  final int correctAnswers;
  final int wrongAnswers;

  const QuizProgressHeader({
    super.key,
    required this.currentQuestion,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question $currentQuestion of $totalQuestions',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  letterSpacing: 0,
                ),
              ),
              Row(
                children: [
                  _InlineScore(count: correctAnswers, isCorrect: true),
                  const SizedBox(width: 8),
                  _InlineScore(count: wrongAnswers, isCorrect: false),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: 0,
              end: totalQuestions == 0
                  ? 0
                  : (currentQuestion / totalQuestions).clamp(0.0, 1.0),
            ),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: PremiumColors.panelSoft,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.amber,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InlineScore extends StatelessWidget {
  final int count;
  final bool isCorrect;

  const _InlineScore({required this.count, required this.isCorrect});

  @override
  Widget build(BuildContext context) {
    final bg = isCorrect ? AppColors.greenTint : AppColors.redTint;
    final border = isCorrect ? AppColors.greenBorder : AppColors.hardBorder;
    final color = isCorrect ? AppColors.easyColor : AppColors.hardColor;
    final icon = isCorrect ? Icons.check_rounded : Icons.close_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: AppTextStyles.bodySmall.copyWith(
              color: color,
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
// Quiz Option Button — Warm palette redesign
// ============================================================================

/// Optimised quiz option button using AppColors warm palette.
class QuizOptionButton extends StatelessWidget {
  final String option;
  final int optionIndex;
  final bool isSelected;
  final bool isCorrect;
  final bool hasAnswered;
  final VoidCallback onTap;

  const QuizOptionButton({
    super.key,
    required this.option,
    required this.optionIndex,
    required this.isSelected,
    required this.isCorrect,
    required this.hasAnswered,
    required this.onTap,
  });

  // ── Helpers ──────────────────────────────────────────────────────────────

  Color _bgColor() {
    if (!hasAnswered) return PremiumColors.panel.withValues(alpha: 0.86);
    if (isCorrect) return AppColors.easyBg;
    if (isSelected) return AppColors.hardBg;
    return PremiumColors.panel.withValues(alpha: 0.86);
  }

  Color _borderColor() {
    if (!hasAnswered) return PremiumColors.border;
    if (isCorrect) return AppColors.easyBorder;
    if (isSelected) return AppColors.hardBorder;
    return PremiumColors.border;
  }

  Color _letterCircleBg() {
    if (!hasAnswered) return PremiumColors.panelSoft;
    if (isCorrect) return AppColors.greenTint;
    if (isSelected) return AppColors.redTint;
    return PremiumColors.panelSoft;
  }

  Color _letterColor() {
    if (!hasAnswered) return PremiumColors.textMuted;
    if (isCorrect) return AppColors.easyColor;
    if (isSelected) return AppColors.hardColor;
    return PremiumColors.textMuted;
  }

  Color _textColor() {
    if (!hasAnswered) return PremiumColors.text;
    if (isCorrect) return AppColors.easyColor;
    if (isSelected) return AppColors.hardColor;
    return PremiumColors.textMuted;
  }

  IconData? _trailingIcon() {
    if (!hasAnswered) return null;
    if (isCorrect) return Icons.check_circle_rounded;
    if (isSelected) return Icons.cancel_rounded;
    return null;
  }

  Color _trailingIconColor() {
    if (isCorrect) return AppColors.easyColor;
    return AppColors.hardColor;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final optionPrefix = String.fromCharCode(65 + optionIndex); // A, B, C, D
    final icon = _trailingIcon();

    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: hasAnswered ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: AppColors.green.withValues(alpha: 0.08),
          highlightColor: AppColors.green.withValues(alpha: 0.04),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _bgColor(),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _borderColor(),
                width: hasAnswered && (isCorrect || isSelected) ? 1.5 : 0.5,
              ),
            ),
            child: Row(
              children: [
                // Letter circle
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _letterCircleBg(),
                    shape: BoxShape.circle,
                    border: Border.all(color: _borderColor(), width: 0.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    optionPrefix,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _letterColor(),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Option text
                Expanded(
                  child: Text(
                    option,
                    style: AppTheme.bodyLarge.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _textColor(),
                      fontSize: 15,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                // Trailing icon / idle circle
                if (icon != null)
                  Icon(icon, color: _trailingIconColor(), size: 22)
                else
                  const Icon(
                    Icons.circle_outlined,
                    color: AppColors.borderLight,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
