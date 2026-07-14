import 'package:flutter/material.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';

class NoVocabularyWarning extends StatelessWidget {
  const NoVocabularyWarning({super.key, required this.selectedLevel});

  final JlptLevel? selectedLevel;

  @override
  Widget build(BuildContext context) {
    final levelText = selectedLevel?.code ?? context.l10n.allLevels;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.warning.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.warning.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: context.premiumColors.panelSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.premiumColors.border,
                width: 0.8,
              ),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: colorScheme.warning,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              context.l10n.noVocabularyAvailableFor(levelText),
              style: AppTheme.bodySmall.copyWith(
                color: colorScheme.warning,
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
