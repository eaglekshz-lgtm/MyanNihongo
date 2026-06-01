import 'package:flutter/material.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';

class NoVocabularyWarning extends StatelessWidget {
  const NoVocabularyWarning({super.key, required this.selectedLevel});

  final JlptLevel? selectedLevel;

  @override
  Widget build(BuildContext context) {
    final levelText = selectedLevel?.code ?? 'All Levels';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.orange.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: PremiumColors.panelSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PremiumColors.border, width: 0.8),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.orange,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'No vocabulary available for $levelText.',
              style: AppTheme.bodySmall.copyWith(
                color: AppColors.orange,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.35,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
