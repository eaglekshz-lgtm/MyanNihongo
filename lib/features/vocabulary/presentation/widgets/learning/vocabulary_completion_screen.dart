import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:myan_nihongo/core/theme/app_colors.dart';
import 'package:myan_nihongo/core/theme/app_theme.dart';
import 'package:myan_nihongo/core/widgets/premium_surface.dart';

const Color _completionSurface = Color(0xFF12100C);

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
    return ColoredBox(
      color: _completionSurface,
      child: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                color: _completionSurface,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _CompletionIconWithConfetti(),
                  const SizedBox(height: 18),
                  const _CompletionTitle(),
                  const SizedBox(height: 10),
                  _CompletionMessage(
                    totalCards: totalCards,
                    blockNumber: blockNumber,
                  ),
                  const SizedBox(height: 22),
                  _CompletionStats(hardCount: hardCount, easyCount: easyCount),
                  const SizedBox(height: 28),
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
    const success = AppColors.greenLight;
    final successContainer = AppColors.greenLight.withValues(alpha: 0.12);
    final successBorder = AppColors.greenLight.withValues(alpha: 0.28);
    const elevatedSurface = PremiumColors.panelElevated;
    final shadowColor = Colors.black.withValues(alpha: 0.30);

    return SizedBox(
      width: 190,
      height: 190,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 118,
            height: 118,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: success.withValues(alpha: 0.20),
                  blurRadius: 54,
                  spreadRadius: 20,
                ),
              ],
            ),
          ),

          Container(
            width: 158,
            height: 158,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: successBorder, width: 1.2),
            ),
          ),

          Container(
            width: 126,
            height: 126,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: elevatedSurface,
              border: Border.all(color: PremiumColors.border, width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
          ),

          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: successContainer,
              border: Border.all(color: successBorder, width: 1),
              boxShadow: [
                BoxShadow(
                  color: success.withValues(alpha: 0.22),
                  blurRadius: 18,
                  spreadRadius: 2,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, size: 46, color: success),
          ),

          _AnimatedDot(
            top: 14,
            left: 86,
            color: success.withValues(alpha: 0.58),
            size: 8,
            animation: _controller,
            offsetDelay: 0.0,
          ),
          _AnimatedDot(
            top: 32,
            right: 35,
            color: AppColors.amber.withValues(alpha: 0.62),
            size: 6,
            animation: _controller,
            offsetDelay: 0.2,
          ),
          _AnimatedDot(
            top: 76,
            right: 8,
            color: PremiumColors.textSoft.withValues(alpha: 0.42),
            size: 8,
            animation: _controller,
            offsetDelay: 0.4,
          ),
          _AnimatedDot(
            bottom: 68,
            left: 10,
            color: success.withValues(alpha: 0.70),
            size: 6,
            animation: _controller,
            offsetDelay: 0.9,
          ),
          _AnimatedDot(
            bottom: 24,
            right: 46,
            color: success.withValues(alpha: 0.54),
            size: 6,
            animation: _controller,
            offsetDelay: 0.6,
          ),
          _AnimatedDot(
            bottom: 20,
            left: 52,
            color: AppColors.amber.withValues(alpha: 0.48),
            size: 8,
            animation: _controller,
            offsetDelay: 0.8,
          ),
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
          return Transform.translate(offset: Offset(0, offset), child: child);
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _CompletionTitle extends StatelessWidget {
  const _CompletionTitle();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Great Job!',
      style: AppTheme.headlineLarge.copyWith(
        color: PremiumColors.text,
        fontWeight: FontWeight.w900,
        fontSize: 34,
        letterSpacing: 0,
        height: 1,
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _CompletionMessage extends StatelessWidget {
  final int totalCards;
  final int? blockNumber;
  const _CompletionMessage({required this.totalCards, this.blockNumber});

  @override
  Widget build(BuildContext context) {
    final textStyle = AppTheme.bodyLarge.copyWith(
      color: PremiumColors.textSoft,
      height: 1.45,
      fontSize: 15,
      fontWeight: FontWeight.w600,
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
    const hardColor = AppColors.red;
    const easyColor = AppColors.greenLight;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StatPill(
          icon: Icons.close_rounded,
          count: hardCount,
          label: 'Hard',
          color: hardColor,
          backgroundColor: PremiumColors.panelSoft,
        ),
        const SizedBox(width: 16),
        _StatPill(
          icon: Icons.check_rounded,
          count: easyCount,
          label: 'Easy',
          color: easyColor,
          backgroundColor: PremiumColors.panelSoft,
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

  const _StatPill({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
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
    const primaryBg = AppColors.greenLight;
    const secondaryBg = PremiumColors.panelSoft;
    const secondaryText = PremiumColors.textSoft;

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: primaryBg,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: primaryBg.withValues(alpha: 0.28),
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
                foregroundColor: AppColors.surfaceWhite,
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
                    color: AppColors.surfaceWhite,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Practice Again',
                    style: AppTheme.bodyLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.surfaceWhite,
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
                      const HugeIcon(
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
                      const HugeIcon(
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
