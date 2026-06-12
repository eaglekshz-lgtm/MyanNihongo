import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'vocabulary_completion_screen.dart';

class LearningCompletionScreen extends ConsumerWidget {
  final int totalCards;
  final int? blockNumber;
  final int hardCount;
  final int easyCount;
  final bool showStats;
  final bool hasPlayedCompletionSound;
  final VoidCallback onSoundPlayed;
  final VoidCallback onRestart;
  final VoidCallback onExit;
  final VoidCallback onHome;
  final VoidCallback? onQuiz;

  const LearningCompletionScreen({
    super.key,
    required this.totalCards,
    this.blockNumber,
    required this.hardCount,
    required this.easyCount,
    this.showStats = true,
    required this.hasPlayedCompletionSound,
    required this.onSoundPlayed,
    required this.onRestart,
    required this.onExit,
    required this.onHome,
    this.onQuiz,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Play completion sound once
    if (!hasPlayedCompletionSound) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onSoundPlayed();
      });
    }

    return VocabularyCompletionScreen(
      totalCards: totalCards,
      blockNumber: blockNumber,
      hardCount: hardCount,
      easyCount: easyCount,
      showStats: showStats,
      onRestart: onRestart,
      onExit: onExit,
      onHome: onHome,
      onQuiz: onQuiz,
    );
  }
}
