import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/routes/arguments/learning_mode_config_args.dart';
import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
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
const double _homeMaxContentWidth = 430;
const Color _homeInk = Color(0xFF050504);
const Color _homePanel = Color(0xFF11100D);
const Color _homePanelElevated = Color(0xFF191712);
const Color _homePanelSoft = Color(0xFF211F19);
const Color _homeBorder = Color(0xFF343025);
const Color _homeBorderStrong = Color(0xFF514934);
const Color _homeText = AppColors.textPrimaryInv;
const Color _homeTextSoft = Color(0xFFC9C0AE);
const Color _homeTextMuted = Color(0xFF877D6E);

final _continueStudySnapshotProvider =
    FutureProvider.autoDispose<_ContinueStudySnapshot?>((ref) async {
      ref.watch(blockProgressWatchProvider);
      final blockProgressBox = ref.read(blockProgressBoxProvider);
      final prefs = ref.read(appPreferencesBoxProvider);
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
  int _selectedTabIndex = 0;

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
    await Navigator.pushNamed(
      context,
      RouteNames.learningModeConfig,
      arguments: LearningModeConfigArgs(level: _selectedLevel, wordType: null),
    );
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
      backgroundColor: _homeInk,
      bottomNavigationBar: _HomeBottomNavigation(
        selectedIndex: _selectedTabIndex,
        onSelected: (index) => setState(() => _selectedTabIndex = index),
      ),
      body: IndexedStack(
        index: _selectedTabIndex,
        children: [
          _HomeTab(
            dailyStatsAsync: dailyStatsAsync,
            continueSnapshot: continueSnapshot.valueOrNull,
            onDailyGoalTap: () => unawaited(
              _showDailyGoalPicker(
                dailyStatsAsync.valueOrNull?.dailyGoalWords ??
                    AppConstants.defaultDailyGoalWords,
              ),
            ),
            onContinueStudy: continueSnapshot.valueOrNull == null
                ? null
                : () => unawaited(
                    _openContinueStudy(continueSnapshot.valueOrNull!),
                  ),
          ),
          _StudyTab(
            dueCountAsync: dueCountAsync,
            weakWordsCountAsync: weakWordsCountAsync,
            onDueReview: () => unawaited(_openDueReview()),
            onWeakWords: () => unawaited(_openWeakWords()),
            onFlashcards: () => unawaited(_openFlashcards()),
            onQuiz: () => unawaited(_openQuiz()),
            onListening: () => unawaited(_openListening()),
            onBookmarks: () => unawaited(_openBookmarks()),
          ),
          const _PlaceholderTab(
            title: 'Progress',
            subtitle: 'Progress dashboard is coming into focus.',
            icon: Icons.bar_chart_rounded,
          ),
          const _PlaceholderTab(
            title: 'Profile',
            subtitle: 'Profile settings will live here.',
            icon: Icons.person_rounded,
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final AsyncValue<DailyLearningStats> dailyStatsAsync;
  final _ContinueStudySnapshot? continueSnapshot;
  final VoidCallback onDailyGoalTap;
  final VoidCallback? onContinueStudy;

  const _HomeTab({
    required this.dailyStatsAsync,
    required this.continueSnapshot,
    required this.onDailyGoalTap,
    required this.onContinueStudy,
  });

  @override
  Widget build(BuildContext context) {
    final stats = dailyStatsAsync.valueOrNull;
    final studiedToday = stats?.studiedToday ?? 0;
    final dailyGoal =
        stats?.dailyGoalWords ?? AppConstants.defaultDailyGoalWords;
    final dueCount = stats?.dueReviewCount ?? 0;
    final trackedWords = stats?.trackedWords ?? 0;

    return _HomeAtmosphere(
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _homeMaxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _HomeTopBar(),
                  const SizedBox(height: 30),
                  _WelcomeHeader(
                    studiedToday: studiedToday,
                    dailyGoal: dailyGoal,
                    trackedWords: trackedWords,
                  ),
                  const SizedBox(height: 28),
                  _DailyGoalCard(
                    statsAsync: dailyStatsAsync,
                    onTap: onDailyGoalTap,
                  ),
                  const SizedBox(height: 16),
                  _TodayInsightRow(
                    dueCount: dueCount,
                    trackedWords: trackedWords,
                  ),
                  if (continueSnapshot != null && onContinueStudy != null) ...[
                    const SizedBox(height: 28),
                    const _HomeSectionHeader(
                      title: 'Resume',
                      subtitle: 'Pick up from your latest saved block.',
                    ),
                    const SizedBox(height: 14),
                    _ContinueStudyingCard(
                      snapshot: continueSnapshot!,
                      onTap: onContinueStudy!,
                    ),
                  ],
                  const SizedBox(height: 28),
                  const _HomeSectionHeader(
                    title: 'Proof of Progress',
                    subtitle: 'A calm system for compounding language memory.',
                  ),
                  const SizedBox(height: 14),
                  const StreakCardWidget(),
                  const SizedBox(height: 28),
                  _TrustSection(
                    studiedToday: studiedToday,
                    dailyGoal: dailyGoal,
                    trackedWords: trackedWords,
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

class _HomeAtmosphere extends StatelessWidget {
  final Widget child;

  const _HomeAtmosphere({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF080705),
                  Color(0xFF11100D),
                  Color(0xFF050504),
                ],
                stops: [0, 0.44, 1],
              ),
            ),
          ),
        ),
        Positioned(
          top: -130,
          right: -110,
          child: _AmbientGlow(
            size: 320,
            color: AppColors.greenLight.withValues(alpha: 0.22),
          ),
        ),
        Positioned(
          top: 260,
          left: -190,
          child: _AmbientGlow(
            size: 360,
            color: AppColors.amber.withValues(alpha: 0.11),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  final double size;
  final Color color;

  const _AmbientGlow({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 72, sigmaY: 72),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: _homePanel.withValues(alpha: 0.66),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.surfaceWhite.withValues(alpha: 0.08),
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.greenLight,
                      AppColors.green.withValues(alpha: 0.78),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.greenLight.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: _homeText,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'MyanNihongo',
                style: AppTextStyles.titleMedium.copyWith(
                  color: _homeText,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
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

class _PremiumPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;

  const _PremiumPanel({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? _homePanel.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: AppColors.surfaceWhite.withValues(alpha: 0.08),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
          BoxShadow(
            color: AppColors.surfaceWhite.withValues(alpha: 0.03),
            blurRadius: 0,
            spreadRadius: 1,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  final int studiedToday;
  final int dailyGoal;
  final int trackedWords;

  const _WelcomeHeader({
    required this.studiedToday,
    required this.dailyGoal,
    required this.trackedWords,
  });

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final progress = dailyGoal <= 0
        ? 0.0
        : (studiedToday / dailyGoal).clamp(0.0, 1.0);

    return _PremiumPanel(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      radius: 30,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _TimeBasedGreetingBadge(hour: hour),
              const Spacer(),
              const _SignalDots(),
            ],
          ),
          const SizedBox(height: 30),
          Text(
            'Learn Japanese,\none clear step a day.',
            style: AppTextStyles.headingLarge.copyWith(
              color: _homeText,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Short daily practice for words, listening, and review.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: _homeTextSoft,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 28),
          _HeroVisual(
            studiedToday: studiedToday,
            dailyGoal: dailyGoal,
            progress: progress,
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _HeaderMetric(
                  label: 'Today',
                  value: '$studiedToday/$dailyGoal',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeaderMetric(
                  label: 'Tracked',
                  value: trackedWords.toString(),
                ),
              ),
            ],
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
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.greenLight.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.greenLight.withValues(alpha: 0.18),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wb_sunny_outlined, color: AppColors.amber, size: 16),
          const SizedBox(width: 7),
          Text(
            _greeting,
            style: AppTextStyles.bodyMedium.copyWith(
              color: _homeTextSoft,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignalDots extends StatelessWidget {
  const _SignalDots();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final color in [
          AppColors.greenLight,
          AppColors.amber,
          _homeBorderStrong,
        ]) ...[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          if (color != _homeBorderStrong) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _HeroVisual extends StatelessWidget {
  final int studiedToday;
  final int dailyGoal;
  final double progress;

  const _HeroVisual({
    required this.studiedToday,
    required this.dailyGoal,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 224,
      decoration: BoxDecoration(
        color: _homeInk,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _homeBorder, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: AppColors.greenLight.withValues(alpha: 0.10),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.greenLight.withValues(alpha: 0.12),
                    _homePanel.withValues(alpha: 0.14),
                    AppColors.amber.withValues(alpha: 0.08),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 22,
            top: 22,
            bottom: 22,
            child: _WordStack(progress: progress),
          ),
          Positioned(
            right: 18,
            top: 20,
            bottom: 20,
            child: SizedBox(
              width: 116,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _MiniStat(label: 'Retention', value: '92%'),
                  const SizedBox(height: 10),
                  _MiniStat(
                    label: 'Daily Goal',
                    value: '$studiedToday/$dailyGoal',
                  ),
                  const Spacer(),
                  Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.greenLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: _homeText,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WordStack extends StatelessWidget {
  final double progress;

  const _WordStack({required this.progress});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Stack(
        children: [
          Positioned(
            left: 24,
            top: 18,
            child: Transform.rotate(
              angle: -0.10,
              child: const _StudyCardPreview(
                width: 128,
                height: 128,
                opacity: 0.52,
                label: '読む',
                sublabel: 'read',
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: Transform.rotate(
              angle: 0.05,
              child: _StudyCardPreview(
                width: 142,
                height: 148,
                opacity: 1,
                label: '学ぶ',
                sublabel: '${(progress * 100).round()}% today',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudyCardPreview extends StatelessWidget {
  final double width;
  final double height;
  final double opacity;
  final String label;
  final String sublabel;

  const _StudyCardPreview({
    required this.width,
    required this.height,
    required this.opacity,
    required this.label,
    required this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _homePanelElevated,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.surfaceWhite.withValues(alpha: 0.10),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 28,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTextStyles.kanjiDisplay.copyWith(
                color: _homeText,
                fontSize: 44,
                fontWeight: FontWeight.w400,
                height: 1,
              ),
            ),
            const Spacer(),
            Text(
              sublabel,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.greenLight,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _homePanel.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _homeBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleMedium.copyWith(
              color: _homeText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: _homeTextMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _HomeSectionHeader({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.titleMedium.copyWith(
            color: _homeText,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            height: 1.08,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 7),
          Text(
            subtitle!,
            style: AppTextStyles.bodySmall.copyWith(
              color: _homeTextMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.28,
            ),
          ),
        ],
      ],
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _homePanelSoft.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _homeBorder, width: 0.8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: _homeTextMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleMedium.copyWith(
              color: _homeText,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ],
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
    final remaining = dailyGoal - studiedToday > 0
        ? dailyGoal - studiedToday
        : 0;
    final subtitle = isLoading
        ? 'Checking today\'s progress...'
        : hasMetGoal
        ? 'Nice work. You reached today\'s target.'
        : '$remaining more ${remaining == 1 ? 'word' : 'words'} to reach today\'s goal';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            color: _homePanelElevated.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _homeBorder, width: 0.8),
            boxShadow: _homeSoftShadow,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const _IconTile(
                    icon: Icons.track_changes_rounded,
                    color: AppColors.greenLight,
                    background: AppColors.greenDarkBg,
                    size: 42,
                    iconSize: 20,
                    radius: 14,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasMetGoal ? 'Daily Goal Complete' : 'Daily Goal',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: _homeText,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: _homeTextMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.greenLight.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.greenLight.withValues(alpha: 0.20),
                        width: 0.8,
                      ),
                    ),
                    child: RichText(
                      text: TextSpan(
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.greenLight,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                        children: [
                          TextSpan(text: studiedToday.toString()),
                          TextSpan(
                            text: '/$dailyGoal',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.greenLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: dailyGoal <= 0
                      ? 0.0
                      : (studiedToday / dailyGoal).clamp(0.0, 1.0),
                  minHeight: 8,
                  color: AppColors.greenLight,
                  backgroundColor: _homePanelSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayInsightRow extends StatelessWidget {
  final int dueCount;
  final int trackedWords;

  const _TodayInsightRow({required this.dueCount, required this.trackedWords});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _InsightTile(
            icon: Icons.schedule_rounded,
            label: 'Review due',
            value: dueCount.toString(),
            accentColor: AppColors.orange,
            accentBackground: AppColors.orangeTint,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _InsightTile(
            icon: Icons.auto_stories_rounded,
            label: 'Saved words',
            value: trackedWords.toString(),
            accentColor: AppColors.green,
            accentBackground: AppColors.greenTint,
          ),
        ),
      ],
    );
  }
}

class _InsightTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color accentBackground;

  const _InsightTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.accentBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 108,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _homePanel.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _homeBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.18),
                width: 0.8,
              ),
            ),
            child: Icon(icon, color: accentColor, size: 18),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleMedium.copyWith(
              color: _homeText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: _homeTextMuted,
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

class _TrustSection extends StatelessWidget {
  final int studiedToday;
  final int dailyGoal;
  final int trackedWords;

  const _TrustSection({
    required this.studiedToday,
    required this.dailyGoal,
    required this.trackedWords,
  });

  @override
  Widget build(BuildContext context) {
    return _PremiumPanel(
      padding: const EdgeInsets.all(16),
      radius: 24,
      color: _homePanel.withValues(alpha: 0.72),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _TrustMetric(
                  label: 'Daily cadence',
                  value: '$studiedToday/$dailyGoal',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TrustMetric(
                  label: 'Vocabulary bank',
                  value: trackedWords.toString(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _homePanelSoft.withValues(alpha: 0.56),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _homeBorder, width: 0.8),
            ),
            child: Text(
              'Trusted by your future self: spaced review, focused sessions, and a vocabulary library that compounds quietly.',
              style: AppTextStyles.bodySmall.copyWith(
                color: _homeTextSoft,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.36,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustMetric extends StatelessWidget {
  final String label;
  final String value;

  const _TrustMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _homeInk.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _homeBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headingLarge.copyWith(
              color: _homeText,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: _homeTextMuted,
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
    final endWord = data.startIndex + safeTotal;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 17, 16, 17),
          decoration: BoxDecoration(
            color: _homePanelElevated,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _homeBorder, width: 0.8),
            boxShadow: _homeElevatedShadow,
          ),
          child: Row(
            children: [
              const _IconTile(
                icon: Icons.grid_view_rounded,
                color: AppColors.greenLight,
                background: AppColors.greenDarkBg,
                size: 42,
                iconSize: 20,
                radius: 14,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CONTINUE STUDYING',
                      style: AppTextStyles.eyebrow.copyWith(
                        color: AppColors.greenLight,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Words ${data.startIndex + 1}-$endWord · ${data.completedWords}/$safeTotal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headingLarge.copyWith(
                        color: _homeText,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${data.level} · Recall Mode',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _homeTextMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.greenLight,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.greenLight.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: _homeText,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudyTab extends StatelessWidget {
  final AsyncValue<int> dueCountAsync;
  final AsyncValue<int> weakWordsCountAsync;
  final VoidCallback onDueReview;
  final VoidCallback onWeakWords;
  final VoidCallback onFlashcards;
  final VoidCallback onQuiz;
  final VoidCallback onListening;
  final VoidCallback onBookmarks;

  const _StudyTab({
    required this.dueCountAsync,
    required this.weakWordsCountAsync,
    required this.onDueReview,
    required this.onWeakWords,
    required this.onFlashcards,
    required this.onQuiz,
    required this.onListening,
    required this.onBookmarks,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dueCount = dueCountAsync.valueOrNull ?? 0;
    final weakCount = weakWordsCountAsync.valueOrNull ?? 0;

    return _HomeAtmosphere(
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 112),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _homeMaxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose your mode',
                    style: AppTextStyles.headingLarge.copyWith(
                      color: _homeText,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                      height: 1.04,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Move between review, recall, testing, and listening with a focused study surface.',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: _homeTextSoft,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                      height: 1.38,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const _HomeSectionHeader(
                    title: 'Review Queue',
                    subtitle: 'High-signal work first.',
                  ),
                  const SizedBox(height: 14),
                  _GroupedCard(
                    children: [
                      _StudyCountRow(
                        icon: Icons.schedule_rounded,
                        accentColor: AppColors.orange,
                        title: 'Review Due Words',
                        subtitle: 'Scheduled for today',
                        count: dueCount,
                        onTap: onDueReview,
                      ),
                      _StudyCountRow(
                        icon: Icons.local_fire_department_outlined,
                        accentColor: AppColors.red,
                        title: 'Weak Words',
                        subtitle: 'Needs more practice',
                        count: weakCount,
                        onTap: onWeakWords,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const _HomeSectionHeader(
                    title: 'Study Modes',
                    subtitle: 'Elegant tools for different kinds of memory.',
                  ),
                  const SizedBox(height: 14),
                  _GroupedCard(
                    children: [
                      _StudyNavRow(
                        icon: Icons.style_outlined,
                        title: 'Flashcards',
                        subtitle: 'Recall and absorb modes',
                        onTap: onFlashcards,
                      ),
                      _StudyNavRow(
                        icon: Icons.quiz_outlined,
                        title: 'Quiz',
                        subtitle: 'Test meaning and reading',
                        onTap: onQuiz,
                      ),
                      _StudyNavRow(
                        icon: Icons.hearing_outlined,
                        title: 'Listening',
                        subtitle: 'Train your ear',
                        onTap: onListening,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const _HomeSectionHeader(
                    title: 'Library',
                    subtitle: 'Saved material stays close.',
                  ),
                  const SizedBox(height: 14),
                  _GroupedCard(
                    children: [
                      _StudyNavRow(
                        icon: Icons.bookmark_border_rounded,
                        title: 'Bookmarks',
                        subtitle: 'Saved vocabulary',
                        onTap: onBookmarks,
                        iconColor: cs.greenLight,
                        backgroundColor: cs.greenDarkBg,
                      ),
                    ],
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

class _GroupedCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _homePanel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _homeBorder, width: 0.8),
        boxShadow: _homeSoftShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0)
                Divider(
                  color: AppColors.surfaceWhite.withValues(alpha: 0.06),
                  height: 1,
                ),
              children[index],
            ],
          ],
        ),
      ),
    );
  }
}

class _StudyCountRow extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;

  const _StudyCountRow({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 78,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _IconTile(
              icon: icon,
              color: accentColor,
              background: accentColor.withValues(alpha: 0.12),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: _homeText,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _homeTextMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 34,
              child: Container(
                constraints: const BoxConstraints(minWidth: 48),
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.18),
                    width: 0.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$count',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: accentColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Icon(
              Icons.chevron_right_rounded,
              color: _homeTextMuted,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

class _StudyNavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? backgroundColor;

  const _StudyNavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _IconTile(
              icon: icon,
              color: iconColor ?? cs.fixedWhite,
              background: backgroundColor ?? _homePanelSoft,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: _homeText,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _homeTextMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _homeTextMuted,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _PlaceholderTab({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return _HomeAtmosphere(
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: _PremiumPanel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: AppColors.greenLight, size: 48),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    style: AppTextStyles.headingLarge.copyWith(
                      color: _homeText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: _homeTextMuted,
                    ),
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

class _IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double iconSize;
  final double radius;

  const _IconTile({
    required this.icon,
    required this.color,
    required this.background,
    this.size = 42,
    this.iconSize = 21,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: color.withValues(alpha: 0.18), width: 0.8),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

class _HomeBottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _HomeBottomNavigation({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: _homeInk),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 84,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            child: Center(
              child: Container(
                height: 70,
                constraints: const BoxConstraints(
                  maxWidth: _homeMaxContentWidth,
                ),
                decoration: BoxDecoration(
                  color: _homePanel.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: AppColors.surfaceWhite.withValues(alpha: 0.08),
                    width: 0.8,
                  ),
                  boxShadow: _homeNavShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Row(
                    children: [
                      _BottomNavItem(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: 'Home',
                        isActive: selectedIndex == 0,
                        onTap: () => onSelected(0),
                      ),
                      _BottomNavItem(
                        icon: Icons.menu_book_outlined,
                        activeIcon: Icons.menu_book_rounded,
                        label: 'Study',
                        isActive: selectedIndex == 1,
                        onTap: () => onSelected(1),
                      ),
                      _BottomNavItem(
                        icon: Icons.bar_chart_outlined,
                        activeIcon: Icons.bar_chart_rounded,
                        label: 'Progress',
                        isActive: selectedIndex == 2,
                        onTap: () => onSelected(2),
                      ),
                      _BottomNavItem(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profile',
                        isActive: selectedIndex == 3,
                        onTap: () => onSelected(3),
                      ),
                    ],
                  ),
                ),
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
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.greenLight : _homeTextMuted;
    final Widget iconContent = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 42,
      height: 32,
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.greenLight.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: isActive
            ? Border.all(
                color: AppColors.greenLight.withValues(alpha: 0.18),
                width: 0.8,
              )
            : null,
      ),
      child: Icon(isActive ? activeIcon : icon, color: color, size: 22),
    );

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 40, child: Center(child: iconContent)),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: color,
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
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

List<BoxShadow> get _homeSoftShadow => [
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.30),
    blurRadius: 28,
    offset: const Offset(0, 16),
  ),
];

List<BoxShadow> get _homeElevatedShadow => [
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.38),
    blurRadius: 34,
    offset: const Offset(0, 18),
  ),
];

List<BoxShadow> get _homeNavShadow => [
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.44),
    blurRadius: 30,
    offset: const Offset(0, 16),
  ),
];
