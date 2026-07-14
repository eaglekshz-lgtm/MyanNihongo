import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'premium_surface.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 36,
    this.showMonogram = false,
    this.borderRadius,
  });

  final double size;
  final bool showMonogram;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? size * 0.28;
    final colorScheme = Theme.of(context).colorScheme;
    final palette = homePremiumPaletteOf(context);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(
                alpha:
                    Theme.of(context).colorScheme.brightness == Brightness.dark
                    ? 0.92
                    : 1,
              ),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
                width: 0.8,
              ),
            ),
          ),
          Positioned(
            left: size * 0.15,
            child: _BrandCircle(size: size * 0.56, color: colorScheme.error),
          ),
          Positioned(
            right: size * 0.15,
            child: _BrandCircle(size: size * 0.56, color: colorScheme.tertiary),
          ),
          Positioned(
            child: _BrandCircle(size: size * 0.38, color: palette.accent),
          ),
          if (showMonogram)
            Text(
              'MN',
              style: AppTheme.labelLarge.copyWith(
                color: colorScheme.onPrimary,
                fontSize: size * 0.20,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
        ],
      ),
    );
  }
}

class _BrandCircle extends StatelessWidget {
  const _BrandCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
