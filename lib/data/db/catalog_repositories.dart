import 'package:drift/drift.dart';

import '../models/anchor.dart' as models;
import '../models/box.dart' as models;
import '../models/entity.dart' as models;
import '../models/item.dart' as models;
import '../models/item_photo.dart' as models;
import '../models/tag.dart' as models;
import '../models/tag_type.dart' as models;
import 'app_database.dart';

/// Запись якорей и связей соседства.
class AnchorRepository {
  AnchorRepository(this._db);

  final AppDatabase _db;

  Future<void> insert(models.Anchor anchor) async {
    await _db
        .into(_db.anchors)
        .insert(
          AnchorsCompanion.insert(
            id: anchor.id,
            name: anchor.name,
            description: Value(anchor.description),
            createdAt: anchor.createdAt,
            updatedAt: anchor.updatedAt,
          ),
        );
  }

  Future<void> update(models.Anchor anchor) async {
    await (_db.update(_db.anchors)..where((t) => t.id.equals(anchor.id))).write(
      AnchorsCompanion(
        name: Value(anchor.name),
        description: Value(anchor.description),
        createdAt: Value(anchor.createdAt),
        updatedAt: Value(anchor.updatedAt),
      ),
    );
  }

  Future<void> delete(String id) async {
    await (_db.delete(
      _db.anchorNeighbors,
    )..where((t) => t.anchorId.equals(id))).go();
    await (_db.delete(
      _db.anchorNeighbors,
    )..where((t) => t.neighborId.equals(id))).go();
    await (_db.delete(_db.anchors)..where((t) => t.id.equals(id))).go();
  }

  Future<void> replaceNeighbors(
    String anchorId,
    List<String> neighborIds,
  ) async {
    await (_db.delete(
      _db.anchorNeighbors,
    )..where((t) => t.anchorId.equals(anchorId))).go();
    for (final String neighborId in neighborIds) {
      await _db
          .into(_db.anchorNeighbors)
          .insert(
            AnchorNeighborsCompanion.insert(
              anchorId: anchorId,
              neighborId: neighborId,
            ),
          );
    }
  }
}

/// Запись коробок.
class BoxRepository {
  BoxRepository(this._db);

  final AppDatabase _db;

  Future<void> insert(models.Box box) async {
    await _db
        .into(_db.boxes)
        .insert(
          BoxesCompanion.insert(
            id: box.id,
            name: box.name,
            description: Value(box.description),
            anchorId: Value(box.anchorId),
            createdAt: box.createdAt,
            updatedAt: box.updatedAt,
          ),
        );
  }

  Future<void> update(models.Box box) async {
    await (_db.update(_db.boxes)..where((t) => t.id.equals(box.id))).write(
      BoxesCompanion(
        name: Value(box.name),
        description: Value(box.description),
        anchorId: Value(box.anchorId),
        createdAt: Value(box.createdAt),
        updatedAt: Value(box.updatedAt),
      ),
    );
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.boxes)..where((t) => t.id.equals(id))).go();
  }
}

/// Запись вещей и их тегов.
class ItemRepository {
  ItemRepository(this._db);

  final AppDatabase _db;

  Future<void> insert(models.Item item) async {
    await _db
        .into(_db.items)
        .insert(
          ItemsCompanion.insert(
            id: item.id,
            name: item.name,
            description: Value(item.description),
            boxId: Value(item.boxId),
            anchorId: Value(item.anchorId),
            createdAt: item.createdAt,
            updatedAt: item.updatedAt,
          ),
        );
  }

  Future<void> update(models.Item item) async {
    await (_db.update(_db.items)..where((t) => t.id.equals(item.id))).write(
      ItemsCompanion(
        name: Value(item.name),
        description: Value(item.description),
        boxId: Value(item.boxId),
        anchorId: Value(item.anchorId),
        createdAt: Value(item.createdAt),
        updatedAt: Value(item.updatedAt),
      ),
    );
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.itemTags)..where((t) => t.itemId.equals(id))).go();
    await (_db.delete(_db.items)..where((t) => t.id.equals(id))).go();
  }

  Future<void> replaceTags(String itemId, List<String> tagIds) async {
    await (_db.delete(
      _db.itemTags,
    )..where((t) => t.itemId.equals(itemId))).go();
    for (final String tagId in tagIds) {
      await _db
          .into(_db.itemTags)
          .insert(ItemTagsCompanion.insert(itemId: itemId, tagId: tagId));
    }
  }
}

/// Запись фотографий и их blob'ов.
class PhotoRepository {
  PhotoRepository(this._db);

  final AppDatabase _db;

  Future<void> insert(
    models.EntityKind kind,
    String ownerId,
    int position,
    models.ItemPhoto photo,
  ) async {
    await _db
        .into(_db.photos)
        .insert(
          PhotosCompanion.insert(
            id: photo.id,
            ownerKind: kind.index,
            ownerId: ownerId,
            position: position,
            caption: Value(photo.caption),
            path: Value(photo.path),
            origin: Value(photo.origin.index),
            sourcePath: Value(photo.sourcePath),
            createdAt: Value(photo.createdAt),
            modifiedAt: Value(photo.modifiedAt),
          ),
        );
    final Uint8List? bytes = photo.bytes;
    if (bytes != null) {
      await _db
          .into(_db.photoBlobs)
          .insert(PhotoBlobsCompanion.insert(photoId: photo.id, bytes: bytes));
    }
  }

  Future<void> update(
    models.EntityKind kind,
    String ownerId,
    int position,
    models.ItemPhoto photo,
  ) async {
    await (_db.update(_db.photos)..where((t) => t.id.equals(photo.id))).write(
      PhotosCompanion(
        ownerKind: Value(kind.index),
        ownerId: Value(ownerId),
        position: Value(position),
        caption: Value(photo.caption),
        path: Value(photo.path),
        origin: Value(photo.origin.index),
        sourcePath: Value(photo.sourcePath),
        createdAt: Value(photo.createdAt),
        modifiedAt: Value(photo.modifiedAt),
      ),
    );
  }

  Future<void> setBlob(String photoId, Uint8List? bytes) async {
    if (bytes == null) {
      await (_db.delete(
        _db.photoBlobs,
      )..where((t) => t.photoId.equals(photoId))).go();
      return;
    }
    await _db
        .into(_db.photoBlobs)
        .insertOnConflictUpdate(
          PhotoBlobsCompanion.insert(photoId: photoId, bytes: bytes),
        );
  }

  Future<void> delete(String photoId) async {
    await (_db.delete(
      _db.photoBlobs,
    )..where((t) => t.photoId.equals(photoId))).go();
    await (_db.delete(_db.photos)..where((t) => t.id.equals(photoId))).go();
  }
}

/// Запись видов тегов, тегов и связей «вещь — тег».
class TagRepository {
  TagRepository(this._db);

  final AppDatabase _db;

  Future<void> insertType(models.TagType type) async {
    await _db
        .into(_db.tagTypes)
        .insert(
          TagTypesCompanion.insert(
            id: type.id,
            name: type.name,
            color: type.color,
            createdAt: type.createdAt,
            updatedAt: type.updatedAt,
          ),
        );
  }

  Future<void> updateType(models.TagType type) async {
    await (_db.update(_db.tagTypes)..where((t) => t.id.equals(type.id))).write(
      TagTypesCompanion(
        name: Value(type.name),
        color: Value(type.color),
        createdAt: Value(type.createdAt),
        updatedAt: Value(type.updatedAt),
      ),
    );
  }

  Future<void> deleteType(String id) async {
    final tags = await (_db.select(
      _db.tags,
    )..where((t) => t.tagTypeId.equals(id))).get();
    for (final row in tags) {
      await delete(row.id);
    }
    await (_db.delete(_db.tagTypes)..where((t) => t.id.equals(id))).go();
  }

  Future<void> insert(models.Tag tag) async {
    await _db
        .into(_db.tags)
        .insert(
          TagsCompanion.insert(
            id: tag.id,
            tagTypeId: tag.tagTypeId,
            name: tag.name,
            createdAt: tag.createdAt,
            updatedAt: tag.updatedAt,
          ),
        );
  }

  Future<void> update(models.Tag tag) async {
    await (_db.update(_db.tags)..where((t) => t.id.equals(tag.id))).write(
      TagsCompanion(
        tagTypeId: Value(tag.tagTypeId),
        name: Value(tag.name),
        createdAt: Value(tag.createdAt),
        updatedAt: Value(tag.updatedAt),
      ),
    );
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.itemTags)..where((t) => t.tagId.equals(id))).go();
    await (_db.delete(_db.tags)..where((t) => t.id.equals(id))).go();
  }
}

/// Запись общего реестра NFC-меток.
class NfcTagRepository {
  NfcTagRepository(this._db);

  final AppDatabase _db;

  Future<void> insert(
    String uid,
    models.EntityKind ownerKind,
    String ownerId,
  ) async {
    await _db
        .into(_db.nfcTags)
        .insert(
          NfcTagsCompanion.insert(
            uid: uid,
            ownerKind: ownerKind.index,
            ownerId: ownerId,
          ),
        );
  }

  Future<void> delete(String uid) async {
    await (_db.delete(_db.nfcTags)..where((t) => t.uid.equals(uid))).go();
  }
}
