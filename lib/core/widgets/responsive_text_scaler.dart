import 'dart:math' as math;

import 'package:flutter/widgets.dart';

class ResponsiveTextScaler extends StatelessWidget {
  const ResponsiveTextScaler({super.key, required this.child});

  final Widget child;

  static double tabletScaleFor(Size size) {
    final shortestSide = math.min(size.width, size.height);
    if (shortestSide < 600) return 1.0;
    if (shortestSide >= 900) return 1.12;
    if (shortestSide >= 760) return 1.10;
    return 1.08;
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final tabletScale = tabletScaleFor(mediaQuery.size);
    if (tabletScale == 1.0) return child;

    final userScale = mediaQuery.textScaler.scale(14) / 14;

    return MediaQuery(
      data: mediaQuery.copyWith(
        textScaler: TextScaler.linear(userScale * tabletScale),
      ),
      child: child,
    );
  }
}
