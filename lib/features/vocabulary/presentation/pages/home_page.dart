import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../../../core/widgets/mesh_background.dart';
import '../../data/models/block_progress_model.dart';
import '../../data/providers/learning_stats_provider.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../data/providers/weak_words_provider.dart';
import '../widgets/streak_card_widget.dart';

const int _homeDefaultBatchSize = 20;
const String _homeDefaultLevel = 'N5';

final _continueStudySnapshotProvider =
    FutureProvider.autoDispose<_ContinueStudySnapshot?>((ref) async {
      final blockProgressBox = ref.watch(blockProgressBoxProvider);
      final prefs = ref.watch(appPreferencesBoxProvider);
      final progressItems =
          blockProgressBox.values
              .where((progress) => progress.totalWords > 0)
              .toList()
            ..sort((a, b) => b.lastStudied.compareTo(a.lastStudied));

      BlockProgressModel? latestIncomplete;
      for (final progress in progressItems) {
        if (!progress.isCompleted) {
          latestIncomplete = progress;
          break;
        }
      }

      final latestProgress =
          latestIncomplete ??
          (progressItems.isNotEmpty ? progressItems.first : null);

      final storedMode = prefs.get(PreferenceKeys.lastLearningMode);

      if (latestProgress == null) return null;

      return _ContinueStudySnapshot(
        level: latestProgress.level,
        wordType: latestProgress.wordType,
        learningMode: storedMode is String
            ? storedMode
            : CardStyle.recallMode.code,
        startIndex: latestProgress.startIndex,
        batchSize: latestProgress.totalWords,
        blockNumber: latestProgress.blockNumber,
        completedWords: latestProgress.completedWords,
        totalWords: latestProgress.totalWords,
      );
    });

class _ContinueStudySnapshot {
  final String level;
  final String? wordType;
  final String learningMode;
  final int startIndex;
  final int batchSize;
  final int blockNumber;
  final int completedWords;
  final int totalWords;

  const _ContinueStudySnapshot({
    required this.level,
    required this.wordType,
    required this.learningMode,
    required this.startIndex,
    required this.batchSize,
    required this.blockNumber,
    required this.completedWords,
    required this.totalWords,
  });
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  String _selectedLevel = _homeDefaultLevel;

  @override
  void initState() {
    super.initState();
    // Check streak status when home page loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(userStreakProvider.notifier).checkStreakStatus();
      ref.read(vocabularySyncControllerProvider.notifier).syncIfNeeded();
      _loadStoredLevel();
    });
  }

  void _loadStoredLevel() {
    final prefs = ref.read(appPreferencesBoxProvider);
    final storedLevel = prefs.get(PreferenceKeys.selectedLevel);
    if (storedLevel is String && mounted) {
      setState(() => _selectedLevel = storedLevel);
    }
  }

  Future<void> _openContinueStudy(_ContinueStudySnapshot snapshot) async {
    final prefs = ref.read(appPreferencesBoxProvider);

    await Future.wait([
      prefs.put(PreferenceKeys.selectedLevel, snapshot.level),
      prefs.put(PreferenceKeys.lastStudyLevel, snapshot.level),
      prefs.put(PreferenceKeys.lastLearningMode, snapshot.learningMode),
      prefs.put(PreferenceKeys.lastStudyStartIndex, snapshot.startIndex),
      prefs.put(PreferenceKeys.lastStudyBatchSize, snapshot.batchSize),
    ]);

    unawaited(
      ref
          .read(
            prefetchVocabularyRangeProvider((
              level: snapshot.level,
              offset: snapshot.startIndex,
              limit: snapshot.batchSize,
            )).future,
          )
          .catchError((Object error, StackTrace stackTrace) => false),
    );

    if (!mounted) return;
    await Navigator.pushNamed(
      context,
      RouteNames.vocabularyLearning,
      arguments: VocabularyLearningArgs(
        level: snapshot.level,
        wordType: snapshot.wordType,
        learningMode: snapshot.learningMode,
        startIndex: snapshot.startIndex,
        batchSize: snapshot.batchSize,
      ),
    );
    _refreshHomeProgress();
  }

  Future<void> _openFlashcards() async {
    await Navigator.pushNamed(context, RouteNames.levelSelection);
    _refreshHomeProgress();
  }

  Future<void> _openQuiz() async {
    await Navigator.pushNamed(context, RouteNames.quizSetup);
    _refreshHomeProgress();
  }

  Future<void> _openListening() async {
    await Navigator.pushNamed(
      context,
      RouteNames.listeningMode,
      arguments: ListeningModeArgs(level: _selectedLevel),
    );
    _refreshHomeProgress();
  }

  Future<void> _openDueReview() async {
    await Navigator.pushNamed(context, RouteNames.srsDueReview);
    _refreshHomeProgress();
  }

  Future<void> _openWeakWords() async {
    await Navigator.pushNamed(context, RouteNames.weakWords);
    _refreshHomeProgress();
  }

  Future<void> _openBookmarks() async {
    await Navigator.pushNamed(context, RouteNames.bookmarkedVocabulary);
    _refreshHomeProgress();
  }

  Future<void> _showDailyGoalPicker(int currentGoal) async {
    final selectedGoal = await showDialog<int>(
      context: context,
      builder: (context) => _DailyGoalPickerDialog(currentGoal: currentGoal),
    );

    if (selectedGoal == null) return;

    final prefs = ref.read(appPreferencesBoxProvider);
    await prefs.put(PreferenceKeys.dailyGoalWords, selectedGoal);
    ref.invalidate(dailyLearningStatsProvider);
  }

  void _refreshHomeProgress() {
    ref.invalidate(_continueStudySnapshotProvider);
    ref.invalidate(dailyLearningStatsProvider);
    ref.invalidate(srsDueCountProvider);
    ref.invalidate(weakWordsCountProvider);
  }

  @override
  Widget build(BuildContext context) {
    final continueSnapshot = ref.watch(_continueStudySnapshotProvider);
    final dueCountAsync = ref.watch(srsDueCountProvider);
    final weakWordsCountAsync = ref.watch(weakWordsCountProvider);
    final dailyStatsAsync = ref.watch(dailyLearningStatsProvider);

    return Scaffold(
      body: MeshBackground(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _WelcomeHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Streak Card
                    const StreakCardWidget(),
                    const SizedBox(height: 24),
                    const _HomeSectionHeader(title: 'Today', label: 'Goal'),
                    const SizedBox(height: 12),
                    _DailyGoalCard(
                      statsAsync: dailyStatsAsync,
                      onTap: () => unawaited(
                        _showDailyGoalPicker(
                          dailyStatsAsync.valueOrNull?.dailyGoalWords ??
                              AppConstants.defaultDailyGoalWords,
                        ),
                      ),
                    ),
                    if (continueSnapshot.valueOrNull != null) ...[
                      const SizedBox(height: 14),
                      _ContinueStudyingCard(
                        snapshot: continueSnapshot.valueOrNull!,
                        onTap: () => unawaited(
                          _openContinueStudy(continueSnapshot.valueOrNull!),
                        ),
                      ),
                    ],
                    const SizedBox(height: 26),
                    const _HomeSectionHeader(title: 'Review', label: 'SRS'),
                    const SizedBox(height: 12),
                    _DueReviewCard(
                      dueCountAsync: dueCountAsync,
                      onTap: () => unawaited(_openDueReview()),
                    ),
                    const SizedBox(height: 12),
                    _WeakWordsCard(
                      weakCountAsync: weakWordsCountAsync,
                      onTap: () => unawaited(_openWeakWords()),
                    ),
                    const SizedBox(height: 28),
                    _StudyModesSection(
                      onFlashcards: () => unawaited(_openFlashcards()),
                      onQuiz: () => unawaited(_openQuiz()),
                      onListening: () => unawaited(_openListening()),
                    ),
                    const SizedBox(height: 28),
                    _LibrarySection(
                      onBookmarks: () => unawaited(_openBookmarks()),
                    ),
                    const SizedBox(height: 34),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader();

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final hour = DateTime.now().hour;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, statusBarHeight + 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: const Text('👋', style: TextStyle(fontSize: 20)),
              ),
              _TimeBasedGreetingBadge(hour: hour),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            'Welcome Back! 🎌',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 32,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Ready to continue your Japanese journey',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: cs.onSurfaceVariant.withValues(alpha: 0.85),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeBasedGreetingBadge extends StatelessWidget {
  final int hour;

  const _TimeBasedGreetingBadge({required this.hour});

  String get _greeting {
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulsingDot(color: cs.primary),
          const SizedBox(width: 8),
          Text(
            _greeting,
            style: AppTheme.bodyMedium.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;

  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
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
      width: 12,
      height: 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_controller.value * 1.5),
                child: Opacity(
                  opacity: (1.0 - _controller.value) * 0.7,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            },
          ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: 0.4),
                  blurRadius: 3,
                  spreadRadius: 0.5,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSectionHeader extends StatelessWidget {
  final String title;
  final String label;

  const _HomeSectionHeader({required this.title, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTheme.titleLarge.copyWith(
              color: cs.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: cs.homeFeatureSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: cs.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  final AsyncValue<DailyLearningStats> statsAsync;
  final VoidCallback onTap;

  const _DailyGoalCard({required this.statsAsync, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final stats = statsAsync.valueOrNull;
    final isLoading = statsAsync.isLoading && stats == null;
    final studiedToday = stats?.studiedToday ?? 0;
    final dailyGoal =
        stats?.dailyGoalWords ?? AppConstants.defaultDailyGoalWords;
    final progress = stats?.dailyProgress ?? 0.0;
    final hasMetGoal = stats?.hasMetGoal ?? false;
    final dueCount = stats?.dueReviewCount ?? 0;
    final trackedWords = stats?.trackedWords ?? 0;
    final accent = hasMetGoal ? cs.success : cs.primary;
    final title = hasMetGoal ? 'Daily Goal Complete' : 'Daily Goal';
    final subtitle = isLoading
        ? 'Checking today\'s progress...'
        : hasMetGoal
        ? 'Nice work. You reached today\'s target.'
        : '${dailyGoal - studiedToday > 0 ? dailyGoal - studiedToday : 0} more ${dailyGoal - studiedToday == 1 ? 'word' : 'words'} to reach today\'s goal';

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: accent,
      tintOpacity: 0.06,
      borderColor: accent.withValues(alpha: 0.22),
      borderWidth: 1.1,
      shadow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Center(
                        child: HugeIcon(
                          icon: hasMetGoal
                              ? HugeIcons.strokeRoundedCheckmarkCircle01
                              : HugeIcons.strokeRoundedTarget02,
                          color: accent,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTheme.titleMedium.copyWith(
                              color: cs.onSurface,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.bodySmall.copyWith(
                              color: cs.onSurfaceVariant.withValues(alpha: 0.72),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$studiedToday/$dailyGoal',
                      style: AppTheme.titleLarge.copyWith(
                        color: accent,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        backgroundColor: cs.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DailyGoalMetric(
                        label: 'Today',
                        value: studiedToday.toString(),
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DailyGoalMetric(
                        label: 'Due',
                        value: dueCount.toString(),
                        color: dueCount > 0 ? cs.warning : cs.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DailyGoalMetric(
                        label: 'Tracked',
                        value: trackedWords.toString(),
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyGoalPickerDialog extends StatelessWidget {
  final int currentGoal;

  const _DailyGoalPickerDialog({required this.currentGoal});

  static const List<int> _goalOptions = [10, 20, 30, 50];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final options = {..._goalOptions, currentGoal}.toList()..sort();

    return AlertDialog(
      title: const Text('Daily Goal'),
      content: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final goal in options)
            ChoiceChip(
              label: Text('$goal words'),
              selected: goal == currentGoal,
              selectedColor: cs.primaryContainer,
              onSelected: (_) => Navigator.of(context).pop(goal),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _DailyGoalMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _DailyGoalMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.titleMedium.copyWith(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.bodySmall.copyWith(
              color: cs.onSurfaceVariant.withValues(alpha: 0.70),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueStudyingCard extends StatelessWidget {
  final _ContinueStudySnapshot snapshot;
  final VoidCallback onTap;

  const _ContinueStudyingCard({required this.snapshot, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final data = snapshot;
    final safeTotal = data.totalWords <= 0
        ? _homeDefaultBatchSize
        : data.totalWords;
    final progress = (data.completedWords / safeTotal).clamp(0.0, 1.0);
    final modeName =
        CardStyle.fromCode(data.learningMode)?.displayName ?? 'Recall Mode';

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: cs.primary,
      tintOpacity: 0.06,
      borderColor: cs.primary.withValues(alpha: 0.26),
      borderWidth: 1.2,
      shadow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedBookOpen01,
                      color: cs.primary,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Continue Studying',
                        style: AppTheme.bodySmall.copyWith(
                          color: cs.onSurface.withValues(alpha: 0.62),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Set ${data.blockNumber} · ${data.completedWords}/$safeTotal words · ${data.level}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.titleMedium.copyWith(
                          color: cs.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        modeName,
                        style: AppTheme.bodySmall.copyWith(
                          color: cs.onSurfaceVariant.withValues(alpha: 0.72),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          height: 6,
                          color: cs.surfaceContainerHighest,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            child: Container(color: cs.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedPlay,
                      color: cs.primary,
                      size: 34,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DueReviewCard extends StatelessWidget {
  final AsyncValue<int> dueCountAsync;
  final VoidCallback onTap;

  const _DueReviewCard({required this.dueCountAsync, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dueCount = dueCountAsync.valueOrNull ?? 0;
    final isLoading = dueCountAsync.isLoading;
    final hasDueWords = dueCount > 0;
    final accent = hasDueWords ? cs.warning : cs.primary;
    final title = hasDueWords ? 'Review Due Words' : 'Review Queue';
    final subtitle = isLoading
        ? 'Checking due words...'
        : hasDueWords
        ? '$dueCount ${dueCount == 1 ? 'word' : 'words'} ready for review'
        : 'All caught up for now';

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: accent,
      tintOpacity: 0.06,
      borderColor: accent.withValues(alpha: 0.25),
      borderWidth: 1.1,
      shadow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedNotebook,
                      color: accent,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTheme.titleMedium.copyWith(
                          color: cs.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.bodySmall.copyWith(
                          color: cs.onSurfaceVariant.withValues(alpha: 0.72),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                if (isLoading)
                  SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: accent,
                    ),
                  )
                else
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: HugeIcon(
                        icon: hasDueWords
                            ? HugeIcons.strokeRoundedPlay
                            : HugeIcons.strokeRoundedCheckmarkCircle02,
                        color: accent,
                        size: 28,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeakWordsCard extends StatelessWidget {
  final AsyncValue<int> weakCountAsync;
  final VoidCallback onTap;

  const _WeakWordsCard({required this.weakCountAsync, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final weakCount = weakCountAsync.valueOrNull ?? 0;
    final isLoading = weakCountAsync.isLoading;
    final hasWeakWords = weakCount > 0;
    final accent = hasWeakWords ? cs.error : cs.primary;
    final subtitle = isLoading
        ? 'Checking mistake history...'
        : hasWeakWords
        ? '$weakCount ${weakCount == 1 ? 'word' : 'words'} need attention'
        : 'No repeated mistakes yet';

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: accent,
      tintOpacity: 0.06,
      borderColor: accent.withValues(alpha: 0.25),
      borderWidth: 1.1,
      shadow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedBrain,
                      color: accent,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weak Words',
                        style: AppTheme.titleMedium.copyWith(
                          color: cs.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.bodySmall.copyWith(
                          color: cs.onSurfaceVariant.withValues(alpha: 0.72),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                if (isLoading)
                  SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: accent,
                    ),
                  )
                else
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: HugeIcon(
                        icon: hasWeakWords
                            ? HugeIcons.strokeRoundedArrowRight01
                            : HugeIcons.strokeRoundedCheckmarkCircle02,
                        color: accent,
                        size: 24,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudyModesSection extends StatelessWidget {
  final VoidCallback onFlashcards;
  final VoidCallback onQuiz;
  final VoidCallback onListening;

  const _StudyModesSection({
    required this.onFlashcards,
    required this.onQuiz,
    required this.onListening,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HomeSectionHeader(title: 'Study Modes', label: '3 modes'),
        const SizedBox(height: 14),
        _FeaturedStudyModeCard(
          icon: HugeIcons.strokeRoundedLayers01,
          title: 'Flashcards',
          subtitle: 'Learn words with recall and absorb card modes',
          accent: cs.primary,
          onTap: onFlashcards,
        ),
        const SizedBox(height: 12),
        _FeaturedStudyModeCard(
          icon: HugeIcons.strokeRoundedPencilEdit01,
          title: 'Quiz',
          subtitle: 'Test meaning and reading',
          accent: cs.primary,
          onTap: onQuiz,
        ),
        const SizedBox(height: 12),
        _FeaturedStudyModeCard(
          icon: HugeIcons.strokeRoundedVolumeHigh,
          title: 'Listening',
          subtitle: 'Train your ear',
          accent: cs.primary,
          onTap: onListening,
        ),
      ],
    );
  }
}

class _FeaturedStudyModeCard extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _FeaturedStudyModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: accent,
      tintOpacity: 0.06,
      borderColor: cs.outlineVariant.withValues(alpha: 0.4),
      borderWidth: 1.1,
      shadow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: HugeIcon(icon: icon, color: accent, size: 32),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.titleMedium.copyWith(
                          color: cs.onSurface,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.bodySmall.copyWith(
                          color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  color: accent,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LibrarySection extends StatelessWidget {
  final VoidCallback onBookmarks;

  const _LibrarySection({required this.onBookmarks});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HomeSectionHeader(title: 'Library', label: 'Saved'),
        const SizedBox(height: 14),
        _LibraryActionCard(
          icon: HugeIcons.strokeRoundedBookmark01,
          title: 'Bookmarks',
          subtitle: 'Saved vocabulary for quick review',
          accent: cs.secondary,
          onTap: onBookmarks,
        ),
      ],
    );
  }
}

class _LibraryActionCard extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _LibraryActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: accent,
      tintOpacity: 0.06,
      borderColor: accent.withValues(alpha: 0.22),
      borderWidth: 1.1,
      shadow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: HugeIcon(icon: icon, color: accent, size: 29),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.titleMedium.copyWith(
                          color: cs.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.bodySmall.copyWith(
                          color: cs.onSurfaceVariant.withValues(alpha: 0.72),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  color: accent,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudyModeCard extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback? onTap;

  const _StudyModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final effectiveAccent = accent;

    return GlassContainer(
      borderRadius: BorderRadius.circular(24),
      tintColor: effectiveAccent,
      tintOpacity: 0.06,
      borderColor: cs.outlineVariant.withValues(alpha: 0.4),
      borderWidth: 1.1,
      shadow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: effectiveAccent.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Center(
                              child: HugeIcon(
                                icon: icon,
                                color: effectiveAccent,
                                size: 30,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(
                    color: cs.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 2,
                        softWrap: true,
                        style: AppTheme.bodySmall.copyWith(
                          color: cs.onSurfaceVariant.withValues(alpha: 0.72),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedArrowRight01,
                      color: effectiveAccent,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
