import 'package:flutter/foundation.dart';

import 'entity.dart';
import 'item_photo.dart';

/// Якорь — сущность с необязательным NFC-кодом и соседними якорями.
///
/// Якорь задаёт район: на него ссылаются коробки, а вещь может быть привязана
/// прямо к якорю, если коробка неизвестна. Соседство симметрично: если A сосед B,
/// то и B сосед A.
@immutable
class Anchor extends Entity {
  const Anchor({
    required super.id,
    required super.name,
    required super.createdAt,
    required super.updatedAt,
    required this.nfcUid,
    super.description = '',
    super.photos = const <ItemPhoto>[],
    this.neighborIds = const <String>[],
  });

  /// UID физической метки; `null` — якорь без метки.
  ///
  /// Заданный код уникален среди якорей и коробок.
  final String? nfcUid;

  /// Соседние якоря. Связь симметрична.
  final List<String> neighborIds;

  Anchor copyWith({
    String? name,
    String? description,
    String? nfcUid,
    bool clearNfcUid = false,
    List<String>? neighborIds,
    List<ItemPhoto>? photos,
    DateTime? updatedAt,
  }) {
    return Anchor(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      nfcUid: clearNfcUid ? null : (nfcUid ?? this.nfcUid),
      neighborIds: neighborIds ?? this.neighborIds,
      photos: photos ?? this.photos,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  EntityKind get kind => EntityKind.anchor;

  @override
  bool get hasCatalog => true;

  @override
  bool get canBecomeBox => true;

  @override
  bool get canHaveNeighbors => true;

  @override
  Anchor withPhotos(List<ItemPhoto> photos) => copyWith(photos: photos);

  @override
  Anchor withText({String? name, String? description}) =>
      copyWith(name: name, description: description);
}
