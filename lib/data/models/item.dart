import 'package:flutter/foundation.dart';

import 'item_photo.dart';

/// Вещь — единица каталога (пара обуви или другой предмет).
///
/// Всегда лежит ровно в одной коробке. Хранит название, описание, фотографии
/// (у каждой своё описание) и набор тегов.
@immutable
class Item {
  const Item({
    required this.id,
    required this.name,
    required this.boxId,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.photos = const <ItemPhoto>[],
    this.defaultPhotoPath,
    this.tagIds = const <String>[],
  });

  final String id;

  /// Название: «Кроссовки белые».
  final String name;

  /// Опциональное описание.
  final String description;

  /// Текущая коробка. Обязательна.
  final String boxId;

  /// Фотографии вещи в порядке добавления.
  final List<ItemPhoto> photos;

  /// Путь к фотографии по умолчанию. `null`, если фотографий нет.
  final String? defaultPhotoPath;

  /// Теги вещи: не более одного значения каждого вида.
  final List<String> tagIds;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Фотография по умолчанию; при её отсутствии — первая добавленная.
  ItemPhoto? get defaultPhoto {
    if (photos.isEmpty) {
      return null;
    }
    for (final ItemPhoto photo in photos) {
      if (photo.path == defaultPhotoPath) {
        return photo;
      }
    }
    return photos.first;
  }

  Item copyWith({
    String? name,
    String? description,
    String? boxId,
    List<ItemPhoto>? photos,
    String? defaultPhotoPath,
    bool clearDefaultPhoto = false,
    List<String>? tagIds,
    DateTime? updatedAt,
  }) {
    return Item(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      boxId: boxId ?? this.boxId,
      photos: photos ?? this.photos,
      defaultPhotoPath:
          clearDefaultPhoto ? null : (defaultPhotoPath ?? this.defaultPhotoPath),
      tagIds: tagIds ?? this.tagIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'boxId': boxId,
      'photos': photos.map((ItemPhoto photo) => photo.toJson()).toList(),
      'defaultPhotoPath': defaultPhotoPath,
      'tagIds': tagIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Item.fromJson(Map<String, dynamic> json) {
    final List<dynamic>? rawPhotos = json['photos'] as List<dynamic>?;
    final List<dynamic>? rawTags = json['tagIds'] as List<dynamic>?;
    return Item(
      id: json['id'] as String,
      name: json['name'] as String,
      description: (json['description'] as String?) ?? '',
      boxId: json['boxId'] as String,
      photos: rawPhotos == null
          ? const <ItemPhoto>[]
          : rawPhotos
              .map((dynamic e) =>
                  ItemPhoto.fromJson(e as Map<String, dynamic>))
              .toList(growable: false),
      defaultPhotoPath: json['defaultPhotoPath'] as String?,
      tagIds: rawTags == null
          ? const <String>[]
          : rawTags.map((dynamic e) => e as String).toList(growable: false),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Item && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}
