import 'package:flutter/foundation.dart';

import 'entity.dart';
import 'item_photo.dart';
import 'nfc_entity.dart';

/// Якорь — сущность с необязательным NFC-кодом и соседними якорями.
///
/// Якорь задаёт район: на него ссылаются коробки, а вещь может быть привязана
/// прямо к якорю, если коробка неизвестна. Соседство симметрично: если A сосед B,
/// то и B сосед A.
@immutable
class Anchor extends NfcEntity {
  const Anchor({
    required super.id,
    required super.name,
    required super.createdAt,
    required super.updatedAt,
    required super.nfcUid,
    super.description = '',
    super.photos = const <ItemPhoto>[],
    this.neighborIds = const <String>[],
  });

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
  Anchor withNfcUid(String? nfcUid) =>
      copyWith(nfcUid: nfcUid, clearNfcUid: nfcUid == null);

  @override
  Anchor withText({String? name, String? description}) =>
      copyWith(name: name, description: description);
}
