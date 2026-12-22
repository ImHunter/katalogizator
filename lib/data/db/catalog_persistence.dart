import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../models/anchor.dart' as models;
import '../models/box.dart' as models;
import '../models/entity.dart' as models;
import '../models/item.dart' as models;
import '../models/item_photo.dart' as models;
import '../models/tag.dart' as models;
import '../models/tag_type.dart' as models;
import 'app_database.dart';
import 'catalog_data.dart';
import 'catalog_unit_of_work.dart';

export 'catalog_data.dart';

/// Загрузка и инкрементальное сохранение каталога в SQLite.
///
/// Между сохранениями помнится последний записанный снимок: при вызове
/// [save] пишется только разница между ним и новым состоянием. Если запись
/// не удалась, снимок не обновляется и следующая попытка догонит базу.
class CatalogPersistence {
  CatalogPersistence(this._db) : _unitOfWork = CatalogUnitOfWork(_db);

  final AppDatabase _db;
  final CatalogUnitOfWork _unitOfWork;
  CatalogData _lastSaved = const CatalogData();

  Future<CatalogData> load() async {
    final anchorRows = await _db.select(_db.anchors).get();
    final boxRows = await _db.select(_db.boxes).get();
    final itemRows = await _db.select(_db.items).get();
    final photoRows = await _db.select(_db.photos).get();
    final blobIdRows = await _db
        .customSelect('SELECT photo_id FROM photo_blobs')
        .get();
    final Set<String> blobIds = <String>{
      for (final row in blobIdRows) row.read<String>('photo_id'),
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
            inDatabase: blobIds.contains(row.id),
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

    final CatalogData data = CatalogData(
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
    _lastSaved = _copy(data);
    return data;
  }

  /// Сохраняет разницу между последним записанным снимком и [data].
  Future<void> save(CatalogData data) async {
    await _unitOfWork.commit(_lastSaved, data);
    _lastSaved = _copy(data);
  }

  /// Подгружает байты фотографии из базы по требованию.
  Future<Uint8List?> loadPhotoBytes(String photoId) async {
    final row = await (_db.select(
      _db.photoBlobs,
    )..where((table) => table.photoId.equals(photoId))).getSingleOrNull();
    return row?.bytes;
  }

  static CatalogData _copy(CatalogData data) => CatalogData(
    anchors: List<models.Anchor>.of(data.anchors),
    boxes: List<models.Box>.of(data.boxes),
    items: List<models.Item>.of(data.items),
    tagTypes: List<models.TagType>.of(data.tagTypes),
    tags: List<models.Tag>.of(data.tags),
  );
}
