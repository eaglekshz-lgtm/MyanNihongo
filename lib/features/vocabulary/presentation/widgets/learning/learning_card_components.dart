import 'package:flutter/material.dart';
import 'package:myan_nihongo/core/theme/app_theme.dart';
import 'package:myan_nihongo/core/widgets/premium_surface.dart';

class LearningCardShell extends StatelessWidget {
  final Widget child;
  final bool isBookmarked;
  final EdgeInsetsGeometry padding;

  const LearningCardShell({
    super.key,
    required this.child,
    required this.isBookmarked,
    this.padding = const EdgeInsets.all(24),
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = context.premiumColors;
    final shadowColor = palette.accent;

    return Container(
      constraints: const BoxConstraints(maxWidth: 390, minHeight: 340),
      decoration: BoxDecoration(
        color: cs.brightness == Brightness.dark
            ? palette.panelElevated
            : cs.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.border, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.05),
            blurRadius: 12,
            spreadRadius: -10,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.03),
            blurRadius: 6,
            spreadRadius: -4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

class CategoryBadge extends StatelessWidget {
  final String category;

  const CategoryBadge({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.24),
          width: 0.7,
        ),
      ),
      child: Text(
        category,
        style: AppTheme.bodySmall.copyWith(
          color: palette.accent,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
          fontSize: 13,
          height: 1,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Painter
//
// Draws the visible top of a backing card behind the main learning card. The
// foreground card is offset slightly downward by its parent, leaving this blue
// rounded top edge visible like a stacked flashcard.
// ─────────────────────────────────────────────────────────────────────────────
class OuterTopBorderPainter extends CustomPainter {
  final Color color;
  final double borderRadius;
  final Color backgroundColor;

  const OuterTopBorderPainter({
    required this.color,
    required this.borderRadius,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double r = borderRadius;
    final double plateHeight = (r + 22).clamp(0.0, size.height);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, plateHeight),
        Radius.circular(r),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant OuterTopBorderPainter old) =>
      old.color != color ||
      old.borderRadius != borderRadius ||
      old.backgroundColor != backgroundColor;
}
