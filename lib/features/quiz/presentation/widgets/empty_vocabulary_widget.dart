import 'package:flutter/material.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/premium_surface.dart';
import 'jlpt_level_selector.dart';
import 'no_vocabulary_warning.dart';

class EmptyVocabularyWidget extends StatelessWidget {
  const EmptyVocabularyWidget({
    super.key,
    required this.selectedLevel,
    required this.onLevelSelected,
  });

  final JlptLevel? selectedLevel;
  final ValueChanged<JlptLevel?> onLevelSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _EmptyQuizAppBar(),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _EmptySummaryCard(),
                    const SizedBox(height: 18),
                    Text(
                      'CHOOSE LEVEL',
                      style: AppTextStyles.eyebrow.copyWith(
                        color: context.premiumColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    JlptLevelSelector(
                      selectedLevel: selectedLevel,
                      onSelected: onLevelSelected,
                    ),
                    const SizedBox(height: 18),
                    NoVocabularyWarning(selectedLevel: selectedLevel),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyQuizAppBar extends StatelessWidget {
  const _EmptyQuizAppBar();

  @override
  Widget build(BuildContext context) {
    return const PremiumAppBar(title: 'Quiz setup');
  }
}

class _EmptySummaryCard extends StatelessWidget {
  const _EmptySummaryCard();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.premiumColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: context.premiumColors.panelElevated,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.premiumColors.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VOCABULARY QUIZ',
            style: AppTextStyles.eyebrow.copyWith(
              color: palette.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
              height: 1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No words ready',
            style: AppTextStyles.headingLarge.copyWith(
              color: palette.text,
              fontSize: 29,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
              height: 1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Try another level to start a vocabulary quiz.',
            style: AppTextStyles.titleMedium.copyWith(
              color: context.premiumColors.textMuted,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
