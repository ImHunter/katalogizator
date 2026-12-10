import 'package:flutter/foundation.dart';

import 'item_photo.dart';

/// Вещь — единица каталога (пара обуви или другой предмет).
///
/// Хранит название, описание, фотографии и набор тегов. Ссылается на метку
/// коробки; ссылку можно сменить или снять — коробки как отдельной сущности нет.
///
/// Фотография по умолчанию — **первая в списке** [photos].
@immutable
class Item {
  const Item({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.boxTagId,
    this.description = '',
    this.photos = const <ItemPhoto>[],
    this.tagIds = const <String>[],
  });

  final String id;

  /// Название: «Кроссовки белые».
  final String name;

  /// Опциональное описание.
  final String description;

  /// Метка коробки, в которой лежит вещь. `null` — метка не назначена.
  final String? boxTagId;

  /// Фотографии вещи. Первая — основная.
  final List<ItemPhoto> photos;

  /// Теги вещи: не более одного значения каждого вида.
  final List<String> tagIds;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Фотография по умолчанию — первая в массиве; `null`, если фото нет.
  ItemPhoto? get defaultPhoto => photos.isEmpty ? null : photos.first;

  Item copyWith({
    String? name,
    String? description,
    String? boxTagId,
    bool clearBoxTag = false,
    List<ItemPhoto>? photos,
    List<String>? tagIds,
    DateTime? updatedAt,
  }) {
    return Item(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      boxTagId: clearBoxTag ? null : (boxTagId ?? this.boxTagId),
      photos: photos ?? this.photos,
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
      'boxTagId': boxTagId,
      'photos': photos.map((ItemPhoto photo) => photo.toJson()).toList(),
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
      boxTagId: json['boxTagId'] as String?,
      photos: rawPhotos == null
          ? const <ItemPhoto>[]
          : rawPhotos
              .map((dynamic e) =>
                  ItemPhoto.fromJson(e as Map<String, dynamic>))
              .toList(growable: false),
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
