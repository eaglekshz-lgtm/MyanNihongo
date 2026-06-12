import 'package:flutter/material.dart';
import 'package:myan_nihongo/core/theme/app_theme.dart';

/// Legacy-named solid surface container.
///
/// The public API is kept so existing pages do not need a parallel component,
/// but the rendering is now an opaque/tinted panel without backdrop blur.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.blur = 18.0,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.margin,
    this.tintColor,
    this.tintOpacity = 0.14,
    this.borderColor,
    this.borderWidth = 1.5,
    this.width,
    this.constraints,
    this.shadow = true,
  });

  final Widget child;

  /// Retained for compatibility; no backdrop blur is rendered.
  final double blur;

  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// Base tint colour. Defaults to the current surface color.
  final Color? tintColor;

  /// Alpha [0-1] of the tint overlay.
  final double tintOpacity;

  /// Border colour.
  final Color? borderColor;
  final double borderWidth;

  final double? width;
  final BoxConstraints? constraints;

  /// Whether to render a soft drop-shadow beneath the card.
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final effectiveTint = tintColor == null
        ? cs.glassTintBase
        : tintColor!.withValues(alpha: tintOpacity);
    final effectiveBorder = borderColor ?? cs.glassBorder;

    return Container(
      margin: margin,
      width: width,
      constraints: constraints,
      decoration: shadow
          ? BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: [
                BoxShadow(
                  color: cs.fixedBlack.withValues(alpha: cs.glassShadowAlpha),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                  spreadRadius: -6,
                ),
              ],
            )
          : null,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: effectiveBorder, width: borderWidth),
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Container(
            padding: padding,
            color: effectiveTint,
            child: child,
          ),
        ),
      ),
    );
  }
}
