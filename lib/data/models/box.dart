import 'package:flutter/foundation.dart';

import 'entity.dart';
import 'item_photo.dart';

/// Коробка — сущность с NFC-кодом и необязательной ссылкой на якорь.
///
/// Коробка без якоря допустима: в каталоге она попадает в уровень «Без якоря».
@immutable
class Box extends Entity {
  const Box({
    required super.id,
    required super.name,
    required super.createdAt,
    required super.updatedAt,
    required this.nfcUid,
    this.anchorId,
    super.description = '',
    super.photos = const <ItemPhoto>[],
  });

  /// UID физической метки. Уникален среди якорей и коробок.
  final String nfcUid;

  /// Якорь коробки; `null` — коробка без якоря.
  final String? anchorId;

  Box copyWith({
    String? name,
    String? description,
    String? nfcUid,
    String? anchorId,
    bool clearAnchor = false,
    List<ItemPhoto>? photos,
    DateTime? updatedAt,
  }) {
    return Box(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      nfcUid: nfcUid ?? this.nfcUid,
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
  Box withText({String? name, String? description}) =>
      copyWith(name: name, description: description);
}
