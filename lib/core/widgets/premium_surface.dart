import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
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

const PremiumPalette _homePremiumDarkPalette = PremiumPalette(
  ink: Color(0xFF080910),
  panel: Color(0xFF14141E),
  panelElevated: Color(0xFF1A1A27),
  panelSoft: Color(0xFF222230),
  border: Color(0xFF2A2A37),
  borderStrong: Color(0xFF4F6FEF),
  text: Color(0xFFF5F4FA),
  textSoft: Color(0xFFA8A6AF),
  textMuted: Color(0xFF6F6D77),
  accent: Color(0xFF6382FB),
  onAccent: Color(0xFFFFFFFF),
);

const PremiumPalette _homePremiumLightPalette = PremiumPalette(
  ink: Color(0xFFF8FAFC),
  panel: Color(0xFFFFFFFF),
  panelElevated: Color(0xFFF1F5FF),
  panelSoft: Color(0xFFEEF3FF),
  border: Color(0xFFE1E7F5),
  borderStrong: Color(0xFF244CC8),
  text: Color(0xFF1D1B25),
  textSoft: Color(0xFF475569),
  textMuted: Color(0xFF64748B),
  accent: Color(0xFF2B5BE0),
  onAccent: Color(0xFFFFFFFF),
);

class PremiumPaletteTheme extends InheritedWidget {
  const PremiumPaletteTheme({
    super.key,
    required this.palette,
    required super.child,
  });

  final PremiumPalette palette;

  static PremiumPalette? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<PremiumPaletteTheme>()
        ?.palette;
  }

  @override
  bool updateShouldNotify(covariant PremiumPaletteTheme oldWidget) {
    return oldWidget.palette != palette;
  }
}

PremiumPalette premiumPaletteOf(BuildContext context) {
  final scopedPalette = PremiumPaletteTheme.maybeOf(context);
  if (scopedPalette != null) return scopedPalette;

  return homePremiumPaletteOf(context);
}

PremiumPalette homePremiumPaletteOf(BuildContext context) {
  return Theme.of(context).colorScheme.brightness == Brightness.dark
      ? _homePremiumDarkPalette
      : _homePremiumLightPalette;
}

extension PremiumPaletteContext on BuildContext {
  PremiumPalette get premiumColors => premiumPaletteOf(this);
}

class PremiumAtmosphere extends StatelessWidget {
  const PremiumAtmosphere({super.key, required this.child, this.palette});

  final Widget child;
  final PremiumPalette? palette;

  @override
  Widget build(BuildContext context) {
    final resolvedPalette = palette ?? context.premiumColors;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return PremiumPaletteTheme(
      palette: resolvedPalette,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(color: resolvedPalette.ink),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _PremiumCircleMotifPainter(
                isDark: isDark,
                primary: colorScheme.error,
                secondary: resolvedPalette.accent,
                tertiary: colorScheme.tertiary,
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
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
              tooltip: context.l10n.back,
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
        letterSpacing: 0.8,
        wordSpacing: 1,
        height: 1,
      ),
    );
  }
}
