import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';

class StartQuizButton extends StatelessWidget {
  const StartQuizButton({
    super.key,
    required this.isEnabled,
    this.isLoading = false,
    required this.onPressed,
  });

  final bool isEnabled;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final background = isEnabled
        ? AppColors.greenLight
        : PremiumColors.panelSoft;
    final foreground = isEnabled ? PremiumColors.text : PremiumColors.textMuted;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: PremiumColors.ink,
        border: const Border(
          top: BorderSide(color: PremiumColors.border, width: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 12,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: isEnabled ? onPressed : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: background,
                  disabledBackgroundColor: background,
                  foregroundColor: foreground,
                  disabledForegroundColor: foreground,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isEnabled
                          ? AppColors.greenLight
                          : PremiumColors.border,
                    ),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isLoading
                          ? Icons.hourglass_top_rounded
                          : Icons.play_arrow_rounded,
                      color: foreground,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isLoading
                          ? 'Loading quiz...'
                          : isEnabled
                          ? 'Start Quiz'
                          : 'No vocabulary available',
                      style: AppTheme.bodyLarge.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
