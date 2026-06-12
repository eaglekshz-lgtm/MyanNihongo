import 'package:flutter/material.dart';

/// Solid page background wrapper retained for existing learning screens.
class MeshBackground extends StatelessWidget {
  const MeshBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return RepaintBoundary(
      child: ColoredBox(color: cs.surfaceContainerLowest, child: child),
    );
  }
}
