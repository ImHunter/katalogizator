import 'package:flutter/foundation.dart';

/// Пара обуви — единица каталога.
///
/// Всегда лежит ровно в одной коробке. Хранит название, одно фото и набор тегов.
@immutable
class ShoePair {
  const ShoePair({
    required this.id,
    required this.name,
    required this.boxId,
    required this.createdAt,
    required this.updatedAt,
    this.photoPath,
    this.tagIds = const <String>[],
  });

  /// Внутренний идентификатор.
  final String id;

  /// Название или модель: «Кроссовки белые».
  final String name;

  /// Текущая коробка. Обязательна.
  final String boxId;

  /// Локальный путь к фотографии.
  final String? photoPath;

  /// Теги пары. Их может быть несколько, в том числе из разных видов.
  final List<String> tagIds;

  final DateTime createdAt;
  final DateTime updatedAt;

  ShoePair copyWith({
    String? name,
    String? boxId,
    String? photoPath,
    bool clearPhoto = false,
    List<String>? tagIds,
    DateTime? updatedAt,
  }) {
    return ShoePair(
      id: id,
      name: name ?? this.name,
      boxId: boxId ?? this.boxId,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      tagIds: tagIds ?? this.tagIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'boxId': boxId,
      'photoPath': photoPath,
      'tagIds': tagIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ShoePair.fromJson(Map<String, dynamic> json) {
    final List<dynamic>? rawTags = json['tagIds'] as List<dynamic>?;
    return ShoePair(
      id: json['id'] as String,
      name: json['name'] as String,
      boxId: json['boxId'] as String,
      photoPath: json['photoPath'] as String?,
      tagIds: rawTags == null
          ? const <String>[]
          : rawTags.map((dynamic e) => e as String).toList(growable: false),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ShoePair && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
