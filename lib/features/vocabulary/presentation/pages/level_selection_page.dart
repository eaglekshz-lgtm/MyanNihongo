import 'package:flutter/material.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/routes/arguments/learning_mode_config_args.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../widgets/level_card_widget.dart';

class LevelSelectionPage extends StatelessWidget {
  const LevelSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumColors.ink,
      body: PremiumAtmosphere(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PremiumAppBar(
                  title: 'Select JLPT Level',
                  onBack: () => Navigator.of(context).pop(),
                ),
                const SizedBox(height: 22),
                PremiumPanel(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                  radius: 28,
                  child: Column(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.greenLight,
                              AppColors.green.withValues(alpha: 0.78),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.greenLight.withValues(
                                alpha: 0.24,
                              ),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          color: PremiumColors.text,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Choose your level',
                        style: AppTextStyles.headingLarge.copyWith(
                          color: PremiumColors.text,
                          fontSize: 31,
                          fontWeight: FontWeight.w800,
                          height: 1.05,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 9),
                      Text(
                        'Select the JLPT track you want to practice with the new focused study system.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: PremiumColors.textSoft,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.38,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const PremiumSectionLabel('Available tracks'),
                const SizedBox(height: 14),
                const Expanded(child: _LevelsList()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Separated widget for levels list to prevent unnecessary rebuilds
class _LevelsList extends StatelessWidget {
  const _LevelsList();

  static const _levels = [
    _LevelData(
      level: 'N5',
      title: 'JLPT N5',
      description: 'Beginner · Basic vocabulary and grammar',
      difficulty: 'Easiest',
    ),
    _LevelData(
      level: 'N4',
      title: 'JLPT N4',
      description: 'Elementary · Simple everyday conversations',
      difficulty: 'Easy',
    ),
    _LevelData(
      level: 'N3',
      title: 'JLPT N3',
      description: 'Intermediate · Daily life situations',
      difficulty: 'Medium',
    ),
    _LevelData(
      level: 'N2',
      title: 'JLPT N2',
      description: 'Upper intermediate · Complex topics',
      difficulty: 'Hard',
    ),
    _LevelData(
      level: 'N1',
      title: 'JLPT N1',
      description: 'Advanced · Native-level fluency',
      difficulty: 'Hardest',
    ),
  ];

  void _navigateToLearningConfig(BuildContext context, String level) {
    // Navigate directly to learning mode config, skipping category selection
    // Default to 'all' word types (no filtering by category)
    Navigator.pushNamed(
      context,
      RouteNames.learningModeConfig,
      arguments: LearningModeConfigArgs(
        level: level,
        wordType: null, // null means 'all' word types
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: _levels.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final levelData = _levels[index];
        return LevelCardWidget(
          level: levelData.level,
          title: levelData.title,
          description: levelData.description,
          difficulty: levelData.difficulty,
          onTap: () => _navigateToLearningConfig(context, levelData.level),
        );
      },
    );
  }
}

/// Immutable data class for level information
class _LevelData {
  final String level;
  final String title;
  final String description;
  final String difficulty;

  const _LevelData({
    required this.level,
    required this.title,
    required this.description,
    required this.difficulty,
  });
}
