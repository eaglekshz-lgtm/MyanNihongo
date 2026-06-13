import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/routes/arguments/learning_mode_config_args.dart';
import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/providers/app_theme_provider.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../data/models/block_progress_model.dart';
import '../../data/providers/learning_stats_provider.dart';
import '../../data/providers/srs_progress_provider.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../data/providers/weak_words_provider.dart';
import '../../domain/services/vocabulary_study_flow.dart';
import '../widgets/streak_card_widget.dart';

const int _homeDefaultBatchSize = 20;
const String _homeDefaultLevel = 'N5';
const double _homeMaxContentWidth = 430;

Color _homeInkFor(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceContainerLowest;

Color _homePanelFor(BuildContext context) =>
    Theme.of(context).colorScheme.surface;

Color _homePanelElevatedFor(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceContainerHigh;

Color _homePanelSoftFor(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceContainerLow;

Color _homeBorderFor(BuildContext context) =>
    Theme.of(context).colorScheme.outlineVariant;

Color _homeTextFor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface;

Color _homeTextSoftFor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurfaceVariant;

Color _homeTextMutedFor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.72);

Color _homeCountBadgeBackground(BuildContext context, Color accent) {
  final colorScheme = Theme.of(context).colorScheme;
  return Color.alphaBlend(
    accent.withValues(
      alpha: colorScheme.brightness == Brightness.dark ? 0.18 : 0.07,
    ),
    colorScheme.brightness == Brightness.dark
        ? _homePanelSoftFor(context)
        : colorScheme.surfaceContainerHigh,
  );
}

Color _homeCountBadgeText(BuildContext context, Color accent) {
  return Theme.of(context).colorScheme.brightness == Brightness.dark
      ? _homeTextFor(context)
      : accent;
}

Color _studyIconBackgroundFor(BuildContext context, Color accent) {
  final colorScheme = Theme.of(context).colorScheme;
  if (colorScheme.brightness == Brightness.dark) {
    return colorScheme.inverseSurface;
  }

  return Color.alphaBlend(
    accent.withValues(alpha: 0.06),
    colorScheme.surfaceContainerHigh,
  );
}

bool _usesCupertinoBottomNavigation(BuildContext context) {
  return Theme.of(context).platform == TargetPlatform.iOS;
}

const List<_HomeDestination> _homeDestinations = [
  _HomeDestination(
    icon: HugeIcons.strokeRoundedHome01,
    activeIcon: HugeIcons.strokeRoundedHome01,
    label: 'Home',
  ),
  _HomeDestination(
    icon: HugeIcons.strokeRoundedBookOpen01,
    activeIcon: HugeIcons.strokeRoundedBookOpen01,
    label: 'Study',
  ),
  _HomeDestination(
    icon: HugeIcons.strokeRoundedChartBarLine,
    activeIcon: HugeIcons.strokeRoundedChartBarLine,
    label: 'Progress',
  ),
  _HomeDestination(
    icon: HugeIcons.strokeRoundedUser,
    activeIcon: HugeIcons.strokeRoundedUser,
    label: 'Profile',
  ),
];

class _HomeDestination {
  final List<List<dynamic>> icon;
  final List<List<dynamic>> activeIcon;
  final String label;

  const _HomeDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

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
        studyFlow: VocabularyStudyFlow.fromBlockId(latestProgress.blockId),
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
  final String studyFlow;
  final String learningMode;
  final int startIndex;
  final int batchSize;
  final int blockNumber;
  final int completedWords;
  final int totalWords;

  const _ContinueStudySnapshot({
    required this.level,
    required this.wordType,
    required this.studyFlow,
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
  bool _isSidebarCollapsed = false;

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
      prefs.put(PreferenceKeys.lastStudyFlow, snapshot.studyFlow),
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
        studyFlow: snapshot.studyFlow,
        startIndex: snapshot.startIndex,
        batchSize: snapshot.batchSize,
      ),
    );
    _refreshHomeProgress();
  }

  Future<void> _openReviewCards() async {
    await Navigator.pushNamed(
      context,
      RouteNames.learningModeConfig,
      arguments: LearningModeConfigArgs(
        level: _selectedLevel,
        wordType: null,
        studyFlow: VocabularyStudyFlow.review,
      ),
    );
    _refreshHomeProgress();
  }

  Future<void> _openCards() async {
    await Navigator.pushNamed(
      context,
      RouteNames.learningModeConfig,
      arguments: LearningModeConfigArgs(
        level: _selectedLevel,
        wordType: null,
        studyFlow: VocabularyStudyFlow.cards,
      ),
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
    final themeMode = ref.watch(appThemeModeProvider);
    final title = switch (_selectedTabIndex) {
      0 => 'MyanNihongo',
      1 => 'Study',
      2 => 'Progress',
      _ => 'Profile',
    };
    final tabs = [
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
            : () =>
                  unawaited(_openContinueStudy(continueSnapshot.valueOrNull!)),
      ),
      _StudyTab(
        dueCountAsync: dueCountAsync,
        weakWordsCountAsync: weakWordsCountAsync,
        onDueReview: () => unawaited(_openDueReview()),
        onWeakWords: () => unawaited(_openWeakWords()),
        onReviewCards: () => unawaited(_openReviewCards()),
        onCards: () => unawaited(_openCards()),
        onQuiz: () => unawaited(_openQuiz()),
        onListening: () => unawaited(_openListening()),
        onBookmarks: () => unawaited(_openBookmarks()),
      ),
      const _PlaceholderTab(
        title: 'Progress',
        subtitle: 'Progress dashboard is coming into focus.',
        icon: Icons.bar_chart_rounded,
      ),
      const _ProfileTab(),
    ];
    final tabBody = IndexedStack(index: _selectedTabIndex, children: tabs);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 860) {
          return _HomeDesktopShell(
            title: title,
            selectedIndex: _selectedTabIndex,
            isSidebarCollapsed: _isSidebarCollapsed,
            onSidebarToggle: () =>
                setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
            onSelected: (index) => setState(() => _selectedTabIndex = index),
            onRefresh: _selectedTabIndex == 0 ? _refreshHomeProgress : null,
            child: tabBody,
          );
        }

        return Scaffold(
          backgroundColor: _homeInkFor(context),
          extendBody: _usesCupertinoBottomNavigation(context),
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: const SizedBox.shrink(),
            leadingWidth: 0,
            title: Text(title),
            actions: [
              IconButton(
                icon: Icon(
                  themeMode == AppThemeMode.dark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
                tooltip: themeMode == AppThemeMode.dark
                    ? 'Switch to light theme'
                    : 'Switch to dark theme',
                onPressed: () {
                  ref
                      .read(appThemeModeProvider.notifier)
                      .setThemeMode(
                        themeMode == AppThemeMode.dark
                            ? AppThemeMode.light
                            : AppThemeMode.dark,
                      );
                },
              ),
            ],
          ),
          bottomNavigationBar: _HomeBottomNavigation(
            selectedIndex: _selectedTabIndex,
            onSelected: (index) => setState(() => _selectedTabIndex = index),
          ),
          body: tabBody,
        );
      },
    );
  }
}

class _HomeDesktopShell extends StatelessWidget {
  final String title;
  final int selectedIndex;
  final bool isSidebarCollapsed;
  final VoidCallback onSidebarToggle;
  final ValueChanged<int> onSelected;
  final VoidCallback? onRefresh;
  final Widget child;

  const _HomeDesktopShell({
    required this.title,
    required this.selectedIndex,
    required this.isSidebarCollapsed,
    required this.onSidebarToggle,
    required this.onSelected,
    required this.child,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _homeInkFor(context),
      body: Row(
        children: [
          _HomeSidebar(
            selectedIndex: selectedIndex,
            isCollapsed: isSidebarCollapsed,
            onToggle: onSidebarToggle,
            onSelected: onSelected,
          ),
          Container(width: 1, color: _homeBorderFor(context)),
          Expanded(
            child: Column(
              children: [
                _HomeTopBar(title: title, onRefresh: onRefresh),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSidebar extends StatelessWidget {
  final int selectedIndex;
  final bool isCollapsed;
  final VoidCallback onToggle;
  final ValueChanged<int> onSelected;

  const _HomeSidebar({
    required this.selectedIndex,
    required this.isCollapsed,
    required this.onToggle,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: isCollapsed ? 82 : 252,
      color: _homePanelSoftFor(context),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WorkspaceSwitcher(isCollapsed: isCollapsed, onToggle: onToggle),
              const SizedBox(height: 18),
              for (var index = 0; index < _homeDestinations.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _SidebarNavItem(
                    destination: _homeDestinations[index],
                    isCollapsed: isCollapsed,
                    isActive: selectedIndex == index,
                    onTap: () => onSelected(index),
                  ),
                ),
              const Spacer(),
              _SidebarFootnote(isCollapsed: isCollapsed),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceSwitcher extends StatelessWidget {
  final bool isCollapsed;
  final VoidCallback onToggle;

  const _WorkspaceSwitcher({required this.isCollapsed, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: _homePanelFor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _homeBorderFor(context), width: 0.8),
      ),
      child: Row(
        children: [
          const BrandMark(size: 30, showMonogram: true, borderRadius: 8),
          if (!isCollapsed) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'MyanNihongo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleMedium.copyWith(
                  color: _homeTextFor(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          ],
          IconButton(
            onPressed: onToggle,
            tooltip: isCollapsed ? 'Expand sidebar' : 'Collapse sidebar',
            icon: Icon(
              isCollapsed
                  ? Icons.keyboard_double_arrow_right_rounded
                  : Icons.keyboard_double_arrow_left_rounded,
              color: _homeTextMutedFor(context),
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final _HomeDestination destination;
  final bool isCollapsed;
  final bool isActive;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.destination,
    required this.isCollapsed,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isActive ? colorScheme.primary : _homeTextMutedFor(context);
    final item = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      height: 42,
      padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 0 : 12),
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.primaryContainer
            : Theme.of(context).colorScheme.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive
              ? colorScheme.primary.withValues(alpha: 0.24)
              : Theme.of(context).colorScheme.transparent,
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisAlignment: isCollapsed
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          HugeIcon(
            icon: isActive ? destination.activeIcon : destination.icon,
            color: color,
            size: 20,
          ),
          if (!isCollapsed) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: color,
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  height: 1,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return Tooltip(
      message: isCollapsed ? destination.label : '',
      child: Material(
        color: Theme.of(context).colorScheme.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: item,
        ),
      ),
    );
  }
}

class _SidebarFootnote extends StatelessWidget {
  final bool isCollapsed;

  const _SidebarFootnote({required this.isCollapsed});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _homePanelFor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _homeBorderFor(context), width: 0.8),
      ),
      child: isCollapsed
          ? Icon(
              Icons.auto_stories_rounded,
              color: _homeTextMutedFor(context),
              size: 20,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Workspace',
                  style: AppTextStyles.eyebrow.copyWith(
                    color: _homeTextMutedFor(context),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Focused Japanese practice',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: _homeTextSoftFor(context),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                  ),
                ),
              ],
            ),
    );
  }
}

class _HomeTopBar extends ConsumerWidget {
  final String title;
  final VoidCallback? onRefresh;

  const _HomeTopBar({required this.title, this.onRefresh});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);

    return SafeArea(
      bottom: false,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: _homeInkFor(context),
          border: Border(
            bottom: BorderSide(color: _homeBorderFor(context), width: 1),
          ),
        ),
        child: Row(
          children: [
            Text(
              title,
              style: AppTextStyles.titleMedium.copyWith(
                color: _homeTextFor(context),
                fontSize: 17,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _homePanelFor(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _homeBorderFor(context),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          color: _homeTextMutedFor(context),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Search vocabulary',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: _homeTextMutedFor(context),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                themeMode == AppThemeMode.dark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
              color: _homeTextSoftFor(context),
              tooltip: themeMode == AppThemeMode.dark
                  ? 'Switch to light theme'
                  : 'Switch to dark theme',
              onPressed: () {
                ref
                    .read(appThemeModeProvider.notifier)
                    .setThemeMode(
                      themeMode == AppThemeMode.dark
                          ? AppThemeMode.light
                          : AppThemeMode.dark,
                    );
              },
            ),
            const SizedBox(width: 6),
            Container(
              height: 36,
              padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
              decoration: BoxDecoration(
                color: _homePanelFor(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _homeBorderFor(context), width: 0.8),
              ),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: _homePanelElevatedFor(context),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: _homeBorderFor(context),
                        width: 0.8,
                      ),
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: _homeTextSoftFor(context),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Learner',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _homeTextSoftFor(context),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(color: _homeInkFor(context)),
          ),
        ),
        Positioned.fill(child: child),
      ],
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

    return PremiumPanel(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      radius: 24,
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
              color: _homeTextFor(context),
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Short daily practice for words, listening, and review.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: _homeTextSoftFor(context),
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
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.18),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.light_mode_rounded, color: colorScheme.primary, size: 16),
          const SizedBox(width: 7),
          Text(
            _greeting,
            style: AppTextStyles.bodyMedium.copyWith(
              color: _homeTextSoftFor(context),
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
    final colorScheme = Theme.of(context).colorScheme;
    final signalColors = [
      colorScheme.primary,
      colorScheme.secondary,
      colorScheme.tertiary,
    ];

    return Row(
      children: [
        for (var index = 0; index < signalColors.length; index++) ...[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: signalColors[index],
              shape: BoxShape.circle,
            ),
          ),
          if (index < signalColors.length - 1) const SizedBox(width: 6),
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
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 224,
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.22),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                    colorScheme.primary.withValues(alpha: 0.18),
                    _homePanelFor(context).withValues(alpha: 0.18),
                    colorScheme.primary.withValues(alpha: 0.10),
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
    final colorScheme = Theme.of(context).colorScheme;

    return Opacity(
      opacity: opacity,
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _homePanelElevatedFor(context),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _homeBorderFor(context).withValues(alpha: 0.60),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTextStyles.kanjiDisplay.copyWith(
                color: _homeTextFor(context),
                fontSize: 44,
                fontWeight: FontWeight.w400,
                height: 1,
              ),
            ),
            const Spacer(),
            Text(
              sublabel,
              style: AppTextStyles.bodySmall.copyWith(
                color: colorScheme.tertiary,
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
        color: _homePanelFor(context).withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _homeBorderFor(context), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleMedium.copyWith(
              color: _homeTextFor(context),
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
              color: _homeTextMutedFor(context),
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
            color: _homeTextFor(context),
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
              color: _homeTextMutedFor(context),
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
        color: _homePanelSoftFor(context).withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _homeBorderFor(context), width: 0.8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: _homeTextMutedFor(context),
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
              color: _homeTextFor(context),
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
    final colorScheme = Theme.of(context).colorScheme;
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
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(22),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            color: _homePanelElevatedFor(context).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _homeBorderFor(context), width: 0.8),
            boxShadow: _homeSoftShadow(context),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _IconTile(
                    icon: Icons.track_changes_rounded,
                    color: colorScheme.success,
                    background: colorScheme.successMuted,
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
                            color: _homeTextFor(context),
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
                            color: _homeTextMutedFor(context),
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
                      color: colorScheme.success.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: colorScheme.success.withValues(alpha: 0.20),
                        width: 0.8,
                      ),
                    ),
                    child: RichText(
                      text: TextSpan(
                        style: AppTextStyles.titleMedium.copyWith(
                          color: colorScheme.success,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                        children: [
                          TextSpan(text: studiedToday.toString()),
                          TextSpan(
                            text: '/$dailyGoal',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colorScheme.success,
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
                  color: colorScheme.success,
                  backgroundColor: _homePanelSoftFor(context),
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
            accentColor: Theme.of(context).colorScheme.warning,
            accentBackground: Theme.of(context).colorScheme.warningMuted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _InsightTile(
            icon: Icons.auto_stories_rounded,
            label: 'Saved words',
            value: trackedWords.toString(),
            accentColor: Theme.of(context).colorScheme.success,
            accentBackground: Theme.of(context).colorScheme.successMuted,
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
        color: _homePanelFor(context).withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _homeBorderFor(context), width: 0.8),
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
              color: _homeTextFor(context),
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
              color: _homeTextMutedFor(context),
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
    return PremiumPanel(
      padding: const EdgeInsets.all(16),
      radius: 24,
      color: _homePanelFor(context).withValues(alpha: 0.72),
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
              color: _homePanelSoftFor(context).withValues(alpha: 0.56),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _homeBorderFor(context), width: 0.8),
            ),
            child: Text(
              'Trusted by your future self: spaced review, focused sessions, and a vocabulary library that compounds quietly.',
              style: AppTextStyles.bodySmall.copyWith(
                color: _homeTextSoftFor(context),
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
        color: _homeInkFor(context).withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _homeBorderFor(context), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headingLarge.copyWith(
              color: _homeTextFor(context),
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
              color: _homeTextMutedFor(context),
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
    final colorScheme = Theme.of(context).colorScheme;
    final data = snapshot;
    final safeTotal = data.totalWords <= 0
        ? _homeDefaultBatchSize
        : data.totalWords;
    final endWord = data.startIndex + safeTotal;

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 17, 16, 17),
          decoration: BoxDecoration(
            color: _homePanelElevatedFor(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _homeBorderFor(context), width: 0.8),
            boxShadow: _homeElevatedShadow(context),
          ),
          child: Row(
            children: [
              _IconTile(
                icon: Icons.grid_view_rounded,
                color: colorScheme.success,
                background: colorScheme.successMuted,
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
                        color: colorScheme.success,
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
                        color: _homeTextFor(context),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${data.level} · ${VocabularyStudyFlow.modeLabel(data.studyFlow)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _homeTextMutedFor(context),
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
                  color: colorScheme.success,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.success.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: colorScheme.onTertiary,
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
  final VoidCallback onReviewCards;
  final VoidCallback onCards;
  final VoidCallback onQuiz;
  final VoidCallback onListening;
  final VoidCallback onBookmarks;

  const _StudyTab({
    required this.dueCountAsync,
    required this.weakWordsCountAsync,
    required this.onDueReview,
    required this.onWeakWords,
    required this.onReviewCards,
    required this.onCards,
    required this.onQuiz,
    required this.onListening,
    required this.onBookmarks,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dueCount = dueCountAsync.valueOrNull ?? 0;
    final weakCount = weakWordsCountAsync.valueOrNull ?? 0;
    final studyIconColor = cs.primary;
    final studyIconBackground = _studyIconBackgroundFor(
      context,
      studyIconColor,
    );
    final warningIconBackground = _studyIconBackgroundFor(context, cs.warning);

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
                      color: _homeTextFor(context),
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
                      color: _homeTextSoftFor(context),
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
                        iconColor: studyIconColor,
                        backgroundColor: studyIconBackground,
                        title: 'Review Due Words',
                        subtitle: 'Scheduled for today',
                        count: dueCount,
                        onTap: onDueReview,
                      ),
                      _StudyCountRow(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: cs.warning,
                        backgroundColor: warningIconBackground,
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
                        icon: Icons.view_carousel_outlined,
                        title: 'Learn New Words',
                        subtitle: 'Browse fresh vocabulary with Prev and Next',
                        onTap: onCards,
                      ),
                      _StudyNavRow(
                        icon: Icons.style_outlined,
                        title: 'Recall Practice',
                        subtitle: 'SRS review with Hard and Easy',
                        onTap: onReviewCards,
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
                        iconColor: studyIconColor,
                        backgroundColor: studyIconBackground,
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
    final cs = Theme.of(context).colorScheme;
    final isLight = cs.brightness == Brightness.light;

    return Container(
      decoration: BoxDecoration(
        color: isLight ? cs.surfaceContainerHigh : _homePanelFor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLight
              ? cs.outlineVariant.withValues(alpha: 0.95)
              : _homeBorderFor(context),
          width: 0.8,
        ),
        boxShadow: isLight ? null : _homeSoftShadow(context),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0)
                Divider(
                  color: isLight
                      ? cs.outlineVariant.withValues(alpha: 0.72)
                      : _homeBorderFor(context).withValues(alpha: 0.60),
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
  final Color iconColor;
  final Color backgroundColor;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;

  const _StudyCountRow({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBackground = _homeCountBadgeBackground(context, iconColor);
    final badgeTextColor = _homeCountBadgeText(context, iconColor);
    final badgeBorder = iconColor.withValues(
      alpha: Theme.of(context).colorScheme.brightness == Brightness.dark
          ? 0.30
          : 0.14,
    );

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 78,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _IconTile(
              icon: icon,
              color: iconColor,
              background: backgroundColor,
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
                      color: _homeTextFor(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _homeTextMutedFor(context),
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
                  color: badgeBackground,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: badgeBorder, width: 0.8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$count',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: badgeTextColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.chevron_right_rounded,
              color: _homeTextMutedFor(context),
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
    final resolvedIconColor = iconColor ?? cs.primary;
    final resolvedBackground =
        backgroundColor ?? _studyIconBackgroundFor(context, resolvedIconColor);

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _IconTile(
              icon: icon,
              color: resolvedIconColor,
              background: resolvedBackground,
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
                      color: _homeTextFor(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _homeTextMutedFor(context),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: _homeTextMutedFor(context),
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends ConsumerWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final themeMode = ref.watch(appThemeModeProvider);

    return ColoredBox(
      color: cs.surfaceContainerLowest,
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
                  _ProfileHeader(themeMode: themeMode),
                  const SizedBox(height: 28),
                  _SettingsGroup(
                    children: [
                      _SettingsMenuRow(
                        icon: Icons.dark_mode_rounded,
                        title: 'Theme',
                        value: themeMode.label,
                        onTap: () => _showThemePicker(context, ref),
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

  Future<void> _showThemePicker(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: cs.surface,
      barrierColor: cs.scrim.withValues(alpha: 0.42),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final selectedThemeMode = ref.watch(appThemeModeProvider);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: cs.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Theme',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: cs.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final mode in AppThemeMode.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _ThemeChoiceRow(
                          mode: mode,
                          isSelected: selectedThemeMode == mode,
                          onTap: () {
                            ref
                                .read(appThemeModeProvider.notifier)
                                .setThemeMode(mode);
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.themeMode});

  final AppThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant, width: 1),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(
              alpha: cs.brightness == Brightness.dark ? 0.30 : 0.07,
            ),
            blurRadius: 22,
            offset: const Offset(0, 14),
            spreadRadius: -16,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.person_rounded, color: cs.onPrimary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profile',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: cs.onSurface,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '${themeMode.label} workspace',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: cs.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0)
                Divider(color: cs.outlineVariant, height: 1, thickness: 1),
              children[index],
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsMenuRow extends StatelessWidget {
  const _SettingsMenuRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outlineVariant, width: 1),
                ),
                child: Icon(icon, color: cs.onSurface, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: cs.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
              Text(
                value,
                style: AppTextStyles.bodySmall.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: cs.onSurfaceVariant,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeChoiceRow extends StatelessWidget {
  const _ThemeChoiceRow({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  final AppThemeMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: Theme.of(context).colorScheme.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected
                ? cs.primaryContainer
                : cs.surfaceContainerHigh.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? cs.primary : cs.outlineVariant,
              width: isSelected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                mode == AppThemeMode.dark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                color: isSelected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.label,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isSelected
                            ? cs.onPrimaryContainer
                            : cs.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      mode.description,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: cs.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: cs.onPrimaryContainer,
                  size: 20,
                ),
            ],
          ),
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
            child: PremiumPanel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: Theme.of(context).colorScheme.success,
                    size: 48,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    style: AppTextStyles.headingLarge.copyWith(
                      color: _homeTextFor(context),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: _homeTextMutedFor(context),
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
    if (_usesCupertinoBottomNavigation(context)) {
      return _CupertinoGlassBottomNavigation(
        selectedIndex: selectedIndex,
        onSelected: onSelected,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(color: _homeInkFor(context)),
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
                  color: _homePanelFor(context).withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _homeBorderFor(context),
                    width: 0.8,
                  ),
                  boxShadow: _homeNavShadow(context),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Row(
                    children: [
                      for (
                        var index = 0;
                        index < _homeDestinations.length;
                        index++
                      )
                        _BottomNavItem(
                          destination: _homeDestinations[index],
                          isActive: selectedIndex == index,
                          onTap: () => onSelected(index),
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

class _CupertinoGlassBottomNavigation extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _CupertinoGlassBottomNavigation({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  State<_CupertinoGlassBottomNavigation> createState() =>
      _CupertinoGlassBottomNavigationState();
}

class _CupertinoGlassBottomNavigationState
    extends State<_CupertinoGlassBottomNavigation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _liquidController;
  late int _fromIndex;
  late int _toIndex;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selectedIndex;
    _toIndex = widget.selectedIndex;
    _liquidController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _CupertinoGlassBottomNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _fromIndex = oldWidget.selectedIndex;
      _toIndex = widget.selectedIndex;
      _liquidController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _liquidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    const darkGlassBase = Color(0xFF101821);
    const darkGlassLift = Color(0xFF192435);
    final systemBackground = CupertinoDynamicColor.resolve(
      CupertinoColors.systemBackground,
      context,
    );
    final separator = CupertinoDynamicColor.resolve(
      CupertinoColors.separator,
      context,
    );
    final barTint = isDark
        ? Color.alphaBlend(
            darkGlassLift.withValues(alpha: 0.26),
            darkGlassBase.withValues(alpha: 0.74),
          )
        : Color.alphaBlend(
            CupertinoColors.systemFill
                .resolveFrom(context)
                .withValues(alpha: 0.04),
            systemBackground.withValues(alpha: 0.76),
          );

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: barTint,
            border: Border(
              top: BorderSide(
                color: isDark
                    ? CupertinoColors.white.withValues(alpha: 0.08)
                    : separator.withValues(alpha: 0.32),
                width: 0.6,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(
                  alpha: isDark ? 0.18 : 0.06,
                ),
                blurRadius: 20,
                offset: const Offset(0, -6),
                spreadRadius: -16,
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        CupertinoColors.white.withValues(
                          alpha: isDark ? 0.025 : 0.08,
                        ),
                        (isDark ? darkGlassBase : systemBackground).withValues(
                          alpha: isDark ? 0.16 : 0.26,
                        ),
                        (isDark
                                ? darkGlassLift
                                : CupertinoColors.systemGrey.resolveFrom(
                                    context,
                                  ))
                            .withValues(alpha: isDark ? 0.34 : 0.015),
                      ],
                      stops: const [0.0, 0.46, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.transparent,
                        CupertinoColors.white.withValues(
                          alpha: isDark ? 0.08 : 0.28,
                        ),
                        colorScheme.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: SizedBox(
                  height: 76,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final itemWidth =
                            constraints.maxWidth / _homeDestinations.length;

                        return Stack(
                          children: [
                            AnimatedBuilder(
                              animation: _liquidController,
                              builder: (context, child) {
                                return _LiquidGlassSelection(
                                  itemWidth: itemWidth,
                                  fromIndex: _fromIndex,
                                  toIndex: _toIndex,
                                  progress: _liquidController.value,
                                );
                              },
                            ),
                            Row(
                              children: [
                                for (
                                  var index = 0;
                                  index < _homeDestinations.length;
                                  index++
                                )
                                  _CupertinoGlassNavItem(
                                    destination: _homeDestinations[index],
                                    icon: _cupertinoTabIcon(index, false),
                                    activeIcon: _cupertinoTabIcon(index, true),
                                    isActive: widget.selectedIndex == index,
                                    onTap: () => widget.onSelected(index),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassSelection extends StatelessWidget {
  final double itemWidth;
  final int fromIndex;
  final int toIndex;
  final double progress;

  const _LiquidGlassSelection({
    required this.itemWidth,
    required this.fromIndex,
    required this.toIndex,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    const darkGlassLift = Color(0xFF192435);
    final systemBackground = CupertinoDynamicColor.resolve(
      CupertinoColors.systemBackground,
      context,
    );
    final secondaryFill = CupertinoDynamicColor.resolve(
      CupertinoColors.secondarySystemFill,
      context,
    );
    final separator = CupertinoDynamicColor.resolve(
      CupertinoColors.separator,
      context,
    );
    final eased = Curves.easeOutCubic.transform(progress);
    final settle = Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));
    final travel = (toIndex - fromIndex).abs().toDouble();
    final baseWidth = itemWidth - 8;
    final stretch = itemWidth * travel * 0.24 * (4 * eased * (1 - eased));
    final width = baseWidth + stretch;
    final fromCenter = (fromIndex * itemWidth) + (itemWidth / 2);
    final toCenter = (toIndex * itemWidth) + (itemWidth / 2);
    final center = lerpDouble(fromCenter, toCenter, eased)!;
    final verticalScale = 0.96 + ((settle - eased).abs() * 0.08);

    return Positioned(
      left: center - (width / 2),
      top: 0,
      width: width,
      bottom: 0,
      child: Transform.scale(
        scaleY: verticalScale,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18 + (stretch * 0.04)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CupertinoColors.white.withValues(alpha: isDark ? 0.035 : 0.16),
                (isDark ? colorScheme.primary : secondaryFill).withValues(
                  alpha: isDark ? 0.055 : 0.10,
                ),
                (isDark ? darkGlassLift : systemBackground).withValues(
                  alpha: isDark ? 0.10 : 0.08,
                ),
              ],
            ),
            border: Border.all(
              color: isDark
                  ? CupertinoColors.white.withValues(alpha: 0.06)
                  : separator.withValues(alpha: 0.16),
              width: 0.6,
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? colorScheme.primary : colorScheme.shadow)
                    .withValues(alpha: isDark ? 0.07 : 0.025),
                blurRadius: 8 + (stretch * 0.03),
                offset: const Offset(0, 3),
                spreadRadius: -9,
              ),
              BoxShadow(
                color: colorScheme.fixedWhite.withValues(
                  alpha: isDark ? 0.04 : 0.08,
                ),
                blurRadius: 5,
                offset: const Offset(0, -2),
                spreadRadius: -6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CupertinoGlassNavItem extends StatelessWidget {
  final _HomeDestination destination;
  final List<List<dynamic>> icon;
  final List<List<dynamic>> activeIcon;
  final bool isActive;
  final VoidCallback onTap;

  const _CupertinoGlassNavItem({
    required this.destination,
    required this.icon,
    required this.activeIcon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final secondaryLabel = CupertinoDynamicColor.resolve(
      CupertinoColors.secondaryLabel,
      context,
    );
    final foreground = isActive
        ? colorScheme.primary
        : secondaryLabel.withValues(alpha: isDark ? 0.98 : 0.78);

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: destination.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: const BoxDecoration(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HugeIcon(
                  icon: isActive ? activeIcon : icon,
                  color: foreground,
                  size: 23,
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: foreground,
                    fontSize: 10,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    height: 1,
                  ),
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

List<List<dynamic>> _cupertinoTabIcon(int index, bool active) {
  switch (index) {
    case 0:
      return HugeIcons.strokeRoundedHome01;
    case 1:
      return HugeIcons.strokeRoundedBookOpen01;
    case 2:
      return HugeIcons.strokeRoundedChartBarLine;
    case 3:
      return HugeIcons.strokeRoundedUser;
    default:
      return HugeIcons.strokeRoundedGridView;
  }
}

class _BottomNavItem extends StatelessWidget {
  final _HomeDestination destination;
  final bool isActive;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.destination,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isActive ? colorScheme.primary : _homeTextMutedFor(context);
    final iconContent = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 42,
      height: 32,
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.primaryContainer
            : colorScheme.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isActive
            ? Border.all(
                color: colorScheme.primary.withValues(alpha: 0.24),
                width: 0.8,
              )
            : null,
      ),
      child: HugeIcon(
        icon: isActive ? destination.activeIcon : destination.icon,
        color: color,
        size: 22,
      ),
    );

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: destination.label,
        child: Material(
          color: colorScheme.transparent,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: 40, child: Center(child: iconContent)),
                const SizedBox(height: 5),
                Text(
                  destination.label,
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
      ),
    );
  }
}

List<BoxShadow> _homeSoftShadow(BuildContext context) => [
  BoxShadow(
    color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.30),
    blurRadius: 18,
    offset: const Offset(0, 12),
    spreadRadius: -14,
  ),
];

List<BoxShadow> _homeNavShadow(BuildContext context) => [
  BoxShadow(
    color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.28),
    blurRadius: 22,
    offset: const Offset(0, 10),
    spreadRadius: -16,
  ),
];

List<BoxShadow> _homeElevatedShadow(BuildContext context) => [
  BoxShadow(
    color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.34),
    blurRadius: 22,
    offset: const Offset(0, 14),
    spreadRadius: -14,
  ),
];
