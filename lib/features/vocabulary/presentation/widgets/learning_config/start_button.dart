import 'package:flutter/material.dart';
import 'package:myan_nihongo/core/theme/app_colors.dart';
import 'package:myan_nihongo/core/theme/app_theme.dart';

class StartButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const StartButton({
    super.key,
    required this.onPressed,
    this.label = 'Start Learning',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      color: AppColors.pageBg,
      child: SafeArea(
        top: false,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.surfaceDark,
            foregroundColor: AppColors.textPrimaryInv,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(46),
            ),
            elevation: 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.play_arrow_outlined, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTheme.bodyLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
