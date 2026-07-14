/// Arguments for ListeningModePage.
class ListeningModeArgs {
  final String level;
  final int numberOfQuestions;
  final int? availableWordCount;

  const ListeningModeArgs({
    required this.level,
    this.numberOfQuestions = 10,
    this.availableWordCount,
  });
}
