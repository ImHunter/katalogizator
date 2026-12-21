import 'package:flutter/foundation.dart';

import 'entity.dart';
import 'item_photo.dart';
import 'nfc_entity.dart';

/// Коробка — сущность с необязательным NFC-кодом и ссылкой на якорь.
///
/// Коробка без якоря допустима: в каталоге она попадает в уровень «Без якоря».
@immutable
class Box extends NfcEntity {
  const Box({
    required super.id,
    required super.name,
    required super.createdAt,
    required super.updatedAt,
    required super.nfcUid,
    this.anchorId,
    super.description = '',
    super.photos = const <ItemPhoto>[],
  });

  /// Якорь коробки; `null` — коробка без якоря.
  final String? anchorId;

  Box copyWith({
    String? name,
    String? description,
    String? nfcUid,
    bool clearNfcUid = false,
    String? anchorId,
    bool clearAnchor = false,
    List<ItemPhoto>? photos,
    DateTime? updatedAt,
  }) {
    return Box(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      nfcUid: clearNfcUid ? null : (nfcUid ?? this.nfcUid),
      anchorId: clearAnchor ? null : (anchorId ?? this.anchorId),
      photos: photos ?? this.photos,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  EntityKind get kind => EntityKind.box;

  @override
  bool get hasCatalog => true;

  @override
  bool get canBecomeAnchor => true;

  @override
  Box withPhotos(List<ItemPhoto> photos) => copyWith(photos: photos);

  @override
  Box withNfcUid(String? nfcUid) =>
      copyWith(nfcUid: nfcUid, clearNfcUid: nfcUid == null);

  @override
  Box withText({String? name, String? description}) =>
      copyWith(name: name, description: description);
}
