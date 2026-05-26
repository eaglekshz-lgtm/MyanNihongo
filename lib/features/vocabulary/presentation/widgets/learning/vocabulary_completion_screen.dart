import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:myan_nihongo/core/theme/app_theme.dart';

class VocabularyCompletionScreen extends StatelessWidget {
  final int totalCards;
  final int? blockNumber;
  final int hardCount;
  final int easyCount;
  final VoidCallback onRestart;
  final VoidCallback onExit;
  final VoidCallback onHome;

  const VocabularyCompletionScreen({
    super.key,
    required this.totalCards,
    this.blockNumber,
    required this.hardCount,
    required this.easyCount,
    required this.onRestart,
    required this.onExit,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // Background matching the learning screen
    final backgroundColor = cs.learningPageScaffold;

    return Container(
      color: backgroundColor,
      child: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _CompletionIconWithConfetti(),
                const SizedBox(height: 24),
                const _CompletionTitle(),
                const SizedBox(height: 12),
                _CompletionMessage(
                  totalCards: totalCards,
                  blockNumber: blockNumber,
                ),
                const SizedBox(height: 24),
                _CompletionStats(hardCount: hardCount, easyCount: easyCount),
                const SizedBox(height: 32),
                _CompletionActions(
                  onRestart: onRestart,
                  onExit: onExit,
                  onHome: onHome,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionIconWithConfetti extends StatefulWidget {
  const _CompletionIconWithConfetti();

  @override
  State<_CompletionIconWithConfetti> createState() =>
      _CompletionIconWithConfettiState();
}

class _CompletionIconWithConfettiState
    extends State<_CompletionIconWithConfetti>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ambient soft large glow (blur effect)
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                  blurRadius: 60,
                  spreadRadius: 25,
                ),
              ],
            ),
          ),

          // Outer thin ring
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF60A5FA).withValues(alpha: 0.8),
                width: 2,
              ),
            ),
          ),

          // Thick darker background (glassmorphic inner ring)
          Container(
            width: 145,
            height: 145,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0F172A).withValues(alpha: 0.5),
              border: Border.all(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
          ),

          // Inner bright circle with gradient and 3D shadow
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF60A5FA), Color(0xFF2563EB)], // Blue gradient
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 4,
                  offset: const Offset(0, 8), // Downward shadow
                ),
              ],
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 50,
              color: Colors.white,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),

          // Animated dots
          _AnimatedDot(
              top: 20,
              left: 95,
              color: const Color(0xFFE879F9),
              size: 8,
              animation: _controller,
              offsetDelay: 0.0),
          _AnimatedDot(
              top: 40,
              right: 45,
              color: const Color(0xFFF97316),
              size: 6,
              animation: _controller,
              offsetDelay: 0.2),
          _AnimatedDot(
              top: 85,
              right: 15,
              color: const Color(0xFF60A5FA),
              size: 8,
              animation: _controller,
              offsetDelay: 0.4),
          _AnimatedDot(
              bottom: 80,
              left: 15,
              color: const Color(0xFF34D399),
              size: 6,
              animation: _controller,
              offsetDelay: 0.9),
          _AnimatedDot(
              bottom: 30,
              right: 55,
              color: const Color(0xFFA78BFA),
              size: 6,
              animation: _controller,
              offsetDelay: 0.6),
          _AnimatedDot(
              bottom: 25,
              left: 65,
              color: const Color(0xFFFBBF24),
              size: 8,
              animation: _controller,
              offsetDelay: 0.8),
        ],
      ),
    );
  }
}

class _AnimatedDot extends StatelessWidget {
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final Color color;
  final double size;
  final Animation<double> animation;
  final double offsetDelay;

  const _AnimatedDot({
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.color,
    required this.size,
    required this.animation,
    required this.offsetDelay,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final value = animation.value;
          // Smooth bobbing using sine wave
          final offset = math.sin((value + offsetDelay) * 2 * math.pi) * 8.0;
          return Transform.translate(
            offset: Offset(0, offset),
            child: child,
          );
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _CompletionTitle extends StatelessWidget {
  const _CompletionTitle();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFF93C5FD), Color(0xFF3B82F6)], // Light blue to primary blue
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(bounds),
      child: Text(
        'Great Job!',
        style: AppTheme.headlineLarge.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 42,
          letterSpacing: -1.0,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _CompletionMessage extends StatelessWidget {
  final int totalCards;
  final int? blockNumber;
  const _CompletionMessage({required this.totalCards, this.blockNumber});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? const Color(0xFF8A9DB4)
        : const Color(0xFF4A5568);

    final textStyle = AppTheme.bodyLarge.copyWith(
      color: textColor,
      height: 1.6,
      fontSize: 16,
      fontWeight: FontWeight.w500,
    );

    return Column(
      children: [
        if (blockNumber != null) ...[
          Text(
            'You\'ve completed Set $blockNumber!',
            style: textStyle,
            textAlign: TextAlign.center,
          ),
        ] else ...[
          Text(
            'You\'ve completed all words!',
            style: textStyle,
            textAlign: TextAlign.center,
          ),
        ],
        Text(
          '$totalCards vocabulary cards learned.',
          style: textStyle,
          textAlign: TextAlign.center,
        ),
        Text(
          'Keep up the excellent work!',
          style: textStyle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _CompletionStats extends StatelessWidget {
  final int hardCount;
  final int easyCount;

  const _CompletionStats({required this.hardCount, required this.easyCount});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    const hardColor = Color(0xFFEF4444);
    final hardBg = isDark ? const Color(0xFF451A1A) : const Color(0xFFFEE2E2);
    final hardBorder = isDark
        ? const Color(0xFF7F1D1D)
        : const Color(0xFFFCA5A5);

    const easyColor = Color(0xFF22C55E);
    final easyBg = isDark ? const Color(0xFF143020) : const Color(0xFFDCFCE7);
    final easyBorder = isDark
        ? const Color(0xFF14532D)
        : const Color(0xFF86EFAC);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StatPill(
          icon: Icons.close_rounded,
          count: hardCount,
          label: 'Hard',
          color: hardColor,
          backgroundColor: hardBg,
          borderColor: hardBorder,
        ),
        const SizedBox(width: 16),
        _StatPill(
          icon: Icons.check_rounded,
          count: easyCount,
          label: 'Easy',
          color: easyColor,
          backgroundColor: easyBg,
          borderColor: easyBorder,
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final int count;
  final String label;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;

  const _StatPill({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: AppTheme.titleMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionActions extends StatelessWidget {
  final VoidCallback onRestart;
  final VoidCallback onExit;
  final VoidCallback onHome;

  const _CompletionActions({
    required this.onRestart,
    required this.onExit,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final secondaryBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final secondaryText = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6), // Solid blue
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.4),
                  blurRadius: 15,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: onRestart,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedRefresh,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Practice Again',
                    style: AppTheme.bodyLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onExit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: secondaryBg,
                    foregroundColor: secondaryText,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowLeft01,
                        color: secondaryText,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Back',
                        style: AppTheme.bodyMedium.copyWith(
                          color: secondaryText,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: onHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: secondaryBg,
                    foregroundColor: secondaryText,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedHome01,
                        color: secondaryText,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Home',
                        style: AppTheme.bodyMedium.copyWith(
                          color: secondaryText,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
