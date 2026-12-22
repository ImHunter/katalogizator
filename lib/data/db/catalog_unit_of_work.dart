import 'dart:typed_data';

import '../models/anchor.dart' as models;
import '../models/box.dart' as models;
import '../models/entity.dart' as models;
import '../models/item.dart' as models;
import '../models/item_photo.dart' as models;
import '../models/tag.dart' as models;
import '../models/tag_type.dart' as models;
import 'app_database.dart';
import 'catalog_data.dart';
import 'catalog_repositories.dart';

/// Нарушение целостности снимка каталога при записи.
class CatalogIntegrityException implements Exception {
  const CatalogIntegrityException(this.message);

  final String message;

  @override
  String toString() => 'CatalogIntegrityException: $message';
}

/// Применяет разницу между двумя снимками каталога к базе данных.
///
/// Пишутся только добавленные, изменённые и удалённые записи; вся операция
/// выполняется одной транзакцией. Модели каталога остаются чистыми: о базе
/// знают только репозитории и этот Unit of Work.
class CatalogUnitOfWork {
  CatalogUnitOfWork(this._db)
    : _anchors = AnchorRepository(_db),
      _boxes = BoxRepository(_db),
      _items = ItemRepository(_db),
      _photos = PhotoRepository(_db),
      _tags = TagRepository(_db),
      _nfcTags = NfcTagRepository(_db);

  final AppDatabase _db;
  final AnchorRepository _anchors;
  final BoxRepository _boxes;
  final ItemRepository _items;
  final PhotoRepository _photos;
  final TagRepository _tags;
  final NfcTagRepository _nfcTags;

  Future<void> commit(CatalogData before, CatalogData after) async {
    await _db.transaction(() async {
      await _apply(before, after);
    });
  }

  Future<void> _apply(CatalogData before, CatalogData after) async {
    final Map<String, models.Anchor> beforeAnchors = _byId(
      before.anchors,
      (models.Anchor value) => value.id,
    );
    final Map<String, models.Anchor> afterAnchors = _byId(
      after.anchors,
      (models.Anchor value) => value.id,
    );
    final Map<String, models.Box> beforeBoxes = _byId(
      before.boxes,
      (models.Box value) => value.id,
    );
    final Map<String, models.Box> afterBoxes = _byId(
      after.boxes,
      (models.Box value) => value.id,
    );
    final Map<String, models.Item> beforeItems = _byId(
      before.items,
      (models.Item value) => value.id,
    );
    final Map<String, models.Item> afterItems = _byId(
      after.items,
      (models.Item value) => value.id,
    );
    final Map<String, models.TagType> beforeTagTypes = _byId(
      before.tagTypes,
      (models.TagType value) => value.id,
    );
    final Map<String, models.TagType> afterTagTypes = _byId(
      after.tagTypes,
      (models.TagType value) => value.id,
    );
    final Map<String, models.Tag> beforeTags = _byId(
      before.tags,
      (models.Tag value) => value.id,
    );
    final Map<String, models.Tag> afterTags = _byId(
      after.tags,
      (models.Tag value) => value.id,
    );

    final List<models.Anchor> removedAnchors = _removed(
      beforeAnchors,
      afterAnchors,
    );
    final List<models.Anchor> insertedAnchors = _inserted(
      beforeAnchors,
      afterAnchors,
    );
    final List<models.Anchor> updatedAnchors = _updated(
      beforeAnchors,
      afterAnchors,
    );
    final List<models.Box> removedBoxes = _removed(beforeBoxes, afterBoxes);
    final List<models.Box> insertedBoxes = _inserted(beforeBoxes, afterBoxes);
    final List<models.Box> updatedBoxes = _updated(beforeBoxes, afterBoxes);
    final List<models.Item> removedItems = _removed(beforeItems, afterItems);
    final List<models.Item> insertedItems = _inserted(beforeItems, afterItems);
    final List<models.Item> updatedItems = _updated(beforeItems, afterItems);
    final List<models.TagType> removedTagTypes = _removed(
      beforeTagTypes,
      afterTagTypes,
    );
    final List<models.TagType> insertedTagTypes = _inserted(
      beforeTagTypes,
      afterTagTypes,
    );
    final List<models.TagType> updatedTagTypes = _updated(
      beforeTagTypes,
      afterTagTypes,
    );
    final List<models.Tag> removedTags = _removed(beforeTags, afterTags);
    final List<models.Tag> insertedTags = _inserted(beforeTags, afterTags);
    final List<models.Tag> updatedTags = _updated(beforeTags, afterTags);

    final List<models.Anchor> anchorsWithChangedNeighbors = <models.Anchor>[
      for (final MapEntry<String, models.Anchor> entry in afterAnchors.entries)
        if (beforeAnchors[entry.key] == null ||
            !_sameStrings(
              beforeAnchors[entry.key]!.neighborIds,
              entry.value.neighborIds,
            ))
          entry.value,
    ];
    final List<models.Item> itemsWithChangedTags = <models.Item>[
      for (final MapEntry<String, models.Item> entry in afterItems.entries)
        if (beforeItems[entry.key] == null ||
            !_sameStrings(beforeItems[entry.key]!.tagIds, entry.value.tagIds))
          entry.value,
    ];

    final Map<String, _PhotoPlacement> beforePhotos = _photoPlacements(before);
    final Map<String, _PhotoPlacement> afterPhotos = _photoPlacements(after);
    final List<String> removedPhotoIds = <String>[
      for (final String id in beforePhotos.keys)
        if (!afterPhotos.containsKey(id)) id,
    ];
    final List<_PhotoPlacement> insertedPhotos = <_PhotoPlacement>[];
    final List<_PhotoUpdate> updatedPhotos = <_PhotoUpdate>[];
    for (final MapEntry<String, _PhotoPlacement> entry in afterPhotos.entries) {
      final _PhotoPlacement? old = beforePhotos[entry.key];
      if (old == null) {
        insertedPhotos.add(entry.value);
        continue;
      }
      final _PhotoPlacement current = entry.value;
      final bool placementChanged =
          old.kind != current.kind ||
          old.ownerId != current.ownerId ||
          old.position != current.position;
      if (placementChanged || !identical(old.photo, current.photo)) {
        updatedPhotos.add(_PhotoUpdate(old, current));
      }
    }

    final Map<String, _TagOwner> beforeTagOwners = _tagOwners(before);
    final Map<String, _TagOwner> afterTagOwners = _tagOwners(after);
    final List<String> removedTagUids = <String>[
      for (final MapEntry<String, _TagOwner> entry in beforeTagOwners.entries)
        if (afterTagOwners[entry.key] != entry.value) entry.key,
    ];
    final List<MapEntry<String, _TagOwner>> insertedTagOwners =
        <MapEntry<String, _TagOwner>>[
          for (final MapEntry<String, _TagOwner> entry
              in afterTagOwners.entries)
            if (beforeTagOwners[entry.key] != entry.value) entry,
        ];

    // Удаление: сначала зависимые записи, затем родители.
    for (final String photoId in removedPhotoIds) {
      await _photos.delete(photoId);
    }
    for (final models.Item item in removedItems) {
      await _items.delete(item.id);
    }
    for (final models.Box box in removedBoxes) {
      await _boxes.delete(box.id);
    }
    for (final models.Anchor anchor in removedAnchors) {
      await _anchors.delete(anchor.id);
    }
    for (final models.Tag tag in removedTags) {
      await _tags.delete(tag.id);
    }
    for (final models.TagType type in removedTagTypes) {
      await _tags.deleteType(type.id);
    }
    for (final String uid in removedTagUids) {
      await _nfcTags.delete(uid);
    }

    // Вставка и обновление: родители раньше детей.
    for (final models.TagType type in insertedTagTypes) {
      await _tags.insertType(type);
    }
    for (final models.TagType type in updatedTagTypes) {
      await _tags.updateType(type);
    }
    for (final models.Tag tag in insertedTags) {
      await _tags.insert(tag);
    }
    for (final models.Tag tag in updatedTags) {
      await _tags.update(tag);
    }

    for (final models.Anchor anchor in insertedAnchors) {
      await _anchors.insert(anchor);
    }
    for (final models.Anchor anchor in updatedAnchors) {
      await _anchors.update(anchor);
    }
    for (final models.Anchor anchor in anchorsWithChangedNeighbors) {
      await _anchors.replaceNeighbors(anchor.id, anchor.neighborIds);
    }

    for (final models.Box box in insertedBoxes) {
      await _boxes.insert(box);
    }
    for (final models.Box box in updatedBoxes) {
      await _boxes.update(box);
    }

    for (final models.Item item in insertedItems) {
      await _items.insert(item);
    }
    for (final models.Item item in updatedItems) {
      await _items.update(item);
    }
    for (final models.Item item in itemsWithChangedTags) {
      await _items.replaceTags(item.id, item.tagIds);
    }

    for (final _PhotoPlacement placement in insertedPhotos) {
      await _photos.insert(
        placement.kind,
        placement.ownerId,
        placement.position,
        placement.photo,
      );
    }
    for (final _PhotoUpdate update in updatedPhotos) {
      final _PhotoPlacement current = update.after;
      await _photos.update(
        current.kind,
        current.ownerId,
        current.position,
        current.photo,
      );
      final bool wasInDatabase = update.before.photo.inDatabase;
      final bool nowInDatabase = current.photo.inDatabase;
      if (!nowInDatabase) {
        if (wasInDatabase) {
          await _photos.setBlob(current.photo.id, null);
        }
      } else if (!wasInDatabase ||
          !_sameBytes(update.before.photo.bytes, current.photo.bytes)) {
        await _photos.setBlob(current.photo.id, current.photo.bytes);
      }
    }

    for (final MapEntry<String, _TagOwner> entry in insertedTagOwners) {
      await _nfcTags.insert(entry.key, entry.value.kind, entry.value.ownerId);
    }
  }
}

Map<String, T> _byId<T>(Iterable<T> values, String Function(T value) idOf) {
  return <String, T>{for (final T value in values) idOf(value): value};
}

List<T> _removed<T>(Map<String, T> before, Map<String, T> after) {
  return <T>[
    for (final MapEntry<String, T> entry in before.entries)
      if (!after.containsKey(entry.key)) entry.value,
  ];
}

List<T> _inserted<T>(Map<String, T> before, Map<String, T> after) {
  return <T>[
    for (final MapEntry<String, T> entry in after.entries)
      if (!before.containsKey(entry.key)) entry.value,
  ];
}

List<T> _updated<T>(Map<String, T> before, Map<String, T> after) {
  return <T>[
    for (final MapEntry<String, T> entry in after.entries)
      if (before[entry.key] != null &&
          !identical(before[entry.key], entry.value))
        entry.value,
  ];
}

Map<String, _PhotoPlacement> _photoPlacements(CatalogData data) {
  final Map<String, _PhotoPlacement> result = <String, _PhotoPlacement>{};
  void add(Iterable<models.Entity> entities) {
    for (final models.Entity entity in entities) {
      for (int position = 0; position < entity.photos.length; position++) {
        final models.ItemPhoto photo = entity.photos[position];
        result[photo.id] = _PhotoPlacement(
          kind: entity.kind,
          ownerId: entity.id,
          position: position,
          photo: photo,
        );
      }
    }
  }

  add(data.anchors);
  add(data.boxes);
  add(data.items);
  return result;
}

Map<String, _TagOwner> _tagOwners(CatalogData data) {
  final Map<String, _TagOwner> result = <String, _TagOwner>{};
  void add(String uid, models.EntityKind kind, String ownerId) {
    if (result.containsKey(uid)) {
      throw CatalogIntegrityException(
        'Метка $uid привязана к нескольким сущностям',
      );
    }
    result[uid] = _TagOwner(kind, ownerId);
  }

  for (final models.Anchor anchor in data.anchors) {
    final String? uid = anchor.nfcUid;
    if (uid != null) {
      add(uid, models.EntityKind.anchor, anchor.id);
    }
  }
  for (final models.Box box in data.boxes) {
    final String? uid = box.nfcUid;
    if (uid != null) {
      add(uid, models.EntityKind.box, box.id);
    }
  }
  return result;
}

bool _sameStrings(List<String> first, List<String> second) {
  if (first.length != second.length) {
    return false;
  }
  for (int i = 0; i < first.length; i++) {
    if (first[i] != second[i]) {
      return false;
    }
  }
  return true;
}

bool _sameBytes(Uint8List? first, Uint8List? second) {
  if (identical(first, second)) {
    return true;
  }
  if (first == null || second == null || first.length != second.length) {
    return false;
  }
  for (int i = 0; i < first.length; i++) {
    if (first[i] != second[i]) {
      return false;
    }
  }
  return true;
}

class _PhotoPlacement {
  const _PhotoPlacement({
    required this.kind,
    required this.ownerId,
    required this.position,
    required this.photo,
  });

  final models.EntityKind kind;
  final String ownerId;
  final int position;
  final models.ItemPhoto photo;
}

class _PhotoUpdate {
  const _PhotoUpdate(this.before, this.after);

  final _PhotoPlacement before;
  final _PhotoPlacement after;
}

class _TagOwner {
  const _TagOwner(this.kind, this.ownerId);

  final models.EntityKind kind;
  final String ownerId;

  @override
  bool operator ==(Object other) =>
      other is _TagOwner && other.kind == kind && other.ownerId == ownerId;

  @override
  int get hashCode => Object.hash(kind, ownerId);
}
