/// Arguments for LearningModeConfigPage
class LearningModeConfigArgs {
  final String level;
  final String? wordType;
  final String? studyFlow;

  const LearningModeConfigArgs({
    required this.level,
    this.wordType,
    this.studyFlow,
  });
}
