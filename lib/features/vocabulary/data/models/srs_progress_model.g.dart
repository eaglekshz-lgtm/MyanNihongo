// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'srs_progress_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SrsProgressModelAdapter extends TypeAdapter<SrsProgressModel> {
  @override
  final int typeId = 11;

  @override
  SrsProgressModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SrsProgressModel(
      vocabularyId: fields[0] as String,
      level: fields[1] as String?,
      wordType: fields[2] as String?,
      srsLevel: fields[3] as int,
      reviewCount: fields[4] as int,
      hardCount: fields[5] as int,
      easyCount: fields[6] as int,
      lastReviewedAt: fields[7] as DateTime?,
      nextReviewAt: fields[8] as DateTime,
      currentIntervalDays: fields[9] as int,
      lastRating: fields[10] as String,
      createdAt: fields[11] as DateTime,
      updatedAt: fields[12] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, SrsProgressModel obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.vocabularyId)
      ..writeByte(1)
      ..write(obj.level)
      ..writeByte(2)
      ..write(obj.wordType)
      ..writeByte(3)
      ..write(obj.srsLevel)
      ..writeByte(4)
      ..write(obj.reviewCount)
      ..writeByte(5)
      ..write(obj.hardCount)
      ..writeByte(6)
      ..write(obj.easyCount)
      ..writeByte(7)
      ..write(obj.lastReviewedAt)
      ..writeByte(8)
      ..write(obj.nextReviewAt)
      ..writeByte(9)
      ..write(obj.currentIntervalDays)
      ..writeByte(10)
      ..write(obj.lastRating)
      ..writeByte(11)
      ..write(obj.createdAt)
      ..writeByte(12)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SrsProgressModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SrsProgressModel _$SrsProgressModelFromJson(Map<String, dynamic> json) =>
    SrsProgressModel(
      vocabularyId: json['vocabularyId'] as String,
      level: json['level'] as String?,
      wordType: json['wordType'] as String?,
      srsLevel: (json['srsLevel'] as num).toInt(),
      reviewCount: (json['reviewCount'] as num).toInt(),
      hardCount: (json['hardCount'] as num).toInt(),
      easyCount: (json['easyCount'] as num).toInt(),
      lastReviewedAt: json['lastReviewedAt'] == null
          ? null
          : DateTime.parse(json['lastReviewedAt'] as String),
      nextReviewAt: DateTime.parse(json['nextReviewAt'] as String),
      currentIntervalDays: (json['currentIntervalDays'] as num).toInt(),
      lastRating: json['lastRating'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$SrsProgressModelToJson(SrsProgressModel instance) =>
    <String, dynamic>{
      'vocabularyId': instance.vocabularyId,
      'level': instance.level,
      'wordType': instance.wordType,
      'srsLevel': instance.srsLevel,
      'reviewCount': instance.reviewCount,
      'hardCount': instance.hardCount,
      'easyCount': instance.easyCount,
      'lastReviewedAt': instance.lastReviewedAt?.toIso8601String(),
      'nextReviewAt': instance.nextReviewAt.toIso8601String(),
      'currentIntervalDays': instance.currentIntervalDays,
      'lastRating': instance.lastRating,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
