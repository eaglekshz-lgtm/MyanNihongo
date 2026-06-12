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

class BurmeseSide extends StatelessWidget {
  final String burmeseWord;
  final String japaneseReading;

  const BurmeseSide({
    super.key,
    required this.burmeseWord,
    required this.japaneseReading,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
        child: _buildMainContent(context),
      ),
    );
  }

  Widget _buildMainContent(BuildContext context) {
    // Replace "၊ " with newline for proper line breaks
    final formattedText = burmeseWord.replaceAll('၊ ', '၊\n');
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formattedText,
            style: AppTheme.burmeseText.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.6,
              letterSpacing: 0.3,
              color: context.premiumColors.text,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            decoration: BoxDecoration(
              color: context.premiumColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.premiumColors.accent.withValues(alpha: 0.24),
                width: 1,
              ),
            ),
            child: Text(
              japaneseReading,
              style: AppTheme.japaneseText.copyWith(
                color: context.premiumColors.accent,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.3,
                letterSpacing: 1,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class EnglishSide extends StatelessWidget {
  final String englishWord;
  final String japaneseReading;

  const EnglishSide({
    super.key,
    required this.englishWord,
    required this.japaneseReading,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
        child: _buildMainContent(context),
      ),
    );
  }

  Widget _buildMainContent(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            englishWord,
            style: AppTheme.bodyLarge.copyWith(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.4,
              letterSpacing: 0.3,
              color: context.premiumColors.text,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            decoration: BoxDecoration(
              color: context.premiumColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.premiumColors.accent.withValues(alpha: 0.24),
                width: 1,
              ),
            ),
            child: Text(
              japaneseReading,
              style: AppTheme.japaneseText.copyWith(
                color: context.premiumColors.accent,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.3,
                letterSpacing: 1,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class JapaneseSide extends StatelessWidget {
  static const double kCardBorderRadius = 28.0;
  static const double kJapaneseFontSize = 42.0;

  final String japaneseWord;

  const JapaneseSide({super.key, required this.japaneseWord});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        child: _buildMainContent(context),
      ),
    );
  }

  Widget _buildMainContent(BuildContext context) {
    return Center(
      child: Text(
        japaneseWord,
        style: AppTheme.japaneseMinchoText.copyWith(
          fontSize: kJapaneseFontSize,
          fontWeight: FontWeight.w900,
          height: 1.1,
          letterSpacing: 0,
          color: context.premiumColors.text,
          shadows: [
            Shadow(
              color: Theme.of(
                context,
              ).colorScheme.fixedBlack.withValues(alpha: 0.1),
              offset: const Offset(0, 2),
              blurRadius: 4,
            ),
          ],
        ),
        textAlign: TextAlign.center,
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
