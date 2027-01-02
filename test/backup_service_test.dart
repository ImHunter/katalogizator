import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/data/backup/backup_format.dart';
import 'package:katalogizator/data/backup/backup_service.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/db/app_database.dart' show AppDatabase;
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

const List<int> _webpBytes = <int>[
  0x52,
  0x49,
  0x46,
  0x46,
  0,
  0,
  0,
  0,
  0x57,
  0x45,
  0x42,
  0x50,
  1,
  2,
  3,
  4,
];
final DateTime _moment = DateTime.utc(2026, 12, 19, 10, 30);

CatalogData _sampleData({String? photoPath}) {
  final ItemPhoto photo = photoPath != null
      ? ItemPhoto(
          id: 'photo-1',
          path: photoPath,
          caption: 'чек',
          origin: PhotoOrigin.camera,
          createdAt: _moment,
          modifiedAt: _moment,
        )
      : ItemPhoto(
          id: 'photo-1',
          bytes: Uint8List.fromList(_webpBytes),
          caption: 'чек',
          origin: PhotoOrigin.camera,
          createdAt: _moment,
          modifiedAt: _moment,
        );
  return CatalogData(
    anchors: <Anchor>[
      Anchor(
        id: 'anchor-1',
        name: 'Левый отсек',
        description: 'верх',
        nfcUid: 'UID-1',
        neighborIds: const <String>['anchor-2'],
        createdAt: _moment,
        updatedAt: _moment,
      ),
      Anchor(
        id: 'anchor-2',
        name: 'Правый отсек',
        nfcUid: 'UID-2',
        neighborIds: const <String>['anchor-1'],
        createdAt: _moment,
        updatedAt: _moment,
      ),
    ],
    boxes: <Box>[
      Box(
        id: 'box-1',
        name: 'Зимняя обувь',
        nfcUid: 'UID-3',
        anchorId: 'anchor-1',
        createdAt: _moment,
        updatedAt: _moment,
      ),
    ],
    items: <Item>[
      Item(
        id: 'item-1',
        name: 'Кроссовки',
        description: 'белые',
        boxId: 'box-1',
        tagIds: const <String>['tag-1'],
        photos: <ItemPhoto>[photo],
        createdAt: _moment,
        updatedAt: _moment,
      ),
    ],
    tagTypes: <TagType>[
      TagType(
        id: 'type-1',
        name: 'Сезон',
        color: 0xFF112233,
        createdAt: _moment,
        updatedAt: _moment,
      ),
    ],
    tags: <Tag>[
      Tag(
        id: 'tag-1',
        tagTypeId: 'type-1',
        name: 'Летняя',
        createdAt: _moment,
        updatedAt: _moment,
      ),
    ],
  );
}

String _iso(DateTime date) => date.toUtc().toIso8601String();

Map<String, Object?> _entityJson(
  String id,
  String name, {
  Map<String, Object?> extra = const <String, Object?>{},
  List<Object?> photos = const <Object?>[],
}) {
  return <String, Object?>{
    'id': id,
    'name': name,
    'description': '',
    'photos': photos,
    'createdAt': _iso(_moment),
    'updatedAt': _iso(_moment),
    ...extra,
  };
}

String _writeZip(
  Directory dir,
  String name,
  Map<String, Object?>? payload, {
  Map<String, List<int>> files = const <String, List<int>>{},
  bool withMarker = true,
}) {
  final Archive archive = Archive();
  if (withMarker) {
    archive.add(
      ArchiveFile.string(kBackupMarkerFileName, kBackupMarkerContent),
    );
  }
  if (payload != null) {
    archive.add(ArchiveFile.string('data.json', jsonEncode(payload)));
  }
  for (final MapEntry<String, List<int>> entry in files.entries) {
    archive.add(ArchiveFile.bytes(entry.key, entry.value));
  }
  final String path = '${dir.path}/$name';
  File(path).writeAsBytesSync(ZipEncoder().encodeBytes(archive));
  return path;
}

class _FailingPersistence extends CatalogPersistence {
  _FailingPersistence(super.db);

  @override
  Future<void> save(CatalogData data) async {
    throw StateError('диск переполнен');
  }
}

void main() {
  late Directory tempDir;
  late CatalogBackupService service;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('katalogizator_backup_test_');
    service = CatalogBackupService(
      dataRoot: tempDir.path,
      encodePhoto: (Uint8List bytes) async => bytes,
      now: () => DateTime.utc(2026, 12, 19, 11),
    );
  });

  tearDown(() async {
    for (int attempt = 0; attempt < 5; attempt++) {
      if (!tempDir.existsSync()) {
        break;
      }
      try {
        tempDir.deleteSync(recursive: true);
        break;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  test('экспорт из базы кладёт фото файлами в архив', () async {
    final CatalogData data = _sampleData();
    final String zipPath = '${tempDir.path}/export.zip';

    final BackupArchive result = await service.export(data, zipPath);

    expect(result.photoCount, 1);
    expect(result.skippedPhotos, 0);
    expect(File(zipPath).existsSync(), isTrue);
    final Archive archive = ZipDecoder().decodeBytes(
      File(zipPath).readAsBytesSync(),
    );
    final ArchiveFile? photoEntry = archive.findFile('photos/photo-1.webp');
    expect(photoEntry, isNotNull);
    expect(photoEntry!.readBytes(), _webpBytes);
    final String jsonText = utf8.decode(
      archive.findFile('data.json')!.readBytes()!,
    );
    final Map<String, Object?> json =
        jsonDecode(jsonText) as Map<String, Object?>;
    expect(json['format'], kBackupFormatName);
    expect(jsonText.contains('"bytes"'), isFalse);
    expect(jsonText.contains('data:image'), isFalse);
    expect(jsonText.contains('sourcePath'), isFalse);
    final List<Object?> items = json['items']! as List<Object?>;
    final List<Object?> photos =
        (items.single! as Map<String, Object?>)['photos']! as List<Object?>;
    expect(
      (photos.single! as Map<String, Object?>)['file'],
      'photos/photo-1.webp',
    );
  });

  test('архив без сигнального файла не открывается', () async {
    final CatalogData data = _sampleData();
    final Map<String, Object?> payload = encodeBackupCatalog(
      data,
      const <String, String>{},
    );
    final String path = _writeZip(
      tempDir,
      'без-маркера.asl',
      payload,
      withMarker: false,
    );

    await expectLater(
      service.inspect(path),
      throwsA(
        isA<BackupException>().having(
          (BackupException error) => error.kind,
          'kind',
          BackupErrorKind.markerMissing,
        ),
      ),
    );
  });

  test('экспорт подгружает ленивое фото из базы', () async {
    final CatalogData base = _sampleData();
    final ItemPhoto original = base.items.single.photos.single;
    final ItemPhoto lazy = ItemPhoto(
      id: original.id,
      inDatabase: true,
      caption: original.caption,
      origin: original.origin,
      createdAt: original.createdAt,
      modifiedAt: original.modifiedAt,
    );
    final CatalogData data = CatalogData(
      anchors: base.anchors,
      boxes: base.boxes,
      items: <Item>[
        base.items.single.copyWith(photos: <ItemPhoto>[lazy]),
      ],
      tagTypes: base.tagTypes,
      tags: base.tags,
    );
    final String zipPath = '${tempDir.path}/export.zip';

    final BackupArchive result = await service.export(
      data,
      zipPath,
      loadBytes: (ItemPhoto photo) async =>
          photo.id == lazy.id ? Uint8List.fromList(_webpBytes) : null,
    );

    expect(result.photoCount, 1);
    expect(result.skippedPhotos, 0);
    final BackupCatalog catalog = await service.inspect(zipPath);
    expect(catalog.photoCount, 1);
  });

  test('недоступный файл фото пропускается с отчётом', () async {
    final CatalogData data = _sampleData(
      photoPath: '${tempDir.path}/missing.jpg',
    );
    final String zipPath = '${tempDir.path}/export.zip';

    final BackupArchive result = await service.export(data, zipPath);

    expect(result.photoCount, 0);
    expect(result.skippedPhotos, 1);
    final BackupCatalog catalog = await service.inspect(zipPath);
    expect(catalog.photoCount, 0);
  });

  test('несколько фото переносятся по очереди и сохраняют формат', () async {
    final CatalogData base = _sampleData();
    final ItemPhoto second = ItemPhoto(
      id: 'photo-2',
      bytes: Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 1, 2, 3]),
      caption: 'второе',
      origin: PhotoOrigin.gallery,
      createdAt: _moment,
      modifiedAt: _moment,
    );
    final CatalogData data = CatalogData(
      anchors: base.anchors,
      boxes: base.boxes,
      items: <Item>[
        base.items.single.copyWith(
          photos: <ItemPhoto>[base.items.single.photos.single, second],
          updatedAt: _moment,
        ),
      ],
      tagTypes: base.tagTypes,
      tags: base.tags,
    );
    final String zipPath = '${tempDir.path}/export.zip';
    await service.export(data, zipPath);
    final BackupCatalog catalog = await service.inspect(zipPath);
    final CatalogStore store = CatalogStore();

    await service.importCatalog(
      store,
      catalog,
      mode: PhotoStorageMode.database,
    );

    final Item item = store.itemById('item-1')!;
    expect(item.photos, hasLength(2));
    expect(item.photos[0].bytes, _webpBytes);
    expect(item.photos[1].bytes, <int>[0xFF, 0xD8, 0xFF, 1, 2, 3]);
    expect(item.photos[1].caption, 'второе');
    expect(item.photos[1].origin, PhotoOrigin.gallery);
  });

  test(
    'импорт в базу восстанавливает фото, даты и не чужой sourcePath',
    () async {
      final CatalogData data = _sampleData();
      final String zipPath = '${tempDir.path}/export.zip';
      await service.export(data, zipPath);
      final BackupCatalog catalog = await service.inspect(zipPath);
      final CatalogStore store = CatalogStore();
      store.addAnchor(name: 'Старый якорь', nfcUid: 'OLD-1');
      store.addItem(name: 'Старая вещь');

      final BackupImportResult result = await service.importCatalog(
        store,
        catalog,
        mode: PhotoStorageMode.database,
      );

      expect(result.anchorCount, 2);
      expect(result.boxCount, 1);
      expect(result.itemCount, 1);
      expect(result.photoCount, 1);
      expect(result.repairs, 0);
      expect(store.anchors.map((Anchor a) => a.id), <String>[
        'anchor-1',
        'anchor-2',
      ]);
      expect(
        store.anchors.any((Anchor a) => a.name == 'Старый якорь'),
        isFalse,
      );
      expect(store.items.any((Item i) => i.name == 'Старая вещь'), isFalse);
      final Anchor anchor = store.anchorById('anchor-1')!;
      expect(anchor.nfcUid, 'UID-1');
      expect(anchor.neighborIds, <String>['anchor-2']);
      expect(anchor.createdAt.isAtSameMomentAs(_moment), isTrue);
      final Box box = store.boxById('box-1')!;
      expect(box.anchorId, 'anchor-1');
      expect(box.nfcUid, 'UID-3');
      final Item item = store.itemById('item-1')!;
      expect(item.boxId, 'box-1');
      expect(item.tagIds, <String>['tag-1']);
      expect(item.description, 'белые');
      final ItemPhoto photo = item.photos.single;
      expect(photo.bytes, _webpBytes);
      expect(photo.path, isNull);
      expect(photo.sourcePath, isNull);
      expect(photo.caption, 'чек');
      expect(photo.origin, PhotoOrigin.camera);
      expect(photo.createdAt!.isAtSameMomentAs(_moment), isTrue);
      expect(photo.modifiedAt!.isAtSameMomentAs(_moment), isTrue);
      expect(store.tagTypes.single.color, 0xFF112233);
      expect(store.tags.single.name, 'Летняя');
    },
  );

  test(
    'импорт в файлы кладёт фото в приватную папку и чистит старые',
    () async {
      final CatalogData data = _sampleData();
      final String zipPath = '${tempDir.path}/export.zip';
      await service.export(data, zipPath);
      final BackupCatalog catalog = await service.inspect(zipPath);
      final CatalogStore store = CatalogStore();

      await service.importCatalog(
        store,
        catalog,
        mode: PhotoStorageMode.fileSystem,
      );
      final String firstPath = store.itemById('item-1')!.photos.single.path!;
      expect(
        firstPath
            .replaceAll('\\', '/')
            .startsWith('${tempDir.path.replaceAll('\\', '/')}/photos'),
        isTrue,
      );
      expect(File(firstPath).existsSync(), isTrue);
      expect(File(firstPath).readAsBytesSync(), _webpBytes);
      expect(store.itemById('item-1')!.photos.single.bytes, isNull);
      expect(store.itemById('item-1')!.photos.single.sourcePath, isNull);

      await service.importCatalog(
        store,
        catalog,
        mode: PhotoStorageMode.fileSystem,
      );
      final String secondPath = store.itemById('item-1')!.photos.single.path!;
      expect(secondPath, isNot(firstPath));
      expect(File(secondPath).existsSync(), isTrue);
      expect(File(firstPath).existsSync(), isFalse);
    },
  );

  test('импорт чинит битые связи и сообщает число исправлений', () async {
    final Map<String, Object?> payload = <String, Object?>{
      'format': kBackupFormatName,
      'formatVersion': kBackupFormatVersion,
      'anchors': <Object?>[
        _entityJson(
          'anchor-1',
          'Якорь',
          extra: <String, Object?>{
            'nfcUid': 'UID-1',
            'neighborIds': <Object?>['нет-такого'],
          },
        ),
      ],
      'boxes': <Object?>[
        _entityJson(
          'box-1',
          'Коробка',
          extra: <String, Object?>{'nfcUid': 'UID-2', 'anchorId': 'нет-такого'},
        ),
      ],
      'items': <Object?>[
        _entityJson(
          'item-1',
          'Вещь',
          extra: <String, Object?>{
            'boxId': 'box-1',
            'anchorId': 'anchor-1',
            'tagIds': <Object?>['нет-такого'],
          },
        ),
      ],
      'tagTypes': <Object?>[
        <String, Object?>{
          'id': 'type-1',
          'name': 'Тип',
          'color': 0xFF000000,
          'createdAt': _iso(_moment),
          'updatedAt': _iso(_moment),
        },
      ],
      'tags': <Object?>[
        <String, Object?>{
          'id': 'tag-1',
          'tagTypeId': 'type-1',
          'name': 'Тег',
          'createdAt': _iso(_moment),
          'updatedAt': _iso(_moment),
        },
        <String, Object?>{
          'id': 'tag-2',
          'tagTypeId': 'нет-такого',
          'name': 'Битый тег',
          'createdAt': _iso(_moment),
          'updatedAt': _iso(_moment),
        },
      ],
    };
    final String zipPath = _writeZip(tempDir, 'broken.zip', payload);
    final BackupCatalog catalog = await service.inspect(zipPath);
    final CatalogStore store = CatalogStore();

    final BackupImportResult result = await service.importCatalog(
      store,
      catalog,
      mode: PhotoStorageMode.database,
    );

    expect(result.repairs, greaterThan(0));
    expect(store.anchorById('anchor-1')!.neighborIds, isEmpty);
    expect(store.boxById('box-1')!.anchorId, isNull);
    expect(store.itemById('item-1')!.boxId, 'box-1');
    expect(store.itemById('item-1')!.anchorId, isNull);
    expect(store.itemById('item-1')!.tagIds, isEmpty);
    expect(store.tags.map((Tag tag) => tag.id), <String>['tag-1']);
  });

  test('повреждённый архив и битые данные отвергаются', () async {
    final String broken = '${tempDir.path}/broken.zip';
    File(broken).writeAsBytesSync(<int>[1, 2, 3]);
    expect(
      () => service.inspect(broken),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.damagedArchive,
        ),
      ),
    );

    final String noJson = _writeZip(tempDir, 'no-json.zip', null);
    expect(
      () => service.inspect(noJson),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.invalidData,
        ),
      ),
    );

    final String noPhoto = _writeZip(tempDir, 'no-photo.zip', <String, Object?>{
      'format': kBackupFormatName,
      'formatVersion': kBackupFormatVersion,
      'anchors': <Object?>[],
      'boxes': <Object?>[],
      'items': <Object?>[
        _entityJson(
          'item-1',
          'Вещь',
          extra: <String, Object?>{
            'boxId': null,
            'anchorId': null,
            'tagIds': <Object?>[],
          },
          photos: <Object?>[
            <String, Object?>{
              'id': 'photo-1',
              'file': 'photos/photo-1.webp',
              'caption': '',
              'origin': 'camera',
              'createdAt': null,
              'modifiedAt': null,
            },
          ],
        ),
      ],
      'tagTypes': <Object?>[],
      'tags': <Object?>[],
    });
    expect(
      () => service.inspect(noPhoto),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.photoMissing,
        ),
      ),
    );
  });

  test(
    'ошибка сохранения импорта оставляет старый каталог и убирает файлы',
    () async {
      final CatalogData data = _sampleData();
      final String zipPath = '${tempDir.path}/export.zip';
      await service.export(data, zipPath);
      final BackupCatalog catalog = await service.inspect(zipPath);

      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final CatalogStore store = CatalogStore(
        persistence: _FailingPersistence(db),
      );
      addTearDown(store.dispose);
      store.addAnchor(name: 'Старый якорь', nfcUid: 'OLD-1');
      await store.flush();

      await expectLater(
        service.importCatalog(
          store,
          catalog,
          mode: PhotoStorageMode.fileSystem,
        ),
        throwsA(
          isA<BackupException>().having(
            (BackupException e) => e.kind,
            'kind',
            BackupErrorKind.writeFailed,
          ),
        ),
      );

      expect(store.anchors.map((Anchor a) => a.name), <String>['Старый якорь']);
      final Directory photos = Directory('${tempDir.path}/photos');
      final List<FileSystemEntity> files = photos.existsSync()
          ? photos.listSync()
          : <FileSystemEntity>[];
      expect(files, isEmpty);
    },
  );

  test('импорт в каталог с базой сохраняет замену в SQLite', () async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final CatalogPersistence persistence = CatalogPersistence(db);
    final CatalogStore store = CatalogStore(persistence: persistence);
    store.addAnchor(name: 'Старый якорь', nfcUid: 'OLD-1');
    await store.flush();

    final String zipPath = '${tempDir.path}/export.zip';
    await service.export(_sampleData(), zipPath);
    final BackupCatalog catalog = await service.inspect(zipPath);
    await service.importCatalog(
      store,
      catalog,
      mode: PhotoStorageMode.database,
    );

    final CatalogData loaded = await persistence.load();
    expect(loaded.anchors.any((Anchor a) => a.name == 'Старый якорь'), isFalse);
    expect(
      loaded.anchors.map((Anchor a) => a.id),
      containsAll(<String>['anchor-1', 'anchor-2']),
    );
    expect(loaded.items.single.id, 'item-1');
    final ItemPhoto loadedPhoto = loaded.items.single.photos.single;
    expect(loadedPhoto.bytes, isNull);
    expect(loadedPhoto.inDatabase, isTrue);
    expect(await persistence.loadPhotoBytes(loadedPhoto.id), _webpBytes);
    expect(loaded.boxes.single.anchorId, 'anchor-1');

    // После импорта blob'ы уже в базе: стор не держит их в памяти.
    final ItemPhoto inMemoryPhoto = store.itemById('item-1')!.photos.single;
    expect(inMemoryPhoto.bytes, isNull);
    expect(inMemoryPhoto.inDatabase, isTrue);
    expect(await store.photoBytes(inMemoryPhoto), _webpBytes);
  });

  group('пределы распаковки резервной копии', () {
    Matcher damaged() => throwsA(
      isA<BackupException>().having(
        (BackupException e) => e.kind,
        'kind',
        BackupErrorKind.damagedArchive,
      ),
    );

    test('слишком много файлов отклоняется до разбора', () async {
      final String zipPath = _writeZip(
        tempDir,
        'many.zip',
        encodeBackupCatalog(const CatalogData(), const <String, String>{}),
        files: <String, List<int>>{
          'notes.txt': <int>[1, 2, 3],
        },
      );
      final CatalogBackupService limited = CatalogBackupService(
        dataRoot: tempDir.path,
        limits: const BackupLimits(maxEntries: 2),
      );
      await expectLater(limited.inspect(zipPath), damaged());
    });

    test('слишком большое фото отклоняется', () async {
      final String zipPath = '${tempDir.path}/export.zip';
      await service.export(_sampleData(), zipPath);
      final CatalogBackupService limited = CatalogBackupService(
        dataRoot: tempDir.path,
        limits: const BackupLimits(maxPhotoBytes: 8),
      );
      await expectLater(limited.inspect(zipPath), damaged());
    });

    test('слишком большой data.json отклоняется', () async {
      final String zipPath = '${tempDir.path}/export.zip';
      await service.export(_sampleData(), zipPath);
      final CatalogBackupService limited = CatalogBackupService(
        dataRoot: tempDir.path,
        limits: const BackupLimits(maxDataBytes: 8),
      );
      await expectLater(limited.inspect(zipPath), damaged());
    });

    test('импорт с превышенным пределом не меняет каталог', () async {
      final String zipPath = '${tempDir.path}/export.zip';
      await service.export(_sampleData(), zipPath);
      final BackupCatalog catalog = await service.inspect(zipPath);
      final CatalogStore store = CatalogStore();
      addTearDown(store.dispose);
      store.addAnchor(name: 'Старый якорь', nfcUid: 'OLD-1');
      final CatalogBackupService limited = CatalogBackupService(
        dataRoot: tempDir.path,
        limits: const BackupLimits(maxPhotoBytes: 8),
      );

      await expectLater(
        limited.importCatalog(store, catalog, mode: PhotoStorageMode.database),
        damaged(),
      );

      expect(store.anchors.map((Anchor a) => a.name), <String>['Старый якорь']);
    });
  });
}
