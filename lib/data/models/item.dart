import 'package:flutter/foundation.dart';

import 'entity.dart';
import 'item_photo.dart';

/// Вещь — сущность каталога (пара обуви или другой предмет).
///
/// Ссылается на коробку **или** на якорь: поля взаимоисключающие. Если коробка
/// известна, якорь вещи — это якорь коробки (вычисляемое значение); в поле
/// [anchorId] хранится только ручной якорь для вещи без коробки. Теги есть
/// только у вещи.
@immutable
class Item extends Entity {
  const Item({
    required super.id,
    required super.name,
    required super.createdAt,
    required super.updatedAt,
    super.description = '',
    super.photos = const <ItemPhoto>[],
    this.boxId,
    this.anchorId,
    this.tagIds = const <String>[],
  });

  /// Коробка, в которой лежит вещь. Взаимоисключающе с [anchorId].
  final String? boxId;

  /// Якорь, если вещь привязана только к району. Взаимоисключающе с [boxId].
  final String? anchorId;

  /// Теги вещи: не более одного значения каждого вида.
  @override
  final List<String> tagIds;

  Item copyWith({
    String? name,
    String? description,
    String? boxId,
    bool clearBox = false,
    String? anchorId,
    bool clearAnchor = false,
    List<ItemPhoto>? photos,
    List<String>? tagIds,
    DateTime? updatedAt,
  }) {
    return Item(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      boxId: clearBox ? null : (boxId ?? this.boxId),
      anchorId: clearAnchor ? null : (anchorId ?? this.anchorId),
      photos: photos ?? this.photos,
      tagIds: tagIds ?? this.tagIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  EntityKind get kind => EntityKind.item;

  @override
  Item withPhotos(List<ItemPhoto> photos) => copyWith(photos: photos);

  @override
  Item withText({String? name, String? description}) =>
      copyWith(name: name, description: description);
}
