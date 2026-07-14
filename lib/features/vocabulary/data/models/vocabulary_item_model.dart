import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'vocabulary_item_model.g.dart';

@HiveType(typeId: 6)
@JsonSerializable()
class ExampleSentenceModel {
  @HiveField(0)
  final String japanese;
  @HiveField(1)
  final String english;
  @HiveField(2)
  final String burmese;

  const ExampleSentenceModel({
    required this.japanese,
    required this.english,
    required this.burmese,
  });

  factory ExampleSentenceModel.fromJson(Map<String, dynamic> json) =>
      _$ExampleSentenceModelFromJson(json);
  Map<String, dynamic> toJson() => _$ExampleSentenceModelToJson(this);
}

@HiveType(typeId: 7)
@JsonSerializable()
class TranslationModel {
  @HiveField(0)
  final String english;
  @HiveField(1)
  final String burmese;

  const TranslationModel({required this.english, required this.burmese});

  factory TranslationModel.fromJson(Map<String, dynamic> json) =>
      _$TranslationModelFromJson(json);
  Map<String, dynamic> toJson() => _$TranslationModelToJson(this);
}

@HiveType(typeId: 2)
@JsonSerializable()
class QuizQuestionModel {
  @HiveField(0)
  final String question;
  @HiveField(1)
  final Map<String, bool> options;

  const QuizQuestionModel({required this.question, required this.options});

  factory QuizQuestionModel.fromJson(Map<String, dynamic> json) =>
      _$QuizQuestionModelFromJson(json);
  Map<String, dynamic> toJson() => _$QuizQuestionModelToJson(this);
}

@HiveType(typeId: 1)
@JsonSerializable(explicitToJson: true)
class QuizDataModel {
  @HiveField(0)
  @JsonKey(name: 'kanji_to_hiragana')
  final QuizQuestionModel? kanjiToHiragana;
  @HiveField(1)
  @JsonKey(name: 'hiragana_to_kanji')
  final QuizQuestionModel? hiraganaToKanji;

  const QuizDataModel({this.kanjiToHiragana, this.hiraganaToKanji});

  factory QuizDataModel.fromJson(Map<String, dynamic> json) =>
      _$QuizDataModelFromJson(json);
  Map<String, dynamic> toJson() => _$QuizDataModelToJson(this);
}

@HiveType(typeId: 0)
@JsonSerializable(explicitToJson: true)
class VocabularyItemModel {
  @HiveField(0)
  final int id;
  @HiveField(1)
  final String word;
  @HiveField(2)
  final String reading;
  @HiveField(3)
  @JsonKey(name: 'part_of_speech')
  final String partOfSpeech;
  @HiveField(4)
  final TranslationModel translations;
  @HiveField(5)
  @JsonKey(name: 'example_sentences')
  final List<ExampleSentenceModel> exampleSentences;
  @HiveField(6)
  final QuizDataModel? quizzes;
  @HiveField(7)
  final String tag;
  @HiveField(8)
  @JsonKey(name: 'category_id')
  final int? categoryId;
  @HiveField(9)
  @JsonKey(name: 'category_code')
  final String? categoryCode;
  @HiveField(10)
  @JsonKey(name: 'category_name')
  final String? categoryName;
  @HiveField(11)
  @JsonKey(name: 'category_tier')
  final String? categoryTier;
  @HiveField(12)
  @JsonKey(name: 'category_rank')
  final int? categoryRank;

  VocabularyItemModel({
    required this.id,
    required this.word,
    required this.reading,
    required this.partOfSpeech,
    required this.translations,
    required this.exampleSentences,
    this.quizzes,
    required this.tag,
    this.categoryId,
    this.categoryCode,
    this.categoryName,
    this.categoryTier,
    this.categoryRank,
  });

  factory VocabularyItemModel.fromJson(Map<String, dynamic> json) =>
      _$VocabularyItemModelFromJson(json);
  factory VocabularyItemModel.fromCategoryJoinJson(Map<String, dynamic> json) {
    final rawWord = json['japanese_words'];
    final rawCategory = json['categories'];
    final wordJson = rawWord is Map<String, dynamic>
        ? Map<String, dynamic>.from(rawWord)
        : Map<String, dynamic>.from(json);
    final categoryJson = rawCategory is Map<String, dynamic>
        ? rawCategory
        : const <String, dynamic>{};

    wordJson['category_id'] = json['category_id'] ?? categoryJson['id'];
    wordJson['category_code'] = categoryJson['code'];
    wordJson['category_name'] = categoryJson['name'];
    wordJson['category_tier'] = categoryJson['tier'];
    wordJson['category_rank'] = json['rank'];

    return VocabularyItemModel.fromJson(wordJson);
  }

  String get displayCategory => categoryName ?? partOfSpeech;

  Map<String, dynamic> toJson() => _$VocabularyItemModelToJson(this);
}

class SafeExampleSentenceModelAdapter
    extends TypeAdapter<ExampleSentenceModel> {
  @override
  final int typeId = 6;

  @override
  ExampleSentenceModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    return ExampleSentenceModel(
      japanese: _asString(fields[0]),
      english: _asString(fields[1]),
      burmese: _asString(fields[2]),
    );
  }

  @override
  void write(BinaryWriter writer, ExampleSentenceModel obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.japanese)
      ..writeByte(1)
      ..write(obj.english)
      ..writeByte(2)
      ..write(obj.burmese);
  }
}

class SafeTranslationModelAdapter extends TypeAdapter<TranslationModel> {
  @override
  final int typeId = 7;

  @override
  TranslationModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    return TranslationModel(
      english: _asString(fields[0]),
      burmese: _asString(fields[1]),
    );
  }

  @override
  void write(BinaryWriter writer, TranslationModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.english)
      ..writeByte(1)
      ..write(obj.burmese);
  }
}

class SafeQuizQuestionModelAdapter extends TypeAdapter<QuizQuestionModel> {
  @override
  final int typeId = 2;

  @override
  QuizQuestionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    final rawQuestion = fields[0];
    final rawOptions = fields[1];

    return QuizQuestionModel(
      question: rawQuestion is String ? rawQuestion : '',
      options: _readOptions(rawOptions),
    );
  }

  @override
  void write(BinaryWriter writer, QuizQuestionModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.question)
      ..writeByte(1)
      ..write(obj.options);
  }

  Map<String, bool> _readOptions(Object? value) {
    if (value is! Map) return const {};

    final options = <String, bool>{};
    for (final entry in value.entries) {
      final key = entry.key?.toString();
      final rawValue = entry.value;
      if (key == null) continue;

      if (rawValue is bool) {
        options[key] = rawValue;
      } else if (rawValue is String) {
        options[key] = rawValue.toLowerCase() == 'true';
      }
    }
    return options;
  }
}

class SafeQuizDataModelAdapter extends TypeAdapter<QuizDataModel> {
  @override
  final int typeId = 1;

  @override
  QuizDataModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    return QuizDataModel(
      kanjiToHiragana: _readQuestion(fields[0]),
      hiraganaToKanji: _readQuestion(fields[1]),
    );
  }

  @override
  void write(BinaryWriter writer, QuizDataModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.kanjiToHiragana)
      ..writeByte(1)
      ..write(obj.hiraganaToKanji);
  }

  QuizQuestionModel? _readQuestion(Object? value) {
    if (value is QuizQuestionModel) return value;
    return null;
  }
}

class SafeVocabularyItemModelAdapter extends TypeAdapter<VocabularyItemModel> {
  @override
  final int typeId = 0;

  @override
  VocabularyItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    return VocabularyItemModel(
      id: _asInt(fields[0]),
      word: _asString(fields[1]),
      reading: _asString(fields[2]),
      partOfSpeech: _asString(fields[3], fallback: 'unknown'),
      translations: _readTranslation(fields[4]),
      exampleSentences: _readExampleSentences(fields[5]),
      quizzes: fields[6] is QuizDataModel ? fields[6] as QuizDataModel : null,
      tag: _asString(fields[7], fallback: 'N5').toUpperCase(),
      categoryId: _asNullableInt(fields[8]),
      categoryCode: _asNullableString(fields[9]),
      categoryName: _asNullableString(fields[10]),
      categoryTier: _asNullableString(fields[11]),
      categoryRank: _asNullableInt(fields[12]),
    );
  }

  @override
  void write(BinaryWriter writer, VocabularyItemModel obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.word)
      ..writeByte(2)
      ..write(obj.reading)
      ..writeByte(3)
      ..write(obj.partOfSpeech)
      ..writeByte(4)
      ..write(obj.translations)
      ..writeByte(5)
      ..write(obj.exampleSentences)
      ..writeByte(6)
      ..write(obj.quizzes)
      ..writeByte(7)
      ..write(obj.tag)
      ..writeByte(8)
      ..write(obj.categoryId)
      ..writeByte(9)
      ..write(obj.categoryCode)
      ..writeByte(10)
      ..write(obj.categoryName)
      ..writeByte(11)
      ..write(obj.categoryTier)
      ..writeByte(12)
      ..write(obj.categoryRank);
  }

  TranslationModel _readTranslation(Object? value) {
    if (value is TranslationModel) return value;
    if (value is Map) {
      return TranslationModel(
        english: _asString(value['english'] ?? value[0]),
        burmese: _asString(value['burmese'] ?? value[1]),
      );
    }
    final text = _asString(value);
    return TranslationModel(english: text, burmese: text);
  }

  List<ExampleSentenceModel> _readExampleSentences(Object? value) {
    if (value is! List) return const [];

    return value.whereType<ExampleSentenceModel>().toList();
  }
}

String _asString(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  if (value is String) return value;
  return value.toString();
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _asNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String? _asNullableString(Object? value) {
  if (value == null) return null;
  final string = value.toString();
  return string.isEmpty ? null : string;
}
