import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';
import '../../data/providers/vocabulary_quiz_controller.dart';
import '../../domain/models/quiz_result_args.dart';
import '../../domain/models/vocabulary_quiz_args.dart';
import '../widgets/quiz_result_widgets.dart';

class QuizResultPage extends ConsumerStatefulWidget {
  const QuizResultPage({super.key});

  @override
  ConsumerState<QuizResultPage> createState() => _QuizResultPageState();
}

class _QuizResultPageState extends ConsumerState<QuizResultPage>
    with SingleTickerProviderStateMixin {
  static const _passingScore = 70;
  static const _defaultTotalQuestions = 10;

  int _totalQuestions = _defaultTotalQuestions;
  int _correctAnswers = 0;
  String? _level;
  VocabularyQuizArgs? _retryArgs;
  bool _hasLoadedArgs = false;

  late final AnimationController _controller;
  late final ScrollController _scrollController;
  late final Animation<double> _scoreAnimation;
  late final Animation<double> _fadeAnimation;

  int get _scorePercentage {
    if (_totalQuestions <= 0) return 0;
    return (_correctAnswers / _totalQuestions * 100).round();
  }

  bool get _isPassed => _scorePercentage >= _passingScore;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _scrollController = ScrollController();

    _scoreAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 1.0, curve: Curves.easeIn),
      ),
    );

    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasLoadedArgs) return;

    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    final args = routeArgs is QuizResultArgs ? routeArgs : null;
    _totalQuestions = args?.totalQuestions ?? _defaultTotalQuestions;
    _correctAnswers = args?.correctAnswers ?? 0;
    _level = args?.level;
    _retryArgs = args?.retryArgs;
    _hasLoadedArgs = true;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: AppTheme.interFontFamily,
          fontFamilyFallback: AppTheme.appFontFallback,
        ),
      ),
      child: Scaffold(
        backgroundColor: context.premiumColors.ink,
        appBar: AppBar(
          title: Text(context.l10n.testResult),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: context.l10n.close,
            onPressed: _backToQuizSetup,
          ),
        ),
        body: PremiumAtmosphere(
          child: SafeArea(
            child: Column(
              children: [
                // Content
                Expanded(child: _buildScrollableContent()),
                // Action bar
                QuizResultActionBar(
                  animation: _fadeAnimation,
                  onRetakeQuiz: _retryQuiz,
                  onBackToSetup: _backToQuizSetup,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScrollableContent() {
    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      radius: const Radius.circular(999),
      thickness: 3,
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QuizResultScoreCircle(
                  animation: _scoreAnimation,
                  scorePercentage: _scorePercentage,
                  isPassed: _isPassed,
                  correctAnswers: _correctAnswers,
                  totalQuestions: _totalQuestions,
                ),
                const SizedBox(height: 14),
                QuizResultInsightsHeader(animation: _fadeAnimation),
                const SizedBox(height: 8),
                QuizResultStatistics(
                  animation: _fadeAnimation,
                  scorePercentage: _scorePercentage,
                  isPassed: _isPassed,
                  level: _level,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _retryQuiz() {
    final retryArgs = _retryArgs;
    if (retryArgs == null) {
      _backToQuizSetup();
      return;
    }

    final config = VocabularyQuizConfig.fromArgs(retryArgs);
    ref.read(vocabularyQuizControllerProvider(config).notifier).restartQuiz();

    Navigator.pushReplacementNamed(
      context,
      RouteNames.vocabularyQuiz,
      arguments: retryArgs,
    );
  }

  void _backToQuizSetup() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }

    Navigator.pushReplacementNamed(context, RouteNames.quizSetup);
  }
}
