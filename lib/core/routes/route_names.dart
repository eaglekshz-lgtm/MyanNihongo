/// Route names for the application
/// This class contains all route constants used for navigation
class RouteNames {
  // Private constructor to prevent instantiation
  RouteNames._();

  // Root routes
  static const String home = '/home';

  // Vocabulary routes
  static const String learningModeConfig = '/cards';
  static const String vocabularyLearning = '/cards/practice';
  static const String vocabularyQuiz = '/vocabulary-quiz';
  static const String bookmarkedVocabulary = '/bookmarked-vocabulary';
  static const String listeningSetup = '/listening-setup';
  static const String listeningMode = '/listening-mode';

  // Quiz routes
  static const String quizSetup = '/quiz-setup';
  static const String quizResult = '/quiz-result';
}
