import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'srs_progress_model.g.dart';

@HiveType(typeId: 11)
@JsonSerializable()
class SrsProgressModel {
  @HiveField(0)
  final String vocabularyId;

  @HiveField(1)
  final String? level;

  @HiveField(2)
  final String? wordType;

  @HiveField(3)
  final int srsLevel;

  @HiveField(4)
  final int reviewCount;

  @HiveField(5)
  final int hardCount;

  @HiveField(6)
  final int easyCount;

  @HiveField(7)
  final DateTime? lastReviewedAt;

  @HiveField(8)
  final DateTime nextReviewAt;

  @HiveField(9)
  final int currentIntervalDays;

  @HiveField(10)
  final String lastRating;

  @HiveField(11)
  final DateTime createdAt;

  @HiveField(12)
  final DateTime updatedAt;

  const SrsProgressModel({
    required this.vocabularyId,
    this.level,
    this.wordType,
    required this.srsLevel,
    required this.reviewCount,
    required this.hardCount,
    required this.easyCount,
    this.lastReviewedAt,
    required this.nextReviewAt,
    required this.currentIntervalDays,
    required this.lastRating,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SrsProgressModel.newWord({
    required String vocabularyId,
    String? level,
    String? wordType,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return SrsProgressModel(
      vocabularyId: vocabularyId,
      level: level,
      wordType: wordType,
      srsLevel: 0,
      reviewCount: 0,
      hardCount: 0,
      easyCount: 0,
      lastReviewedAt: null,
      nextReviewAt: timestamp,
      currentIntervalDays: 0,
      lastRating: 'new',
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  factory SrsProgressModel.fromJson(Map<String, dynamic> json) =>
      _$SrsProgressModelFromJson(json);

  Map<String, dynamic> toJson() => _$SrsProgressModelToJson(this);

  bool isDue(DateTime now) => !nextReviewAt.isAfter(now);

  SrsProgressModel copyWith({
    String? vocabularyId,
    String? level,
    String? wordType,
    int? srsLevel,
    int? reviewCount,
    int? hardCount,
    int? easyCount,
    DateTime? lastReviewedAt,
    DateTime? nextReviewAt,
    int? currentIntervalDays,
    String? lastRating,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SrsProgressModel(
      vocabularyId: vocabularyId ?? this.vocabularyId,
      level: level ?? this.level,
      wordType: wordType ?? this.wordType,
      srsLevel: srsLevel ?? this.srsLevel,
      reviewCount: reviewCount ?? this.reviewCount,
      hardCount: hardCount ?? this.hardCount,
      easyCount: easyCount ?? this.easyCount,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      currentIntervalDays: currentIntervalDays ?? this.currentIntervalDays,
      lastRating: lastRating ?? this.lastRating,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
