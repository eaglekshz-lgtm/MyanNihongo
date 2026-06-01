import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// A premium, glossy bubble decoration widget for cards.
/// Replaces the single flat circle (which could look like a nipple)
/// with a dynamic, layered cluster of actual glossy bubbles.
class CardBubbleDecoration extends StatelessWidget {
  const CardBubbleDecoration({
    super.key,
    this.borderRadius = 20.0,
  });

  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Bubble 1 (Large Main Bubble)
            Positioned(
              right: -25,
              top: -45,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surfaceBlob.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.35),
                    radius: 0.75,
                    colors: [
                      AppColors.surfaceBlob.withValues(alpha: 0.7),
                      AppColors.surfaceBlob.withValues(alpha: 0.25),
                    ],
                  ),
                ),
              ),
            ),
            // Bubble 2 (Medium Bubble)
            Positioned(
              right: 60,
              top: -15,
              child: Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surfaceBlob.withValues(alpha: 0.2),
                    width: 1.0,
                  ),
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.35),
                    radius: 0.75,
                    colors: [
                      AppColors.surfaceBlob.withValues(alpha: 0.75),
                      AppColors.surfaceBlob.withValues(alpha: 0.15),
                    ],
                  ),
                ),
              ),
            ),
            // Bubble 3 (Small Bubble)
            Positioned(
              right: 15,
              top: 55,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surfaceBlob.withValues(alpha: 0.15),
                    width: 1.0,
                  ),
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.35),
                    radius: 0.75,
                    colors: [
                      AppColors.surfaceBlob.withValues(alpha: 0.8),
                      AppColors.surfaceBlob.withValues(alpha: 0.1),
                    ],
                  ),
                ),
              ),
            ),
            // Bubble 4 (Tiny Floating Bubble)
            Positioned(
              right: 85,
              top: 40,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surfaceBlob.withValues(alpha: 0.1),
                    width: 0.8,
                  ),
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.35),
                    radius: 0.75,
                    colors: [
                      AppColors.surfaceBlob.withValues(alpha: 0.85),
                      AppColors.surfaceBlob.withValues(alpha: 0.05),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
