/// Enum for JLPT difficulty levels
enum JlptLevel {
  n5('N5', 'JLPT N5', 1),
  n4('N4', 'JLPT N4', 2),
  n3('N3', 'JLPT N3', 3),
  n2('N2', 'JLPT N2', 4),
  n1('N1', 'JLPT N1', 5);

  const JlptLevel(this.code, this.displayName, this.level);

  /// Short code (e.g., 'N5')
  final String code;

  /// Display name (e.g., 'JLPT N5')
  final String displayName;

  /// Numeric level (1 = easiest, 5 = hardest)
  final int level;
}

/// Enum for card styles
/// Currently supports reveal and absorb study styles.
enum CardStyle {
  revealMode('reveal', 'Reveal Mode'),
  absorbMode('absorb', 'Absorb Mode');

  const CardStyle(this.code, this.displayName);

  /// Code used in data storage (e.g., 'flip')
  final String code;

  /// Display name for UI (e.g., 'Flip Card')
  final String displayName;
}

/// Enum for quiz types
enum QuizType {
  kanjiToHiragana(
    'kanji_to_hiragana',
    'Kanji to Hiragana',
    'Choose the correct hiragana reading for the given kanji',
  ),
  hiraganaToKanji(
    'hiragana_to_kanji',
    'Hiragana to Kanji',
    'Choose the correct kanji for the given hiragana',
  );

  const QuizType(this.code, this.displayName, this.description);

  /// Code used in data storage (e.g., 'kanji_to_hiragana')
  final String code;

  /// Display name for UI (e.g., 'Kanji to Hiragana')
  final String displayName;

  /// Description of the quiz type
  final String description;
}
