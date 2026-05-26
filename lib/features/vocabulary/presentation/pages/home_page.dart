import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/block_progress_model.dart';
import '../../data/providers/learning_stats_provider.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../data/providers/weak_words_provider.dart';
import '../widgets/streak_card_widget.dart';

const int _homeDefaultBatchSize = 20;
const String _homeDefaultLevel = 'N5';

const Color _homeBackground = Color(0xFFEFF4FC);
const Color _homeSurface = Color(0xFFFFFFFF);
const Color _homePrimary = Color(0xFF121A7D);
const Color _homeBlue = Color(0xFF3357D6);
const Color _homeMuted = Color(0xFF6272B3);
const Color _homeDivider = Color(0xFFE5EAF7);
const double _homeMaxContentWidth = 430;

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
      backgroundColor: _homeBackground,
      bottomNavigationBar: const _HomeBottomNavigation(),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, _) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 104),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: _homeMaxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _WelcomeHeader(),
                      const SizedBox(height: 18),
                      const StreakCardWidget(),
                      const SizedBox(height: 16),
                      const _HomeSectionHeader(title: 'Today'),
                      const SizedBox(height: 10),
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
                      const _HomeSectionHeader(title: 'Review'),
                      const SizedBox(height: 10),
                      _DueReviewCard(
                        dueCountAsync: dueCountAsync,
                        onTap: () => unawaited(_openDueReview()),
                      ),
                      const SizedBox(height: 12),
                      _WeakWordsCard(
                        weakCountAsync: weakWordsCountAsync,
                        onTap: () => unawaited(_openWeakWords()),
                      ),
                      const SizedBox(height: 22),
                      _StudyModesSection(
                        onFlashcards: () => unawaited(_openFlashcards()),
                        onQuiz: () => unawaited(_openQuiz()),
                        onListening: () => unawaited(_openListening()),
                      ),
                      const SizedBox(height: 22),
                      _LibrarySection(
                        onBookmarks: () => unawaited(_openBookmarks()),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader();

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _homeSurface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _softShadow,
                ),
                alignment: Alignment.center,
                child: const Text('👋', style: TextStyle(fontSize: 22)),
              ),
              _TimeBasedGreetingBadge(hour: hour),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Welcome back! 🎯',
            style: AppTheme.titleLarge.copyWith(
              color: _homePrimary,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ready to continue your Japanese journey',
            style: AppTheme.bodyMedium.copyWith(
              color: _homeMuted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      decoration: BoxDecoration(
        color: _homeSurface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: _softShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFF2C9BFF),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _greeting,
            style: AppTheme.bodySmall.copyWith(
              color: _homePrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSectionHeader extends StatelessWidget {
  final String title;

  const _HomeSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTheme.titleMedium.copyWith(
        color: _homePrimary,
        fontSize: 19,
        fontWeight: FontWeight.w900,
        height: 1.1,
      ),
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  final AsyncValue<DailyLearningStats> statsAsync;
  final VoidCallback onTap;

  const _DailyGoalCard({required this.statsAsync, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final stats = statsAsync.valueOrNull;
    final isLoading = statsAsync.isLoading && stats == null;
    final studiedToday = stats?.studiedToday ?? 0;
    final dailyGoal =
        stats?.dailyGoalWords ?? AppConstants.defaultDailyGoalWords;
    final hasMetGoal = stats?.hasMetGoal ?? false;
    final dueCount = stats?.dueReviewCount ?? 0;
    final trackedWords = stats?.trackedWords ?? 0;
    final remaining = dailyGoal - studiedToday > 0
        ? dailyGoal - studiedToday
        : 0;
    final subtitle = isLoading
        ? 'Checking today\'s progress...'
        : hasMetGoal
        ? 'Nice work. You reached today\'s target.'
        : '$remaining more ${remaining == 1 ? 'word' : 'words'} to reach today\'s goal';

    return _FlatCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const _IconTile(
                icon: Icons.track_changes_rounded,
                color: _homeBlue,
                background: Color(0xFFE9EEFF),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasMetGoal ? 'Daily Goal Complete' : 'Daily Goal',
                      style: AppTheme.titleMedium.copyWith(
                        color: _homePrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodySmall.copyWith(
                        color: _homeMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RichText(
                text: TextSpan(
                  style: AppTheme.titleMedium.copyWith(
                    color: _homePrimary,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                  children: [
                    TextSpan(text: studiedToday.toString()),
                    TextSpan(
                      text: '/$dailyGoal',
                      style: AppTheme.bodySmall.copyWith(
                        color: _homeMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DailyGoalMetric(
                  label: 'Today',
                  value: studiedToday.toString(),
                  color: _homePrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DailyGoalMetric(
                  label: 'Due',
                  value: dueCount.toString(),
                  color: const Color(0xFFFF9800),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DailyGoalMetric(
                  label: 'Tracked',
                  value: trackedWords.toString(),
                  color: _homePrimary,
                ),
              ),
            ],
          ),
        ],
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
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.titleMedium.copyWith(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.bodySmall.copyWith(
              color: _homeMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              height: 1,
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
    final data = snapshot;
    final safeTotal = data.totalWords <= 0
        ? _homeDefaultBatchSize
        : data.totalWords;
    final modeName =
        CardStyle.fromCode(data.learningMode)?.displayName ?? 'Recall Mode';

    return _FlatCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const _IconTile(
            icon: Icons.space_dashboard_outlined,
            color: _homeBlue,
            background: Color(0xFFE9EEFF),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONTINUE STUDYING',
                  style: AppTheme.bodySmall.copyWith(
                    color: _homeBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Set ${data.blockNumber} · ${data.completedWords}/$safeTotal words · ${data.level}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(
                    color: _homePrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  modeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: _homeMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: _homePrimary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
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
    final dueCount = dueCountAsync.valueOrNull ?? 0;
    final isLoading = dueCountAsync.isLoading;
    final hasDueWords = dueCount > 0;
    final subtitle = isLoading
        ? 'Checking due words...'
        : hasDueWords
        ? '$dueCount ${dueCount == 1 ? 'word' : 'words'} ready for review'
        : 'All caught up for now';

    return _ActionListCard(
      icon: Icons.grid_view_rounded,
      title: hasDueWords ? 'Review Due Words' : 'Review Queue',
      subtitle: subtitle,
      color: const Color(0xFFFF6A00),
      background: const Color(0xFFFFF3E4),
      iconBackground: const Color(0xFFFFDDA9),
      onTap: onTap,
      isLoading: isLoading,
    );
  }
}

class _WeakWordsCard extends StatelessWidget {
  final AsyncValue<int> weakCountAsync;
  final VoidCallback onTap;

  const _WeakWordsCard({required this.weakCountAsync, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final weakCount = weakCountAsync.valueOrNull ?? 0;
    final isLoading = weakCountAsync.isLoading;
    final hasWeakWords = weakCount > 0;
    final subtitle = isLoading
        ? 'Checking mistake history...'
        : hasWeakWords
        ? '$weakCount ${weakCount == 1 ? 'word' : 'words'} need attention'
        : 'No repeated mistakes yet';

    return _ActionListCard(
      icon: Icons.delete_outline_rounded,
      title: 'Weak Words',
      subtitle: subtitle,
      color: const Color(0xFFD92735),
      background: const Color(0xFFFFECEF),
      iconBackground: const Color(0xFFFFD3D8),
      onTap: onTap,
      isLoading: isLoading,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HomeSectionHeader(title: 'Study Modes'),
        const SizedBox(height: 10),
        _StudyModeRow(
          icon: Icons.desktop_windows_outlined,
          title: 'Flashcards',
          subtitle: 'Learn with recall and absorb modes',
          onTap: onFlashcards,
        ),
        const SizedBox(height: 10),
        _StudyModeRow(
          icon: Icons.edit_square,
          title: 'Quiz',
          subtitle: 'Test meaning and reading',
          onTap: onQuiz,
        ),
        const SizedBox(height: 10),
        _StudyModeRow(
          icon: Icons.volume_up_outlined,
          title: 'Listening',
          subtitle: 'Train your ear',
          onTap: onListening,
        ),
      ],
    );
  }
}

class _LibrarySection extends StatelessWidget {
  final VoidCallback onBookmarks;

  const _LibrarySection({required this.onBookmarks});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HomeSectionHeader(title: 'Library'),
        const SizedBox(height: 10),
        _StudyModeRow(
          icon: Icons.bookmark_outline_rounded,
          title: 'Bookmarks',
          subtitle: 'Saved vocabulary for quick review',
          onTap: onBookmarks,
        ),
      ],
    );
  }
}

class _ActionListCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color background;
  final Color iconBackground;
  final VoidCallback onTap;
  final bool isLoading;

  const _ActionListCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.background,
    required this.iconBackground,
    required this.onTap,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return _FlatCard(
      color: background,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _IconTile(icon: icon, color: color, background: iconBackground),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: const Color(0xFF8E8E98),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (isLoading)
            SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            )
          else
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.chevron_right_rounded, color: color, size: 23),
            ),
        ],
      ),
    );
  }
}

class _StudyModeRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _StudyModeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _FlatCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          _IconTile(
            icon: icon,
            color: _homeBlue,
            background: const Color(0xFFE9EEFF),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.titleMedium.copyWith(
                    color: _homePrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    color: _homeMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.chevron_right_rounded, color: _homeBlue, size: 23),
        ],
      ),
    );
  }
}

class _FlatCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;

  const _FlatCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = _homeSurface,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: _softShadow,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;

  const _IconTile({
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}

class _HomeBottomNavigation extends StatelessWidget {
  const _HomeBottomNavigation();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _homeSurface,
        border: Border(top: BorderSide(color: _homeDivider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _homeMaxContentWidth),
              child: const Row(
                children: [
                  _BottomNavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Home',
                    isActive: true,
                  ),
                  _BottomNavItem(
                    icon: Icons.menu_book_outlined,
                    activeIcon: Icons.menu_book_rounded,
                    label: 'Study',
                  ),
                  _BottomNavItem(
                    icon: Icons.monitor_heart_outlined,
                    activeIcon: Icons.monitor_heart_rounded,
                    label: 'Progress',
                  ),
                  _BottomNavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profile',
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

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;

  const _BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? _homePrimary : _homeMuted;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: InkWell(
          onTap: () {},
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(isActive ? activeIcon : icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.bodySmall.copyWith(
                  color: color,
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<BoxShadow> get _softShadow => [
  BoxShadow(
    color: const Color(0xFF7283B1).withValues(alpha: 0.08),
    blurRadius: 14,
    offset: const Offset(0, 6),
  ),
];
