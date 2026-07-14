import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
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
                context.l10n.questionProgress(currentQuestion, totalQuestions),
                style: AppTextStyles.bodySmall.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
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
              final palette = context.premiumColors;

              return ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: palette.panelSoft,
                  valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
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
    final colorScheme = Theme.of(context).colorScheme;
    final bg = isCorrect ? colorScheme.successMuted : colorScheme.errorMuted;
    final border = isCorrect
        ? colorScheme.success.withValues(alpha: 0.35)
        : colorScheme.error.withValues(alpha: 0.35);
    final color = isCorrect ? colorScheme.success : colorScheme.error;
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

/// Optimised quiz option button using the app theme warm palette.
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

  Color _bgColor(PremiumPalette palette, ColorScheme colorScheme) {
    if (!hasAnswered) return palette.panel.withValues(alpha: 0.86);
    if (isCorrect) return colorScheme.successMuted;
    if (isSelected) return colorScheme.errorMuted;
    return palette.panel.withValues(alpha: 0.86);
  }

  Color _borderColor(PremiumPalette palette, ColorScheme colorScheme) {
    final idleBorder = colorScheme.brightness == Brightness.light
        ? colorScheme.outline.withValues(alpha: 0.30)
        : palette.border;
    if (!hasAnswered) return idleBorder;
    if (isCorrect) return colorScheme.success.withValues(alpha: 0.42);
    if (isSelected) return colorScheme.error.withValues(alpha: 0.42);
    return idleBorder;
  }

  Color _letterCircleBg(PremiumPalette palette, ColorScheme colorScheme) {
    if (!hasAnswered) return palette.panelSoft;
    if (isCorrect) return colorScheme.successMuted;
    if (isSelected) return colorScheme.errorMuted;
    return palette.panelSoft;
  }

  Color _letterColor(PremiumPalette palette, ColorScheme colorScheme) {
    if (!hasAnswered) return palette.textMuted;
    if (isCorrect) return colorScheme.success;
    if (isSelected) return colorScheme.error;
    return palette.textMuted;
  }

  Color _textColor(PremiumPalette palette, ColorScheme colorScheme) {
    if (!hasAnswered) return palette.text;
    if (isCorrect) return colorScheme.success;
    if (isSelected) return colorScheme.error;
    return palette.textMuted;
  }

  IconData? _trailingIcon() {
    if (!hasAnswered) return null;
    if (isCorrect) return Icons.check_circle_rounded;
    if (isSelected) return Icons.cancel_rounded;
    return null;
  }

  Color _trailingIconColor(ColorScheme colorScheme) {
    if (isCorrect) return colorScheme.success;
    return colorScheme.error;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;
    final optionPrefix = String.fromCharCode(65 + optionIndex); // A, B, C, D
    final icon = _trailingIcon();

    return RepaintBoundary(
      child: Material(
        color: Theme.of(context).colorScheme.transparent,
        child: InkWell(
          onTap: hasAnswered ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: palette.accent.withValues(alpha: 0.08),
          highlightColor: palette.accent.withValues(alpha: 0.04),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _bgColor(palette, colorScheme),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _borderColor(palette, colorScheme),
                width: hasAnswered && (isCorrect || isSelected)
                    ? 1.5
                    : colorScheme.brightness == Brightness.light
                    ? 0.9
                    : 0.5,
              ),
            ),
            child: Row(
              children: [
                // Letter circle
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _letterCircleBg(palette, colorScheme),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _borderColor(palette, colorScheme),
                      width: colorScheme.brightness == Brightness.light
                          ? 0.8
                          : 0.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    optionPrefix,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _letterColor(palette, colorScheme),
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
                      fontWeight: FontWeight.w600,
                      color: _textColor(palette, colorScheme),
                      fontSize: 15,
                      letterSpacing: 0,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                // Trailing icon / idle circle
                SizedBox.square(
                  dimension: 24,
                  child: Center(
                    child: Icon(
                      icon ?? Icons.circle_outlined,
                      color: icon == null
                          ? palette.border
                          : _trailingIconColor(colorScheme),
                      size: 22,
                    ),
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
