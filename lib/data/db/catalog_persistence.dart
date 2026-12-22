import 'package:drift/drift.dart';

import '../models/anchor.dart' as models;
import '../models/box.dart' as models;
import '../models/entity.dart' as models;
import '../models/item.dart' as models;
import '../models/item_photo.dart' as models;
import '../models/tag.dart' as models;
import '../models/tag_type.dart' as models;
import 'app_database.dart';

/// Снимок каталога — всё, что нужно сохранить и загрузить.
class CatalogData {
  const CatalogData({
    this.anchors = const <models.Anchor>[],
    this.boxes = const <models.Box>[],
    this.items = const <models.Item>[],
    this.tagTypes = const <models.TagType>[],
    this.tags = const <models.Tag>[],
  });

  final List<models.Anchor> anchors;
  final List<models.Box> boxes;
  final List<models.Item> items;
  final List<models.TagType> tagTypes;
  final List<models.Tag> tags;

  /// Сколько всего фотографий у якорей, коробок и вещей снимка.
  int get photoCount {
    int count = 0;
    for (final models.Entity entity in <models.Entity>[
      ...anchors,
      ...boxes,
      ...items,
    ]) {
      count += entity.photos.length;
    }
    return count;
  }
}

/// Сохранение каталога в SQLite.
///
/// Пишет снимок целиком в одной транзакции: каталог небольшой (сотни записей),
/// а так не бывает частично сохранённого состояния. Фотографии пока хранятся
/// путями — байты появятся вместе с выбором изображений.
class CatalogPersistence {
  CatalogPersistence(this._db);

  final AppDatabase _db;

  Future<CatalogData> load() async {
    final anchorRows = await _db.select(_db.anchors).get();
    final boxRows = await _db.select(_db.boxes).get();
    final itemRows = await _db.select(_db.items).get();
    final photoRows = await _db.select(_db.photos).get();
    final blobRows = await _db.select(_db.photoBlobs).get();
    final Map<String, Uint8List> blobByPhoto = <String, Uint8List>{
      for (final row in blobRows) row.photoId: row.bytes,
    };
    final neighborRows = await _db.select(_db.anchorNeighbors).get();
    final tagTypeRows = await _db.select(_db.tagTypes).get();
    final tagRows = await _db.select(_db.tags).get();
    final itemTagRows = await _db.select(_db.itemTags).get();
    final nfcTagRows = await _db.select(_db.nfcTags).get();

    List<models.ItemPhoto> photosOf(models.EntityKind kind, String ownerId) {
      final rows =
          photoRows
              .where(
                (row) => row.ownerKind == kind.index && row.ownerId == ownerId,
              )
              .toList()
            ..sort((a, b) => a.position.compareTo(b.position));
      return <models.ItemPhoto>[
        for (final row in rows)
          models.ItemPhoto(
            id: row.id,
            path: row.path,
            bytes: blobByPhoto[row.id],
            caption: row.caption,
            origin: models.PhotoOrigin.values[row.origin],
            sourcePath: row.sourcePath,
            createdAt: row.createdAt,
            modifiedAt: row.modifiedAt,
          ),
      ];
    }

    List<String> neighborsOf(String anchorId) => <String>[
      for (final row in neighborRows)
        if (row.anchorId == anchorId) row.neighborId,
    ];

    List<String> tagsOf(String itemId) => <String>[
      for (final row in itemTagRows)
        if (row.itemId == itemId) row.tagId,
    ];

    final Map<String, String> nfcUidByOwner = <String, String>{
      for (final row in nfcTagRows) '${row.ownerKind}:${row.ownerId}': row.uid,
    };
    String? nfcUidOf(models.EntityKind kind, String ownerId) =>
        nfcUidByOwner['${kind.index}:$ownerId'];

    return CatalogData(
      anchors: <models.Anchor>[
        for (final row in anchorRows)
          models.Anchor(
            id: row.id,
            name: row.name,
            description: row.description,
            nfcUid: nfcUidOf(models.EntityKind.anchor, row.id),
            photos: photosOf(models.EntityKind.anchor, row.id),
            neighborIds: neighborsOf(row.id),
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
          ),
      ],
      boxes: <models.Box>[
        for (final row in boxRows)
          models.Box(
            id: row.id,
            name: row.name,
            description: row.description,
            nfcUid: nfcUidOf(models.EntityKind.box, row.id),
            anchorId: row.anchorId,
            photos: photosOf(models.EntityKind.box, row.id),
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
          ),
      ],
      items: <models.Item>[
        for (final row in itemRows)
          models.Item(
            id: row.id,
            name: row.name,
            description: row.description,
            boxId: row.boxId,
            anchorId: row.anchorId,
            photos: photosOf(models.EntityKind.item, row.id),
            tagIds: tagsOf(row.id),
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
          ),
      ],
      tagTypes: <models.TagType>[
        for (final row in tagTypeRows)
          models.TagType(
            id: row.id,
            name: row.name,
            color: row.color,
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
          ),
      ],
      tags: <models.Tag>[
        for (final row in tagRows)
          models.Tag(
            id: row.id,
            tagTypeId: row.tagTypeId,
            name: row.name,
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
          ),
      ],
    );
  }

  Future<void> save(CatalogData data) async {
    await _db.transaction(() async {
      // Сначала дети, потом родители: внешние ключи включены.
      await _db.delete(_db.nfcTags).go();
      await _db.delete(_db.itemTags).go();
      await _db.delete(_db.tags).go();
      await _db.delete(_db.tagTypes).go();
      await _db.delete(_db.photos).go();
      await _db.delete(_db.items).go();
      await _db.delete(_db.boxes).go();
      await _db.delete(_db.anchorNeighbors).go();
      await _db.delete(_db.anchors).go();

      for (final models.Anchor anchor in data.anchors) {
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
        final String? nfcUid = anchor.nfcUid;
        if (nfcUid != null) {
          await _db
              .into(_db.nfcTags)
              .insert(
                NfcTagsCompanion.insert(
                  uid: nfcUid,
                  ownerKind: models.EntityKind.anchor.index,
                  ownerId: anchor.id,
                ),
              );
        }
      }
      // Соседство — отдельным проходом: оба якоря уже должны существовать.
      for (final models.Anchor anchor in data.anchors) {
        for (final String neighborId in anchor.neighborIds) {
          await _db
              .into(_db.anchorNeighbors)
              .insert(
                AnchorNeighborsCompanion.insert(
                  anchorId: anchor.id,
                  neighborId: neighborId,
                ),
              );
        }
        await _insertPhotos(models.EntityKind.anchor, anchor.id, anchor.photos);
      }

      for (final models.Box box in data.boxes) {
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
        final String? nfcUid = box.nfcUid;
        if (nfcUid != null) {
          await _db
              .into(_db.nfcTags)
              .insert(
                NfcTagsCompanion.insert(
                  uid: nfcUid,
                  ownerKind: models.EntityKind.box.index,
                  ownerId: box.id,
                ),
              );
        }
        await _insertPhotos(models.EntityKind.box, box.id, box.photos);
      }

      // Виды и теги — раньше связи «вещь — тег».
      for (final models.TagType type in data.tagTypes) {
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
      for (final models.Tag tag in data.tags) {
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

      for (final models.Item item in data.items) {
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
        await _insertPhotos(models.EntityKind.item, item.id, item.photos);
      }
      for (final models.Item item in data.items) {
        for (final String tagId in item.tagIds) {
          await _db
              .into(_db.itemTags)
              .insert(ItemTagsCompanion.insert(itemId: item.id, tagId: tagId));
        }
      }
    });
  }

  Future<void> _insertPhotos(
    models.EntityKind kind,
    String ownerId,
    List<models.ItemPhoto> photos,
  ) async {
    for (int position = 0; position < photos.length; position++) {
      final models.ItemPhoto photo = photos[position];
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
            .insert(
              PhotoBlobsCompanion.insert(photoId: photo.id, bytes: bytes),
            );
      }
    }
  }
}
