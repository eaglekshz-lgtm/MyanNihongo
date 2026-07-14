import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/enums/app_enums.dart';
import '../../../../core/localization/app_language_provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/app_theme_provider.dart';
import '../../../../core/providers/meaning_language_provider.dart';
import '../../../../core/routes/arguments/learning_mode_config_args.dart';
import '../../../../core/routes/arguments/listening_mode_args.dart';
import '../../../../core/routes/arguments/vocabulary_learning_args.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/romaji_converter.dart';
import '../../data/models/block_progress_model.dart';
import '../../data/models/vocabulary_item_model.dart';
import '../../data/providers/bookmark_providers.dart';
import '../../data/providers/streak_provider.dart';
import '../../data/providers/vocabulary_provider.dart';
import '../../domain/services/learning_block_ids.dart';

const String _homeDefaultLevel = 'N5';
const double _homePhoneMaxContentWidth = 430;
const double _homeTabletPortraitMaxContentWidth = 840;
const double _homeTabletLandscapeMaxContentWidth = 1120;
const double _homeWideLayoutBreakpoint = 840;
const double _homeSecondarySectionMaxWidth = 560;
const double _homeActivityMapMaxWidth = _homeSecondarySectionMaxWidth - 36;
final DateTime _wordOfDayEpoch = DateTime(2024, 1, 1);

const _homeDarkPalette = _HomePalette(
  ink: Color(0xFF080910),
  panel: Color(0xFF14141E),
  panelElevated: Color(0xFF1A1A27),
  panelSoft: Color(0xFF222230),
  wordPanel: Color(0xFF191529),
  border: Color(0xFF2A2A37),
  divider: Color(0xFF252532),
  text: Color(0xFFF5F4FA),
  textSoft: Color(0xFFA8A6AF),
  textMuted: Color(0xFF6F6D77),
  accent: Color(0xFF6382FB),
  accentStrong: Color(0xFF4F6FEF),
  accentSoft: Color(0xFF20263C),
  calmBlue: Color(0xFF9DB1C9),
  calmBlueSoft: Color(0xFF202636),
  inactiveCell: Color(0xFF26262F),
);

const _homeLightPalette = _HomePalette(
  ink: Color(0xFFF8FAFC),
  panel: Color(0xFFFFFFFF),
  panelElevated: Color(0xFFF1F5FF),
  panelSoft: Color(0xFFEEF3FF),
  wordPanel: Color(0xFFEEF3FF),
  border: Color(0xFFE1E7F5),
  divider: Color(0xFFE8EDF6),
  text: Color(0xFF1D1B25),
  textSoft: Color(0xFF475569),
  textMuted: Color(0xFF64748B),
  accent: Color(0xFF2B5BE0),
  accentStrong: Color(0xFF244CC8),
  accentSoft: Color(0xFFEEF3FF),
  calmBlue: Color(0xFF546A85),
  calmBlueSoft: Color(0xFFE8EEF6),
  inactiveCell: Color(0xFFE2E8F0),
);

class _HomePalette {
  final Color ink;
  final Color panel;
  final Color panelElevated;
  final Color panelSoft;
  final Color wordPanel;
  final Color border;
  final Color divider;
  final Color text;
  final Color textSoft;
  final Color textMuted;
  final Color accent;
  final Color accentStrong;
  final Color accentSoft;
  final Color calmBlue;
  final Color calmBlueSoft;
  final Color inactiveCell;

  const _HomePalette({
    required this.ink,
    required this.panel,
    required this.panelElevated,
    required this.panelSoft,
    required this.wordPanel,
    required this.border,
    required this.divider,
    required this.text,
    required this.textSoft,
    required this.textMuted,
    required this.accent,
    required this.accentStrong,
    required this.accentSoft,
    required this.calmBlue,
    required this.calmBlueSoft,
    required this.inactiveCell,
  });
}

class _HomeTheme extends InheritedWidget {
  final _HomePalette palette;

  const _HomeTheme({required this.palette, required super.child});

  @override
  bool updateShouldNotify(covariant _HomeTheme oldWidget) {
    return oldWidget.palette != palette;
  }
}

_HomePalette _homePaletteFor(AppThemeMode themeMode) {
  return themeMode == AppThemeMode.dark ? _homeDarkPalette : _homeLightPalette;
}

_HomePalette _homePaletteOf(BuildContext context) {
  return context.dependOnInheritedWidgetOfExactType<_HomeTheme>()?.palette ??
      _homeDarkPalette;
}

final _continueStudySnapshotProvider =
    FutureProvider.autoDispose<_ContinueStudySnapshot?>((ref) async {
      ref.watch(blockProgressWatchProvider);
      final blockProgressBox = ref.read(blockProgressBoxProvider);
      final prefs = ref.read(appPreferencesBoxProvider);
      final progressItems =
          blockProgressBox.values
              .where(
                (progress) =>
                    progress.totalWords > 0 &&
                    LearningBlockIds.ownsBlockId(progress.blockId),
              )
              .toList()
            ..sort((a, b) => b.lastStudied.compareTo(a.lastStudied));

      final storedLevel = prefs.get(PreferenceKeys.lastStudyLevel);
      final storedStartIndex = prefs.get(PreferenceKeys.lastStudyStartIndex);
      final storedBatchSize = prefs.get(PreferenceKeys.lastStudyBatchSize);

      BlockProgressModel? storedProgress;
      if (storedLevel is String &&
          storedStartIndex is int &&
          storedBatchSize is int) {
        for (final progress in progressItems) {
          if (progress.level == storedLevel &&
              progress.startIndex == storedStartIndex &&
              progress.totalWords == storedBatchSize) {
            storedProgress = progress;
            break;
          }
        }
      }

      BlockProgressModel? fallbackIncomplete;
      for (final progress in progressItems) {
        if (!progress.isCompleted) {
          fallbackIncomplete = progress;
          break;
        }
      }

      final latestProgress = storedProgress ?? fallbackIncomplete;
      final storedMode = prefs.get(PreferenceKeys.lastLearningMode);

      if (latestProgress == null) {
        if (storedLevel is! String ||
            storedStartIndex is! int ||
            storedBatchSize is! int ||
            storedStartIndex < 0 ||
            storedBatchSize <= 0) {
          return null;
        }

        return _ContinueStudySnapshot(
          level: storedLevel,
          wordType: null,
          learningMode: storedMode is String
              ? storedMode
              : CardStyle.revealMode.code,
          startIndex: storedStartIndex,
          batchSize: storedBatchSize,
          blockNumber: (storedStartIndex / storedBatchSize).floor() + 1,
          completedWords: 0,
          totalWords: storedBatchSize,
        );
      }

      return _ContinueStudySnapshot(
        level: latestProgress.level,
        wordType: latestProgress.wordType,
        learningMode: storedMode is String
            ? storedMode
            : CardStyle.revealMode.code,
        startIndex: latestProgress.startIndex,
        batchSize: latestProgress.totalWords,
        blockNumber: latestProgress.blockNumber,
        completedWords: latestProgress.completedWords,
        totalWords: latestProgress.totalWords,
      );
    });

final _wordOfTheDayProvider = FutureProvider.autoDispose
    .family<_WordOfDaySnapshot?, String>((ref, level) async {
      ref.watch(
        vocabularySyncControllerProvider.select((state) => state.phase),
      );

      final normalizedLevel = level.toUpperCase();
      final repository = ref.read(vocabularyRepositoryProvider);
      final count = await repository.getVocabularyCountByLevel(normalizedLevel);
      final preferredOffset = count <= 0
          ? 0
          : _dailyVocabularyOffset(normalizedLevel, count);

      var items = await repository.getVocabularyByLevelWithRange(
        normalizedLevel,
        preferredOffset,
        1,
      );

      if (items.isEmpty && preferredOffset != 0) {
        items = await repository.getVocabularyByLevelWithRange(
          normalizedLevel,
          0,
          1,
        );
      }

      if (items.isEmpty) {
        final levelItems = await repository.getVocabularyByLevel(
          normalizedLevel,
        );
        if (levelItems.isEmpty) return null;
        final fallbackOffset = _dailyVocabularyOffset(
          normalizedLevel,
          levelItems.length,
        );
        items = [levelItems[fallbackOffset]];
      }

      return _WordOfDaySnapshot(level: normalizedLevel, item: items.first);
    });

final _homeActivitySnapshotProvider =
    Provider.autoDispose<_HomeActivitySnapshot>((ref) {
      ref.watch(userProgressWatchProvider);
      final streak = ref.watch(userStreakProvider).valueOrNull;
      final progressBox = ref.read(userProgressBoxProvider);
      final studiedDateKeys = <String>{};

      for (final progress in progressBox.values) {
        studiedDateKeys.add(_dateKey(progress.lastReviewed));
      }

      for (final date in streak?.studyDates ?? const <DateTime>[]) {
        studiedDateKeys.add(_dateKey(date));
      }

      final today = _dateOnly(DateTime.now());
      final startOfThisWeek = today.subtract(Duration(days: today.weekday - 1));
      final startDate = startOfThisWeek.subtract(const Duration(days: 21));
      final days = [
        for (var index = 0; index < 28; index++)
          _ActivityDay(
            date: startDate.add(Duration(days: index)),
            isActive: studiedDateKeys.contains(
              _dateKey(startDate.add(Duration(days: index))),
            ),
            isToday: _isSameDay(startDate.add(Duration(days: index)), today),
          ),
      ];

      return _HomeActivitySnapshot(
        days: days,
        activeDays: days.where((day) => day.isActive).length,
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

class _WordOfDaySnapshot {
  final String level;
  final VocabularyItemModel item;

  const _WordOfDaySnapshot({required this.level, required this.item});
}

class _HomeActivitySnapshot {
  final List<_ActivityDay> days;
  final int activeDays;

  const _HomeActivitySnapshot({required this.days, required this.activeDays});
}

class _ActivityDay {
  final DateTime date;
  final bool isActive;
  final bool isToday;

  const _ActivityDay({
    required this.date,
    required this.isActive,
    required this.isToday,
  });
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with TickerProviderStateMixin {
  String _selectedLevel = _homeDefaultLevel;
  final GlobalKey _savedWordsTileKey = GlobalKey();
  final GlobalKey _wordOfDaySaveButtonKey = GlobalKey();
  final List<AnimationController> _bookmarkFlightControllers = [];
  final List<OverlayEntry> _bookmarkFlightEntries = [];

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

  @override
  void dispose() {
    for (final entry in List<OverlayEntry>.of(_bookmarkFlightEntries)) {
      if (entry.mounted) {
        entry.remove();
      }
    }
    for (final controller in List<AnimationController>.of(
      _bookmarkFlightControllers,
    )) {
      controller.dispose();
    }
    _bookmarkFlightEntries.clear();
    _bookmarkFlightControllers.clear();
    super.dispose();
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
            prefetchVocabularyRangeProvider(
              VocabularyRangeRequest(
                level: snapshot.level,
                offset: snapshot.startIndex,
                limit: snapshot.batchSize,
                wordType: snapshot.wordType,
              ),
            ).future,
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
        returnHomeOnFinish: true,
      ),
    );
    _refreshHomeProgress();
  }

  Future<void> _openCards() async {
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
      RouteNames.listeningSetup,
      arguments: ListeningModeArgs(level: _selectedLevel),
    );
    _refreshHomeProgress();
  }

  Future<void> _openBookmarks() async {
    await Navigator.pushNamed(context, RouteNames.bookmarkedVocabulary);
    _refreshHomeProgress();
  }

  void _refreshHomeProgress() {
    ref.invalidate(_continueStudySnapshotProvider);
    ref.invalidate(_homeActivitySnapshotProvider);
    ref.invalidate(_wordOfTheDayProvider(_selectedLevel));
  }

  void _playSaveToSavedWordsAnimation() {
    HapticFeedback.lightImpact();

    final overlay = Overlay.maybeOf(context);
    final startContext = _wordOfDaySaveButtonKey.currentContext;
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    final startBox = startContext?.findRenderObject() as RenderBox?;

    if (overlay == null ||
        overlayBox == null ||
        startBox == null ||
        MediaQuery.of(context).disableAnimations) {
      return;
    }

    final start = overlayBox.globalToLocal(
      startBox.localToGlobal(startBox.size.center(Offset.zero)),
    );
    final initialTarget = _savedWordsTileTarget(overlayBox);
    if (initialTarget == null) return;

    final palette = _homePaletteFor(ref.read(appThemeModeProvider));
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 860),
    );
    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => _SavedWordFlightBurst(
        animation: controller,
        start: start,
        initialTarget: initialTarget,
        resolveTarget: () => _savedWordsTileTarget(overlayBox),
        color: palette.accent,
      ),
    );

    _bookmarkFlightControllers.add(controller);
    _bookmarkFlightEntries.add(entry);
    overlay.insert(entry);

    controller.forward().whenComplete(() {
      if (entry.mounted) {
        entry.remove();
      }
      _bookmarkFlightEntries.remove(entry);
      if (_bookmarkFlightControllers.remove(controller)) {
        controller.dispose();
      }
    });
  }

  Offset? _savedWordsTileTarget(RenderBox overlayBox) {
    final targetContext = _savedWordsTileKey.currentContext;
    final targetObject = targetContext?.findRenderObject();
    if (targetObject is! RenderBox || !targetObject.attached) {
      return null;
    }

    return overlayBox.globalToLocal(
      targetObject.localToGlobal(Offset(41, targetObject.size.height / 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final continueSnapshot = ref.watch(_continueStudySnapshotProvider);
    final wordOfDayAsync = ref.watch(_wordOfTheDayProvider(_selectedLevel));
    final continueValue = continueSnapshot.valueOrNull;
    final themeMode = ref.watch(appThemeModeProvider);
    final isDark = themeMode == AppThemeMode.dark;
    final palette = _homePaletteFor(themeMode);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: palette.ink,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: _HomeTheme(
        palette: palette,
        child: Scaffold(
          backgroundColor: palette.ink,
          body: _HomeTab(
            selectedLevel: _selectedLevel,
            wordOfDayAsync: wordOfDayAsync,
            continueSnapshot: continueValue,
            savedWordsTileKey: _savedWordsTileKey,
            wordOfDaySaveButtonKey: _wordOfDaySaveButtonKey,
            onContinueStudy: continueValue == null
                ? null
                : () => unawaited(_openContinueStudy(continueValue)),
            onCards: () => unawaited(_openCards()),
            onQuiz: () => unawaited(_openQuiz()),
            onListening: () => unawaited(_openListening()),
            onBookmarks: () => unawaited(_openBookmarks()),
            onWordOfDaySaved: _playSaveToSavedWordsAnimation,
          ),
        ),
      ),
    );
  }
}

class _SavedWordFlightBurst extends StatelessWidget {
  final Animation<double> animation;
  final Offset start;
  final Offset initialTarget;
  final Offset? Function() resolveTarget;
  final Color color;

  const _SavedWordFlightBurst({
    required this.animation,
    required this.start,
    required this.initialTarget,
    required this.resolveTarget,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final raw = animation.value;
            final target = resolveTarget() ?? initialTarget;
            final peakY = start.dy < target.dy ? start.dy : target.dy;
            final control = Offset((start.dx + target.dx) / 2, peakY - 76);
            final curved = Curves.easeInOutCubic.transform(raw);
            final position = _quadraticPoint(start, control, target, curved);
            final opacity = _fade(raw, fadeInEnd: 0.12, fadeOutStart: 0.76);
            final scale = 0.72 + (0.38 * Curves.easeOutBack.transform(raw));

            return Stack(
              clipBehavior: Clip.none,
              children: [
                _FlightIcon(
                  position: position,
                  icon: Icons.auto_awesome_rounded,
                  color: color,
                  opacity: opacity,
                  rotation: -0.35 + raw * 1.25,
                  scale: scale,
                  size: 30,
                ),
                _trailSparkle(
                  raw: raw,
                  control: control,
                  target: target,
                  delay: 0.05,
                  drift: const Offset(-18, -12),
                  size: 15,
                  icon: Icons.star_rounded,
                ),
                _trailSparkle(
                  raw: raw,
                  control: control,
                  target: target,
                  delay: 0.14,
                  drift: const Offset(17, 9),
                  size: 13,
                  icon: Icons.auto_awesome_rounded,
                ),
                _trailSparkle(
                  raw: raw,
                  control: control,
                  target: target,
                  delay: 0.24,
                  drift: const Offset(-8, 20),
                  size: 11,
                  icon: Icons.star_rounded,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _trailSparkle({
    required double raw,
    required Offset control,
    required Offset target,
    required double delay,
    required Offset drift,
    required double size,
    required IconData icon,
  }) {
    final progress = _unit((raw - delay) / (1 - delay));
    final curved = Curves.easeInOutCubic.transform(progress);
    final pathPosition = _quadraticPoint(start, control, target, curved);
    final position = pathPosition + drift * (1 - progress);
    final opacity = _fade(progress, fadeInEnd: 0.18, fadeOutStart: 0.58) * 0.82;

    return _FlightIcon(
      position: position,
      icon: icon,
      color: Color.lerp(color, Colors.white, 0.24)!,
      opacity: opacity,
      rotation: 0.55 - progress * 0.9,
      scale: 0.6 + (0.42 * Curves.easeOutCubic.transform(progress)),
      size: size,
    );
  }

  static Offset _quadraticPoint(
    Offset start,
    Offset control,
    Offset end,
    double t,
  ) {
    final inverse = 1 - t;
    return Offset(
      (inverse * inverse * start.dx) +
          (2 * inverse * t * control.dx) +
          (t * t * end.dx),
      (inverse * inverse * start.dy) +
          (2 * inverse * t * control.dy) +
          (t * t * end.dy),
    );
  }

  static double _fade(
    double value, {
    required double fadeInEnd,
    required double fadeOutStart,
  }) {
    if (value <= fadeInEnd) {
      return _unit(value / fadeInEnd);
    }
    if (value >= fadeOutStart) {
      return _unit((1 - value) / (1 - fadeOutStart));
    }
    return 1;
  }

  static double _unit(double value) => value.clamp(0.0, 1.0).toDouble();
}

class _FlightIcon extends StatelessWidget {
  final Offset position;
  final IconData icon;
  final Color color;
  final double opacity;
  final double rotation;
  final double scale;
  final double size;

  const _FlightIcon({
    required this.position,
    required this.icon,
    required this.color,
    required this.opacity,
    required this.rotation,
    required this.scale,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: position.dx - (size / 2),
      top: position.dy - (size / 2),
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: rotation,
          child: Transform.scale(
            scale: scale,
            child: Icon(
              icon,
              color: color,
              size: size,
              shadows: [
                Shadow(color: color.withValues(alpha: 0.22), blurRadius: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final String selectedLevel;
  final AsyncValue<_WordOfDaySnapshot?> wordOfDayAsync;
  final _ContinueStudySnapshot? continueSnapshot;
  final GlobalKey savedWordsTileKey;
  final GlobalKey wordOfDaySaveButtonKey;
  final VoidCallback? onContinueStudy;
  final VoidCallback onCards;
  final VoidCallback onQuiz;
  final VoidCallback onListening;
  final VoidCallback onBookmarks;
  final VoidCallback onWordOfDaySaved;

  const _HomeTab({
    required this.selectedLevel,
    required this.wordOfDayAsync,
    required this.continueSnapshot,
    required this.savedWordsTileKey,
    required this.wordOfDaySaveButtonKey,
    required this.onContinueStudy,
    required this.onCards,
    required this.onQuiz,
    required this.onListening,
    required this.onBookmarks,
    required this.onWordOfDaySaved,
  });

  static bool _usesWideLayout(BoxConstraints constraints) {
    return constraints.maxWidth >= _homeWideLayoutBreakpoint &&
        constraints.maxWidth > constraints.maxHeight;
  }

  static double _maxContentWidthFor(BoxConstraints constraints) {
    final targetWidth = _usesWideLayout(constraints)
        ? _homeTabletLandscapeMaxContentWidth
        : constraints.maxWidth >= 700
        ? _homeTabletPortraitMaxContentWidth
        : _homePhoneMaxContentWidth;

    return math.min(constraints.maxWidth, targetWidth);
  }

  Widget _buildNarrowContent(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HomeHeader(),
        const SizedBox(height: 20),
        _WelcomeHero(
          continueSnapshot: continueSnapshot,
          onContinueStudy: onContinueStudy,
        ),
        const SizedBox(height: 20),
        _LearningActionsSection(
          onCards: onCards,
          onQuiz: onQuiz,
          onListening: onListening,
          onBookmarks: onBookmarks,
          savedWordsTileKey: savedWordsTileKey,
        ),
        const SizedBox(height: 20),
        _HomeSecondarySection(
          title: l10n.wordOfTheDay,
          child: _WordOfDayCard(
            selectedLevel: selectedLevel,
            wordOfDayAsync: wordOfDayAsync,
            saveButtonKey: wordOfDaySaveButtonKey,
            onSaved: onWordOfDaySaved,
          ),
        ),
        const SizedBox(height: 20),
        _HomeSecondarySection(
          title: l10n.studyActivity,
          child: const _StudyActivityCard(),
        ),
      ],
    );
  }

  Widget _buildWideContent(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HomeHeader(),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WelcomeHero(
                    continueSnapshot: continueSnapshot,
                    onContinueStudy: onContinueStudy,
                  ),
                  const SizedBox(height: 20),
                  _LearningActionsSection(
                    onCards: onCards,
                    onQuiz: onQuiz,
                    onListening: onListening,
                    onBookmarks: onBookmarks,
                    savedWordsTileKey: savedWordsTileKey,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HomeSecondarySection(
                    title: l10n.wordOfTheDay,
                    child: _WordOfDayCard(
                      selectedLevel: selectedLevel,
                      wordOfDayAsync: wordOfDayAsync,
                      saveButtonKey: wordOfDaySaveButtonKey,
                      onSaved: onWordOfDaySaved,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _HomeSecondarySection(
                    title: l10n.studyActivity,
                    child: const _StudyActivityCard(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return _HomeAtmosphere(
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final usesWideLayout = _usesWideLayout(constraints);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                usesWideLayout ? 24 : 18,
                14,
                usesWideLayout ? 24 : 18,
                26,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _maxContentWidthFor(constraints),
                  ),
                  child: usesWideLayout
                      ? _buildWideContent(context)
                      : _buildNarrowContent(context),
                ),
              ),
            );
          },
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
    return ColoredBox(color: _homePaletteOf(context).ink, child: child);
  }
}

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    final appLanguage = ref.watch(appLanguageProvider);
    final isDark = themeMode == AppThemeMode.dark;
    final l10n = context.l10n;

    return Row(
      children: [
        Expanded(
          child: RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: AppTextStyles.headingLarge.copyWith(
                color: _homePaletteOf(context).text,
                fontSize: 26,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
                height: 1,
              ),
              children: [
                const TextSpan(text: 'Myan'),
                TextSpan(
                  text: 'Nihongo',
                  style: AppTextStyles.headingLarge.copyWith(
                    color: _homePaletteOf(context).textMuted,
                    fontSize: 26,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Tooltip(
          message: l10n.languageToggleTooltip,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                ref.read(appLanguageProvider.notifier).toggle();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _homePaletteOf(context).border,
                    width: 1,
                  ),
                  color: _homePaletteOf(context).ink,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    l10n.languageToggleLabel,
                    key: ValueKey<AppLanguage>(appLanguage),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _homePaletteOf(context).textSoft,
                      fontSize: appLanguage == AppLanguage.english ? 13 : 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: l10n.themeToggleTooltip(isDark),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                ref
                    .read(appThemeModeProvider.notifier)
                    .setThemeMode(
                      isDark ? AppThemeMode.light : AppThemeMode.dark,
                    );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _homePaletteOf(context).border,
                    width: 1,
                  ),
                  color: _homePaletteOf(context).ink,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final rotate = Tween<double>(
                      begin: 0.18,
                      end: 0,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: animation,
                        child: RotationTransition(turns: rotate, child: child),
                      ),
                    );
                  },
                  child: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    key: ValueKey<bool>(isDark),
                    color: _homePaletteOf(context).textSoft,
                    size: 21,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WelcomeHero extends StatelessWidget {
  final _ContinueStudySnapshot? continueSnapshot;
  final VoidCallback? onContinueStudy;

  const _WelcomeHero({
    required this.continueSnapshot,
    required this.onContinueStudy,
  });

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final snapshot = continueSnapshot;
    final hasProgress = snapshot != null && onContinueStudy != null;
    final l10n = context.l10n;
    final title = hasProgress ? l10n.continueJapanese : l10n.studyJapanese;
    final subtitle = hasProgress
        ? l10n.continueJapaneseSubtitle
        : l10n.studyJapaneseSubtitle;
    final detail = snapshot == null
        ? null
        : l10n.wordsRangeLevel(
            start: snapshot.startIndex + 1,
            end: snapshot.startIndex + snapshot.totalWords,
            level: snapshot.level,
          );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(40),
      child: InkWell(
        onTap: hasProgress ? onContinueStudy : null,
        borderRadius: BorderRadius.circular(40),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: hasProgress ? 226 : 186),
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
          decoration: BoxDecoration(
            color: _homePaletteOf(context).panel,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: _homePaletteOf(context).border, width: 1),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -22,
                bottom: 44,
                child: IgnorePointer(
                  child: Text(
                    '日本語',
                    style: AppTextStyles.kanjiDisplay.copyWith(
                      color: _homePaletteOf(
                        context,
                      ).text.withValues(alpha: 0.045),
                      fontSize: 78,
                      fontWeight: FontWeight.w400,
                      height: 1,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TimeBasedGreetingBadge(hour: hour),
                  const SizedBox(height: 22),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingLarge.copyWith(
                      color: _homePaletteOf(context).text,
                      fontSize: 25,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                      height: 1.22,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _homePaletteOf(context).textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        height: 1.48,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (hasProgress) ...[_HeroContinueButton(detail: detail!)],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroContinueButton extends StatelessWidget {
  final String detail;

  const _HeroContinueButton({required this.detail});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _homePaletteOf(context).accent,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _homePaletteOf(context).accentStrong.withValues(alpha: 0.42),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.continueLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.74),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: Colors.white.withValues(alpha: 0.9),
            size: 22,
          ),
        ],
      ),
    );
  }
}

class _TimeBasedGreetingBadge extends StatelessWidget {
  final int hour;

  const _TimeBasedGreetingBadge({required this.hour});

  @override
  Widget build(BuildContext context) {
    final greeting = context.l10n.greetingForHour(hour);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _homePaletteOf(context).panelSoft,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _homePaletteOf(context).border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _homePaletteOf(context).accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 9),
          Text(
            greeting,
            style: AppTextStyles.bodyMedium.copyWith(
              color: _homePaletteOf(context).textSoft,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _LearningActionsSection extends StatelessWidget {
  final VoidCallback onCards;
  final VoidCallback onQuiz;
  final VoidCallback onListening;
  final VoidCallback onBookmarks;
  final GlobalKey savedWordsTileKey;

  const _LearningActionsSection({
    required this.onCards,
    required this.onQuiz,
    required this.onListening,
    required this.onBookmarks,
    required this.savedWordsTileKey,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StudySectionLabel(l10n.startLearning),
        const SizedBox(height: 10),
        _GroupedCard(
          children: [
            _StudyNavRow(
              icon: Icons.style_outlined,
              title: l10n.learnVocabulary,
              subtitle: l10n.startNextWordSet,
              onTap: onCards,
              iconColor: _homePaletteOf(context).accent,
              backgroundColor: _homePaletteOf(context).accentSoft,
            ),
          ],
        ),
        const SizedBox(height: 22),
        _StudySectionLabel(l10n.practice),
        const SizedBox(height: 10),
        _GroupedCard(
          children: [
            _StudyNavRow(
              icon: Icons.quiz_outlined,
              iconColor: _homePaletteOf(context).accent,
              backgroundColor: _homePaletteOf(context).accentSoft,
              title: l10n.takeAQuiz,
              subtitle: l10n.testMeaningReading,
              onTap: onQuiz,
            ),
            _StudyNavRow(
              icon: Icons.hearing_outlined,
              iconColor: _homePaletteOf(context).accent,
              backgroundColor: _homePaletteOf(context).accentSoft,
              title: l10n.practiceListening,
              subtitle: l10n.trainYourEar,
              onTap: onListening,
            ),
          ],
        ),
        const SizedBox(height: 22),
        _StudySectionLabel(l10n.savedWords),
        const SizedBox(height: 10),
        _GroupedCard(
          children: [
            _StudyNavRow(
              key: savedWordsTileKey,
              icon: Icons.bookmark_border_rounded,
              title: l10n.savedWordsRowTitle,
              subtitle: l10n.openYourVocabulary,
              onTap: onBookmarks,
              iconColor: _homePaletteOf(context).accent,
              backgroundColor: _homePaletteOf(context).accentSoft,
            ),
          ],
        ),
      ],
    );
  }
}

class _HomeSecondarySection extends StatelessWidget {
  final String title;
  final Widget child;

  const _HomeSecondarySection({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).width >= 700;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_StudySectionLabel(title), const SizedBox(height: 10), child],
    );

    if (!isTablet) return content;

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: _homeSecondarySectionMaxWidth,
        ),
        child: content,
      ),
    );
  }
}

class _StudySectionLabel extends StatelessWidget {
  final String label;

  const _StudySectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppTextStyles.eyebrow.copyWith(
        color: _homePaletteOf(context).textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        wordSpacing: 1,
        height: 1,
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _homePaletteOf(context).panel,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _homePaletteOf(context).border, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0)
                  Divider(
                    color: _homePaletteOf(context).divider,
                    height: 1,
                    thickness: 1,
                  ),
                children[index],
              ],
            ],
          ),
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
  final Color iconColor;
  final Color backgroundColor;

  const _StudyNavRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.iconColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            _IconTile(
              icon: icon,
              color: iconColor,
              background: backgroundColor,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: _homePaletteOf(context).text,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _homePaletteOf(context).textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: _homePaletteOf(context).textMuted,
              size: 24,
            ),
          ],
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
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(icon, color: color, size: 21),
    );
  }
}

class _WordOfDayCard extends ConsumerWidget {
  final String selectedLevel;
  final AsyncValue<_WordOfDaySnapshot?> wordOfDayAsync;
  final GlobalKey saveButtonKey;
  final VoidCallback onSaved;

  const _WordOfDayCard({
    required this.selectedLevel,
    required this.wordOfDayAsync,
    required this.saveButtonKey,
    required this.onSaved,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = wordOfDayAsync.valueOrNull;
    final l10n = context.l10n;
    if (snapshot != null) {
      final item = snapshot.item;
      final language = ref.watch(meaningLanguageProvider);
      final isBookmarked =
          ref
              .watch(isVocabularyBookmarkedProvider(item.id.toString()))
              .valueOrNull ??
          false;

      return _WordOfDayContent(
        snapshot: snapshot,
        meaningLanguage: language,
        isBookmarked: isBookmarked,
        saveButtonKey: saveButtonKey,
        onBookmarkTap: () {
          if (!isBookmarked) {
            onSaved();
          }
          unawaited(
            ref
                .read(bookmarkNotifierProvider.notifier)
                .toggleBookmark(item.id.toString())
                .catchError((Object _) => false),
          );
        },
      );
    }

    if (wordOfDayAsync.isLoading) {
      return _WordOfDayPlaceholder(
        selectedLevel: selectedLevel,
        title: l10n.loadingTodaysWord,
        subtitle: l10n.syncingVocabularyData,
        icon: Icons.calendar_today_outlined,
      );
    }

    if (wordOfDayAsync.hasError) {
      return _WordOfDayPlaceholder(
        selectedLevel: selectedLevel,
        title: l10n.wordOfTheDay,
        subtitle: l10n.unableToLoadTodaysWord,
        icon: Icons.error_outline_rounded,
      );
    }

    return _WordOfDayPlaceholder(
      selectedLevel: selectedLevel,
      title: l10n.wordOfTheDay,
      subtitle: l10n.vocabularyAfterSync,
      icon: Icons.calendar_today_outlined,
    );
  }
}

class _WordOfDayContent extends StatelessWidget {
  final _WordOfDaySnapshot snapshot;
  final MeaningLanguage meaningLanguage;
  final bool isBookmarked;
  final GlobalKey saveButtonKey;
  final VoidCallback onBookmarkTap;

  const _WordOfDayContent({
    required this.snapshot,
    required this.meaningLanguage,
    required this.isBookmarked,
    required this.saveButtonKey,
    required this.onBookmarkTap,
  });

  @override
  Widget build(BuildContext context) {
    final item = snapshot.item;
    final meaning = _meaningFor(item, meaningLanguage, context.l10n);
    final example = item.exampleSentences.isEmpty
        ? null
        : item.exampleSentences.first;
    final exampleTranslation = example == null
        ? null
        : _exampleTranslationFor(example, meaningLanguage);
    final romaji = RomajiConverter.toRomaji(item.reading);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _homePaletteOf(context).panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _homePaletteOf(context).border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              color: _homePaletteOf(context).wordPanel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _TodayBadge(),
                  const SizedBox(height: 20),
                  Text(
                    item.word,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.kanjiDisplay.copyWith(
                      color: _homePaletteOf(context).text,
                      fontSize: 44,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.reading,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: _homePaletteOf(context).textSoft,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0,
                          height: 1,
                        ),
                      ),
                      if (romaji.trim().isNotEmpty)
                        Text(
                          romaji,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: _homePaletteOf(context).accent,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0,
                            height: 1,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meaning,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: _homePaletteOf(context).text,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                      height: 1.25,
                    ),
                  ),
                  if (example != null) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.only(left: 15),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: _homePaletteOf(context).accentStrong,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            example.japanese,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: _homePaletteOf(context).textSoft,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                              height: 1.35,
                            ),
                          ),
                          if (exampleTranslation != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              exampleTranslation,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: _homePaletteOf(context).textMuted,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Divider(
              color: _homePaletteOf(context).divider,
              height: 1,
              thickness: 1,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  _TagPill(item.partOfSpeech),
                  const SizedBox(width: 10),
                  _TagPill(snapshot.level),
                  const Spacer(),
                  InkWell(
                    key: saveButtonKey,
                    onTap: onBookmarkTap,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: isBookmarked
                                ? _homePaletteOf(context).accent
                                : _homePaletteOf(context).textMuted,
                            size: 22,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            isBookmarked
                                ? context.l10n.saved
                                : context.l10n.save,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: isBookmarked
                                  ? _homePaletteOf(context).accent
                                  : _homePaletteOf(context).textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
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

class _TodayBadge extends StatelessWidget {
  const _TodayBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _homePaletteOf(context).accentSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _homePaletteOf(context).accent.withValues(alpha: 0.42),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_today_outlined,
            color: _homePaletteOf(context).accent,
            size: 15,
          ),
          const SizedBox(width: 8),
          Text(
            context.l10n.todayUpper,
            style: AppTextStyles.bodySmall.copyWith(
              color: _homePaletteOf(context).accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final String label;

  const _TagPill(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _homePaletteOf(context).panelSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label.trim().isEmpty ? context.l10n.wordFallback : label.trim(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodySmall.copyWith(
          color: _homePaletteOf(context).textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

class _WordOfDayPlaceholder extends StatelessWidget {
  final String selectedLevel;
  final String title;
  final String subtitle;
  final IconData icon;

  const _WordOfDayPlaceholder({
    required this.selectedLevel,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _homePaletteOf(context).panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _homePaletteOf(context).border, width: 1),
      ),
      child: Row(
        children: [
          _IconTile(
            icon: icon,
            color: _homePaletteOf(context).accent,
            background: _homePaletteOf(context).accentSoft,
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
                  style: AppTextStyles.titleMedium.copyWith(
                    color: _homePaletteOf(context).text,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$subtitle · $selectedLevel',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: _homePaletteOf(context).textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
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

class _StudyActivityCard extends ConsumerWidget {
  const _StudyActivityCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(_homeActivitySnapshotProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: _homePaletteOf(context).panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _homePaletteOf(context).border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.weeklyStudyMap,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: _homePaletteOf(context).text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                        height: 1.16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.activityPastFourWeeks,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: _homePaletteOf(context).textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        height: 1.18,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _ActivityCountPill(activeDays: activity.activeDays),
            ],
          ),
          const SizedBox(height: 22),
          _ActivityMap(days: activity.days),
        ],
      ),
    );
  }
}

class _ActivityCountPill extends StatelessWidget {
  final int activeDays;

  const _ActivityCountPill({required this.activeDays});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: _homePaletteOf(context).accentSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _homePaletteOf(context).accent.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Text(
        context.l10n.activeDaysLabel(activeDays),
        style: AppTextStyles.titleMedium.copyWith(
          color: _homePaletteOf(context).accent,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
          height: 1,
        ),
      ),
    );
  }
}

class _ActivityWeekdayHeader extends StatelessWidget {
  const _ActivityWeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final labels = context.l10n.weekdayShortLabels;

    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          Expanded(
            child: Center(
              child: Text(
                labels[index],
                style: AppTextStyles.bodySmall.copyWith(
                  color: _homePaletteOf(context).textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          ),
          if (index < labels.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _ActivityMap extends StatelessWidget {
  final List<_ActivityDay> days;

  const _ActivityMap({required this.days});

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).width >= 700;

    return LayoutBuilder(
      builder: (context, constraints) {
        final shouldCapMap =
            isTablet && constraints.maxWidth > _homeActivityMapMaxWidth;

        return Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: shouldCapMap
                  ? _homeActivityMapMaxWidth
                  : constraints.maxWidth,
            ),
            child: Column(
              children: [
                const _ActivityWeekdayHeader(),
                const SizedBox(height: 8),
                _ActivityGrid(days: days),
                const SizedBox(height: 14),
                const _ActivityLegend(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActivityGrid extends StatelessWidget {
  final List<_ActivityDay> days;

  const _ActivityGrid({required this.days});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < 4; row++) ...[
          Row(
            children: [
              for (var col = 0; col < 7; col++) ...[
                Expanded(child: _ActivityCell(day: days[(row * 7) + col])),
                if (col < 6) const SizedBox(width: 6),
              ],
            ],
          ),
          if (row < 3) const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _ActivityCell extends StatelessWidget {
  final _ActivityDay day;

  const _ActivityCell({required this.day});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: day.isActive
              ? _homePaletteOf(context).accentStrong
              : _homePaletteOf(context).inactiveCell,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: day.isToday
                ? _homePaletteOf(context).textSoft
                : Colors.transparent,
            width: day.isToday ? 2 : 0,
          ),
        ),
      ),
    );
  }
}

class _ActivityLegend extends StatelessWidget {
  const _ActivityLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _LegendItem(
          color: _homePaletteOf(context).inactiveCell,
          borderColor: _homePaletteOf(
            context,
          ).textMuted.withValues(alpha: 0.42),
          label: context.l10n.inactive,
        ),
        const SizedBox(width: 16),
        _LegendItem(
          color: _homePaletteOf(context).accentStrong,
          label: context.l10n.active,
        ),
        const SizedBox(width: 16),
        _LegendItem(
          color: Colors.transparent,
          borderColor: _homePaletteOf(context).textSoft,
          label: context.l10n.today,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final Color? borderColor;
  final String label;

  const _LegendItem({
    required this.color,
    required this.label,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: borderColor ?? Colors.transparent,
                width: borderColor == null ? 0 : 1.4,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: _homePaletteOf(context).textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

int _dailyVocabularyOffset(String level, int count) {
  if (count <= 0) return 0;
  final today = _dateOnly(DateTime.now());
  final daySeed = today.difference(_wordOfDayEpoch).inDays;
  return (daySeed + _stableHash(level)) % count;
}

int _stableHash(String text) {
  var hash = 0;
  for (final unit in text.codeUnits) {
    hash = ((hash * 31) + unit) & 0x7fffffff;
  }
  return hash;
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _dateKey(DateTime date) {
  final normalized = _dateOnly(date);
  return '${normalized.year}-${normalized.month}-${normalized.day}';
}

bool _isSameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

String _meaningFor(
  VocabularyItemModel item,
  MeaningLanguage language,
  AppLocalizations l10n,
) {
  final preferred = language == MeaningLanguage.burmese
      ? item.translations.burmese.trim()
      : item.translations.english.trim();
  if (preferred.isNotEmpty) return preferred;

  final fallback = language == MeaningLanguage.burmese
      ? item.translations.english.trim()
      : item.translations.burmese.trim();
  return fallback.isEmpty ? l10n.meaningUnavailable : fallback;
}

String? _exampleTranslationFor(
  ExampleSentenceModel example,
  MeaningLanguage language,
) {
  final preferred = language == MeaningLanguage.burmese
      ? example.burmese.trim()
      : example.english.trim();
  if (preferred.isNotEmpty) return preferred;

  final fallback = language == MeaningLanguage.burmese
      ? example.english.trim()
      : example.burmese.trim();
  return fallback.isEmpty ? null : fallback;
}
