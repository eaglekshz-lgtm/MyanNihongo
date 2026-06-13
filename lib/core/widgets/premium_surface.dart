import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

class PremiumPalette {
  const PremiumPalette({
    required this.ink,
    required this.panel,
    required this.panelElevated,
    required this.panelSoft,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textSoft,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
  });

  final Color ink;
  final Color panel;
  final Color panelElevated;
  final Color panelSoft;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textSoft;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
}

PremiumPalette premiumPaletteOf(BuildContext context) {
  final cs = Theme.of(context).colorScheme;
  final isDark = cs.brightness == Brightness.dark;

  if (isDark) {
    return PremiumPalette(
      ink: cs.surfaceContainerLowest,
      panel: cs.surface,
      panelElevated: cs.surfaceContainerHigh,
      panelSoft: cs.surfaceContainerLow,
      border: cs.outlineVariant,
      borderStrong: cs.tertiary,
      text: cs.onSurface,
      textSoft: cs.onSurfaceVariant,
      textMuted: cs.onSurfaceVariant.withValues(alpha: 0.66),
      accent: cs.primary,
      onAccent: cs.onPrimary,
    );
  }

  return PremiumPalette(
    ink: cs.surfaceContainerLowest,
    panel: cs.surface,
    panelElevated: cs.surfaceContainerHigh,
    panelSoft: cs.surfaceContainerLow,
    border: cs.outlineVariant,
    borderStrong: cs.primary,
    text: cs.onSurface,
    textSoft: cs.onSurfaceVariant,
    textMuted: cs.onSurfaceVariant.withValues(alpha: 0.72),
    accent: cs.primary,
    onAccent: cs.onPrimary,
  );
}

extension PremiumPaletteContext on BuildContext {
  PremiumPalette get premiumColors => premiumPaletteOf(this);
}

class PremiumAtmosphere extends StatelessWidget {
  const PremiumAtmosphere({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(decoration: BoxDecoration(color: palette.ink)),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _PremiumCircleMotifPainter(
              isDark: isDark,
              primary: colorScheme.error,
              secondary: colorScheme.primary,
              tertiary: colorScheme.tertiary,
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _PremiumCircleMotifPainter extends CustomPainter {
  const _PremiumCircleMotifPainter({
    required this.isDark,
    required this.primary,
    required this.secondary,
    required this.tertiary,
  });

  final bool isDark;
  final Color primary;
  final Color secondary;
  final Color tertiary;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = isDark ? 0.10 : 0.0;
    final strokeWidth = isDark ? 1.1 : 1.0;
    final primaryPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = primary.withValues(alpha: alpha);
    final secondaryPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = secondary.withValues(alpha: alpha);
    final tertiaryPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = tertiary.withValues(alpha: alpha * 0.86);

    final topRight = Offset(size.width + 28, 84);
    canvas.drawCircle(topRight.translate(-80, 0), 118, primaryPaint);
    canvas.drawCircle(topRight, 118, secondaryPaint);
    canvas.drawCircle(topRight.translate(-40, 44), 64, tertiaryPaint);

    final lowerLeft = Offset(-30, size.height - 80);
    canvas.drawCircle(lowerLeft, 86, primaryPaint);
    canvas.drawCircle(lowerLeft.translate(58, 0), 86, secondaryPaint);
  }

  @override
  bool shouldRepaint(_PremiumCircleMotifPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.tertiary != tertiary;
}

class PremiumPanel extends StatelessWidget {
  const PremiumPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.color,
    this.borderColor,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.panel,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? palette.border, width: 1),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: colorScheme.shadow.withValues(
                    alpha: colorScheme.brightness == Brightness.dark
                        ? 0.35
                        : 0.07,
                  ),
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                  spreadRadius: -14,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

class PremiumAppBar extends StatelessWidget {
  const PremiumAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const [],
  });

  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      leading: onBack == null
          ? null
          : IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: onBack,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            ),
      actions: actions,
      automaticallyImplyLeading: onBack == null,
    );
  }
}

class PremiumSectionLabel extends StatelessWidget {
  const PremiumSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;

    return Text(
      label.toUpperCase(),
      style: AppTextStyles.eyebrow.copyWith(
        color: palette.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        height: 1,
      ),
    );
  }
}
