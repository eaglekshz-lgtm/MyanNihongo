import 'package:flutter/material.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';

class JlptLevelSelector extends StatelessWidget {
  const JlptLevelSelector({
    super.key,
    required this.selectedLevel,
    required this.onSelected,
  });

  final JlptLevel? selectedLevel;
  final ValueChanged<JlptLevel?> onSelected;

  static const _levels = [
    _LevelOption(null, 'All', 'Mix'),
    _LevelOption(JlptLevel.n5, 'N5', 'Beg'),
    _LevelOption(JlptLevel.n4, 'N4', 'Elem'),
    _LevelOption(JlptLevel.n3, 'N3', 'Mid'),
    _LevelOption(JlptLevel.n2, 'N2', 'Adv'),
    _LevelOption(JlptLevel.n1, 'N1', 'Pro'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.premiumColors;
    final selectedIndex = _levels.indexWhere(
      (level) => level.level == selectedLevel,
    );
    final safeSelectedIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return Container(
      height: 66,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: palette.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 0.8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / _levels.length;

          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                left: safeSelectedIndex * tabWidth + 1,
                top: 0,
                width: tabWidth - 2,
                height: constraints.maxHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: palette.borderStrong.withValues(alpha: 0.34),
                      width: 0.8,
                    ),
                    color: palette.accent,
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.shadow.withValues(
                          alpha:
                              Theme.of(context).colorScheme.brightness ==
                                  Brightness.dark
                              ? 0.22
                              : 0.08,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: _levels.map((level) {
                  final isSelected = level.level == selectedLevel;
                  const selectedPrimary = Color(0xFFFFFFFF);
                  const selectedSecondary = Color(0xD9FFFFFF);

                  return Expanded(
                    child: Material(
                      color: Theme.of(context).colorScheme.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: isSelected
                            ? null
                            : () => onSelected(level.level),
                        borderRadius: BorderRadius.circular(14),
                        splashColor: palette.accent.withValues(alpha: 0.10),
                        highlightColor: palette.accent.withValues(alpha: 0.04),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              style: AppTheme.titleLarge.copyWith(
                                color: isSelected
                                    ? selectedPrimary
                                    : palette.textMuted,
                                fontSize: level.level == null ? 14 : 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                height: 1,
                              ),
                              child: Text(
                                level.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              style: AppTheme.bodySmall.copyWith(
                                color: isSelected
                                    ? selectedSecondary
                                    : palette.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0,
                                height: 1,
                              ),
                              child: Text(
                                isSelected
                                    ? context.l10n.active
                                    : context.l10n.quizLevelTabDescription(
                                        level.level,
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LevelOption {
  const _LevelOption(this.level, this.label, this.description);

  final JlptLevel? level;
  final String label;
  final String description;
}
