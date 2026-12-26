import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/backup/backup_format.dart';
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

CatalogData _sampleData() {
  final DateTime moment = DateTime.utc(2026, 12, 19, 10, 30);
  return CatalogData(
    anchors: <Anchor>[
      Anchor(
        id: 'anchor-1',
        name: 'Левый отсек',
        description: 'верхняя полка',
        nfcUid: 'UID-1',
        neighborIds: const <String>['anchor-2'],
        photos: <ItemPhoto>[
          ItemPhoto(
            id: 'photo-a',
            path: 'a.webp',
            caption: 'чек',
            origin: PhotoOrigin.camera,
            createdAt: moment,
            modifiedAt: moment,
          ),
        ],
        createdAt: moment,
        updatedAt: moment,
      ),
      Anchor(
        id: 'anchor-2',
        name: 'Правый отсек',
        nfcUid: 'UID-2',
        createdAt: moment,
        updatedAt: moment,
      ),
    ],
    boxes: <Box>[
      Box(
        id: 'box-1',
        name: 'Зимняя обувь',
        nfcUid: 'UID-3',
        anchorId: 'anchor-1',
        photos: <ItemPhoto>[
          ItemPhoto(
            id: 'photo-b',
            path: 'b.webp',
            origin: PhotoOrigin.gallery,
            createdAt: moment,
            modifiedAt: moment,
          ),
        ],
        createdAt: moment,
        updatedAt: moment,
      ),
    ],
    items: <Item>[
      Item(
        id: 'item-1',
        name: 'Кроссовки',
        description: 'белые',
        boxId: 'box-1',
        tagIds: const <String>['tag-1'],
        photos: <ItemPhoto>[
          ItemPhoto(
            id: 'photo-c',
            path: 'c.webp',
            caption: 'вид сбоку',
            createdAt: moment,
            modifiedAt: moment,
          ),
        ],
        createdAt: moment,
        updatedAt: moment,
      ),
    ],
    tagTypes: <TagType>[
      TagType(
        id: 'type-1',
        name: 'Сезон',
        color: 0xFF112233,
        createdAt: moment,
        updatedAt: moment,
      ),
    ],
    tags: <Tag>[
      Tag(
        id: 'tag-1',
        tagTypeId: 'type-1',
        name: 'Летняя',
        createdAt: moment,
        updatedAt: moment,
      ),
    ],
  );
}

Map<String, String> _allPhotos() => <String, String>{
  'photo-a': 'photos/photo-a.webp',
  'photo-b': 'photos/photo-b.webp',
  'photo-c': 'photos/photo-c.webp',
};

void main() {
  test('data.json читается обратно без потерь', () {
    final CatalogData data = _sampleData();
    final Map<String, Object?> json = jsonDecode(
      jsonEncode(
        encodeBackupCatalog(
          data,
          _allPhotos(),
          exportedAt: DateTime.utc(2026, 12, 19, 11),
        ),
      ),
    ) as Map<String, Object?>;

    final BackupCatalog catalog = decodeBackupCatalog(
      json,
      archivePath: 'backup.zip',
    );

    expect(catalog.anchorCount, 2);
    expect(catalog.boxCount, 1);
    expect(catalog.itemCount, 1);
    expect(catalog.photoCount, 3);
    final BackupAnchor anchor = catalog.anchors.first;
    expect(anchor.id, 'anchor-1');
    expect(anchor.name, 'Левый отсек');
    expect(anchor.description, 'верхняя полка');
    expect(anchor.nfcUid, 'UID-1');
    expect(anchor.neighborIds, <String>['anchor-2']);
    expect(anchor.photos.single.file, 'photos/photo-a.webp');
    expect(anchor.photos.single.origin, PhotoOrigin.camera);
    expect(anchor.photos.single.caption, 'чек');
    expect(
      anchor.createdAt.isAtSameMomentAs(DateTime.utc(2026, 12, 19, 10, 30)),
      isTrue,
    );

    final BackupBox box = catalog.boxes.single;
    expect(box.anchorId, 'anchor-1');
    expect(box.nfcUid, 'UID-3');
    final BackupItem item = catalog.items.single;
    expect(item.boxId, 'box-1');
    expect(item.tagIds, <String>['tag-1']);
    expect(item.description, 'белые');
    expect(item.photos.single.file, 'photos/photo-c.webp');
    expect(item.photos.single.origin, PhotoOrigin.gallery);
    expect(catalog.tagTypes.single.color, 0xFF112233);
    expect(catalog.tags.single.tagTypeId, 'type-1');
  });

  test('фото без файла не попадает в data.json', () {
    final CatalogData data = _sampleData();
    final Map<String, Object?> json = encodeBackupCatalog(
      data,
      <String, String>{'photo-a': 'photos/photo-a.webp'},
    );
    final BackupCatalog catalog = decodeBackupCatalog(
      jsonDecode(jsonEncode(json)),
      archivePath: 'backup.zip',
    );

    expect(catalog.anchors.first.photos, hasLength(1));
    expect(catalog.boxes.single.photos, isEmpty);
    expect(catalog.items.single.photos, isEmpty);
  });

  test('пустые необязательные поля читаются значениями по умолчанию', () {
    final Map<String, Object?> json = <String, Object?>{
      'format': kBackupFormatName,
      'formatVersion': kBackupFormatVersion,
      'anchors': <Object?>[
        <String, Object?>{
          'id': 'a1',
          'name': 'Якорь',
          'nfcUid': null,
          'neighborIds': <Object?>[],
          'photos': <Object?>[],
          'createdAt': '2026-12-19T10:30:00.000Z',
          'updatedAt': '2026-12-19T10:30:00.000Z',
        },
      ],
      'boxes': <Object?>[],
      'items': <Object?>[],
      'tagTypes': <Object?>[],
      'tags': <Object?>[],
    };

    final BackupCatalog catalog = decodeBackupCatalog(
      json,
      archivePath: 'backup.zip',
    );

    expect(catalog.anchors.single.description, '');
    expect(catalog.anchors.single.photos, isEmpty);
  });

  test('неизвестная версия формата отвергается', () {
    final Map<String, Object?> json = encodeBackupCatalog(
      _sampleData(),
      _allPhotos(),
    )..['formatVersion'] = 2;

    expect(
      () => decodeBackupCatalog(json, archivePath: 'backup.zip'),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.unsupportedVersion,
        ),
      ),
    );
  });

  test('чужой формат и битые поля отвергаются', () {
    final Map<String, Object?> json = encodeBackupCatalog(
      _sampleData(),
      _allPhotos(),
    );

    expect(
      () => decodeBackupCatalog(
        Map<String, Object?>.of(json)..['format'] = 'other',
        archivePath: 'backup.zip',
      ),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => decodeBackupCatalog(
        Map<String, Object?>.of(json)..['anchors'] = 'нет',
        archivePath: 'backup.zip',
      ),
      throwsA(isA<BackupException>()),
    );
  });

  test('повторяющийся id сущности отвергается', () {
    final Map<String, Object?> json = encodeBackupCatalog(
      _sampleData(),
      _allPhotos(),
    );
    final List<Object?> boxes = json['boxes']! as List<Object?>;
    (boxes.single! as Map<String, Object?>)['id'] = 'anchor-1';

    expect(
      () => decodeBackupCatalog(json, archivePath: 'backup.zip'),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.invalidData,
        ),
      ),
    );
  });

  test('небезопасный путь фото отвергается', () {
    final Map<String, Object?> json = encodeBackupCatalog(
      _sampleData(),
      _allPhotos(),
    );
    final List<Object?> anchors = json['anchors']! as List<Object?>;
    final Map<String, Object?> anchor = anchors.first! as Map<String, Object?>;
    final List<Object?> photos = anchor['photos']! as List<Object?>;
    (photos.single! as Map<String, Object?>)['file'] = '../secret.webp';

    expect(
      () => decodeBackupCatalog(json, archivePath: 'backup.zip'),
      throwsA(isA<BackupException>()),
    );
  });

  test('имя архива содержит дату и время', () {
    expect(
      backupFileName(DateTime(2026, 12, 19, 18, 5)),
      'entresol-2026-12-19_1805.asl',
    );
  });

  test('расширение файла резервной копии — .asl', () {
    expect(hasBackupFileExtension('/tmp/entresol-2026-12-19_1805.asl'), isTrue);
    expect(hasBackupFileExtension(r'C:\backup\File.ASL'), isTrue);
    expect(hasBackupFileExtension('/tmp/backup.zip'), isFalse);
    expect(hasBackupFileExtension('/tmp/backup'), isFalse);
    expect(hasBackupFileExtension('/tmp/.asl'), isFalse);
  });

  test('формат фото определяется по первым байтам', () {
    expect(
      photoFileExtension(
        Uint8List.fromList(<int>[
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
        ]),
      ),
      'webp',
    );
    expect(
      photoFileExtension(Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0])),
      'jpg',
    );
    expect(
      photoFileExtension(Uint8List.fromList(<int>[0x89, 0x50, 0x4E, 0x47])),
      'png',
    );
    expect(photoFileExtension(Uint8List.fromList(<int>[1, 2, 3])), 'bin');
  });
}
