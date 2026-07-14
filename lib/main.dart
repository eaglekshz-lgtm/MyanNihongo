import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/localization/app_language_provider.dart';
import 'core/localization/app_localizations.dart';
import 'core/providers/app_theme_provider.dart';
import 'core/routes/route_names.dart';
import 'core/routes/app_routes.dart';
import 'core/utils/logger.dart';
import 'core/config/supabase_config.dart';
import 'core/widgets/brand_mark.dart';
import 'core/widgets/premium_surface.dart';
import 'core/widgets/responsive_text_scaler.dart';
import 'features/vocabulary/data/models/vocabulary_item_model.dart';
import 'features/vocabulary/data/models/user_progress_model.dart';
import 'features/vocabulary/data/models/block_progress_model.dart';
import 'features/vocabulary/data/models/bookmark_model.dart';
import 'features/vocabulary/data/models/user_streak_model.dart';
import 'features/vocabulary/data/models/system_update_model.dart';

void main() async {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Enable colored logs (uncomment if running in terminal that supports ANSI colors)
  // Most IDE debug consoles don't support colors, so keep this commented by default
  AppLogger.enableColors = true;

  try {
    await _initializeApp();
    runApp(const ProviderScope(child: MyanNihongoApp()));
  } catch (e, stackTrace) {
    AppLogger.error(
      'Critical error during app initialization',
      tag: 'Main',
      error: e,
      stackTrace: stackTrace,
    );

    // Run app with error screen
    runApp(
      MaterialApp(
        theme: AppTheme.premiumTheme,
        home: AppInitializationErrorScreen(error: e.toString()),
      ),
    );
  }
}

/// Initialize Hive and register adapters
Future<void> _initializeApp() async {
  try {
    await _loadEnvironmentVariables();

    // Initialize Supabase (only if configured)
    if (SupabaseConfig.isConfigured) {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        anonKey: SupabaseConfig.supabaseAnonKey,
      );
      AppLogger.info('Supabase initialized', 'Main');
    } else {
      AppLogger.warning(
        'Supabase not configured - remote data sync will be disabled',
        'Main',
      );
    }

    // Initialize Hive
    await Hive.initFlutter();

    // Register Hive adapters
    Hive.registerAdapter(SafeVocabularyItemModelAdapter());
    Hive.registerAdapter(UserProgressModelAdapter());
    Hive.registerAdapter(BlockProgressModelAdapter());
    Hive.registerAdapter(BookmarkModelAdapter());
    Hive.registerAdapter(SafeQuizDataModelAdapter());
    Hive.registerAdapter(SafeQuizQuestionModelAdapter());
    Hive.registerAdapter(SafeExampleSentenceModelAdapter());
    Hive.registerAdapter(SafeTranslationModelAdapter());
    Hive.registerAdapter(UserStreakModelAdapter());
    Hive.registerAdapter(SystemUpdateModelAdapter());

    // Open preferences first so vocabulary cache recovery can clear stale
    // level indexes without touching user study progress.
    final preferencesBox = await Hive.openBox<dynamic>(
      AppConstants.appPreferencesBoxName,
    );

    await _openVocabularyBoxWithRecovery(preferencesBox);

    // Open the remaining boxes with error handling. These hold user data and
    // should not be cleared when only the vocabulary cache is incompatible.
    await Future.wait([
      Hive.openBox<UserProgressModel>(AppConstants.userProgressBoxName),
      Hive.openBox<BlockProgressModel>(AppConstants.blockProgressBoxName),
      Hive.openBox<BookmarkModel>(AppConstants.bookmarksBoxName),
      Hive.openBox<UserStreakModel>(AppConstants.userStreakBoxName),
      Hive.openBox<SystemUpdateModel>(AppConstants.systemUpdateBoxName),
    ]);

    AppLogger.info('App initialization completed successfully', 'Hive');
  } catch (e) {
    AppLogger.error('Error during app initialization', tag: 'Hive', error: e);
    rethrow;
  }
}

Future<void> _loadEnvironmentVariables() async {
  try {
    await dotenv.load(fileName: '.env');
    AppLogger.info('Environment variables loaded', 'Main');
  } catch (e) {
    AppLogger.warning(
      'No bundled .env found. Falling back to --dart-define configuration.',
      'Main',
    );
  }
}

Future<void> _openVocabularyBoxWithRecovery(Box<dynamic> preferencesBox) async {
  try {
    await Hive.openLazyBox<VocabularyItemModel>(AppConstants.vocabularyBoxName);
  } catch (error, stackTrace) {
    AppLogger.warning(
      'Vocabulary cache is incompatible and will be rebuilt: $error',
      'Hive',
    );
    AppLogger.debug('Vocabulary cache open failure stack: $stackTrace', 'Hive');

    await Hive.deleteBoxFromDisk(AppConstants.vocabularyBoxName);
    await _clearVocabularyLevelIndexes(preferencesBox);

    await Hive.openLazyBox<VocabularyItemModel>(AppConstants.vocabularyBoxName);
  }
}

Future<void> _clearVocabularyLevelIndexes(Box<dynamic> preferencesBox) async {
  final indexKeys = preferencesBox.keys
      .where(
        (key) => key is String && key.startsWith('vocabulary_level_index_'),
      )
      .toList();

  if (indexKeys.isEmpty) return;
  await preferencesBox.deleteAll(indexKeys);
}

class MyanNihongoApp extends ConsumerWidget {
  const MyanNihongoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appThemeMode = ref.watch(appThemeModeProvider);
    final appLanguage = ref.watch(appLanguageProvider);
    final appLocalizations = AppLocalizations(appLanguage);

    return MaterialApp(
      title: appLocalizations.appTitle,
      theme: AppTheme.premiumLightTheme,
      darkTheme: AppTheme.premiumTheme,
      themeMode: appThemeMode.materialThemeMode,
      debugShowCheckedModeBanner: false,
      // Use home for splash screen
      home: const SplashScreen(),
      // Named routes configuration
      onGenerateRoute: AppRoutes.onGenerateRoute,
      builder: (context, child) {
        final baseTextStyle =
            Theme.of(context).textTheme.bodyMedium ?? AppTheme.bodyMedium;

        return DefaultTextStyle.merge(
          style: baseTextStyle.copyWith(
            fontFamily: AppTheme.interFontFamily,
            fontFamilyFallback: AppTheme.appFontFallback,
          ),
          child: AppLocalizationsScope(
            localizations: appLocalizations,
            child: ResponsiveTextScaler(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}

/// Splash screen that initializes the app and shows loading state
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  void _initializeApp() {
    _navigationTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(RouteNames.home);
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const BrandMark(size: 104, showMonogram: true, borderRadius: 28),
            const SizedBox(height: 24),
            Text(
              'MyanNihongo',
              style: AppTheme.headlineLarge.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.appTagline,
              style: AppTheme.titleMedium.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 48),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                homePremiumPaletteOf(context).accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Error screen shown when app fails to initialize
class AppInitializationErrorScreen extends StatelessWidget {
  const AppInitializationErrorScreen({super.key, required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 80,
                color: colorScheme.error,
              ),
              const SizedBox(height: 24),
              Text(
                context.l10n.appInitializationFailed,
                style: AppTheme.titleLarge.copyWith(
                  color: colorScheme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.appInitializationErrorMessage,
                style: AppTheme.bodyMedium.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              if (kDebugMode) ...[
                const SizedBox(height: 8),
                Text(
                  context.l10n.errorDetails(error),
                  style: AppTheme.bodySmall.copyWith(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
