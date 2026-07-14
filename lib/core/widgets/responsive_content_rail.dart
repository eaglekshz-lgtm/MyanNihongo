import 'dart:math' as math;

import 'package:flutter/widgets.dart';

class ResponsiveContentRail extends StatelessWidget {
  const ResponsiveContentRail({
    super.key,
    required this.child,
    this.compactMaxWidth = 400,
    this.tabletPortraitMaxWidth = 760,
    this.tabletLandscapeMaxWidth = 960,
    this.desktopMaxWidth = 1080,
  });

  final Widget child;
  final double compactMaxWidth;
  final double tabletPortraitMaxWidth;
  final double tabletLandscapeMaxWidth;
  final double desktopMaxWidth;

  static double maxWidthFor(
    BoxConstraints constraints, {
    double compactMaxWidth = 400,
    double tabletPortraitMaxWidth = 760,
    double tabletLandscapeMaxWidth = 960,
    double desktopMaxWidth = 1080,
  }) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final isLandscape = width > height;
    final targetWidth = width >= 1180
        ? desktopMaxWidth
        : width >= 840 && isLandscape
        ? tabletLandscapeMaxWidth
        : width >= 700
        ? tabletPortraitMaxWidth
        : compactMaxWidth;

    return math.min(width, targetWidth);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidthFor(
                constraints,
                compactMaxWidth: compactMaxWidth,
                tabletPortraitMaxWidth: tabletPortraitMaxWidth,
                tabletLandscapeMaxWidth: tabletLandscapeMaxWidth,
                desktopMaxWidth: desktopMaxWidth,
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }
}
