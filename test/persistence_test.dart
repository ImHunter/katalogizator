import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/core/tag_colors.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_undo.dart';
import 'package:katalogizator/data/db/app_database.dart' show AppDatabase;
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/data/db/db_settings_storage.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

class _FlakyPersistence extends CatalogPersistence {
  _FlakyPersistence(super.db);

  int failuresLeft = 1;

  @override
  Future<void> save(CatalogData data) async {
    if (failuresLeft > 0) {
      failuresLeft--;
      throw StateError('диск переполнен');
    }
    await super.save(data);
  }
}

class _CountingPersistence extends CatalogPersistence {
  _CountingPersistence(super.db);

  int saves = 0;

  @override
  Future<void> save(CatalogData data) async {
    saves++;
    await super.save(data);
  }
}

Future<int> _totalChanges(AppDatabase db) async {
  final row = await db
      .customSelect('SELECT total_changes() AS value')
      .getSingle();
  return row.read<int>('value');
}

void main() {
  late AppDatabase db;
  late CatalogPersistence persistence;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    persistence = CatalogPersistence(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('снимок каталога сохраняется и читается обратно', () async {
    final Anchor anchor = Anchor(
      id: 'a1',
      name: 'Левый отсек',
      nfcUid: 'A-1',
      neighborIds: const <String>['a2'],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final Anchor second = Anchor(
      id: 'a2',
      name: 'Правый отсек',
      nfcUid: 'A-2',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final Box box = Box(
      id: 'b1',
      name: 'Зимняя обувь',
      nfcUid: 'B-1',
      anchorId: 'a1',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final Item item = Item(
      id: 'i1',
      name: 'Кроссовки',
      boxId: 'b1',
      tagIds: const <String>['t1'],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final TagType season = TagType(
      id: 'tt1',
      name: 'Сезон',
      color: kTagTypeColors[2],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final Tag summer = Tag(
      id: 't1',
      tagTypeId: 'tt1',
      name: 'Летняя',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    await persistence.save(
      CatalogData(
        anchors: <Anchor>[anchor, second],
        boxes: <Box>[box],
        items: <Item>[item],
        tagTypes: <TagType>[season],
        tags: <Tag>[summer],
      ),
    );

    final CatalogData loaded = await persistence.load();

    expect(loaded.anchors, hasLength(2));
    expect(loaded.anchors.first.neighborIds, <String>['a2']);
    expect(loaded.anchors.first.nfcUid, 'A-1');
    expect(loaded.anchors.last.nfcUid, 'A-2');
    expect(loaded.boxes.single.anchorId, 'a1');
    expect(loaded.boxes.single.nfcUid, 'B-1');
    expect(loaded.items.single.boxId, 'b1');
    expect(loaded.items.single.tagIds, <String>['t1']);
    expect(loaded.tagTypes.single.name, 'Сезон');
    expect(loaded.tagTypes.single.color, kTagTypeColors[2]);
    expect(loaded.tags.single.name, 'Летняя');
  });

  test('якорь и коробка без NFC сохраняются и читаются', () async {
    final DateTime moment = DateTime(2026);
    final Anchor anchor = Anchor(
      id: 'a1',
      name: 'Якорь',
      nfcUid: null,
      createdAt: moment,
      updatedAt: moment,
    );
    final Box box = Box(
      id: 'b1',
      name: 'Коробка',
      nfcUid: null,
      anchorId: anchor.id,
      createdAt: moment,
      updatedAt: moment,
    );

    await persistence.save(
      CatalogData(anchors: <Anchor>[anchor], boxes: <Box>[box]),
    );

    final CatalogData loaded = await persistence.load();

    expect(loaded.anchors.single.nfcUid, isNull);
    expect(loaded.boxes.single.nfcUid, isNull);
    expect(loaded.boxes.single.anchorId, anchor.id);
  });

  test('реестр не даёт записать одну метку якорю и коробке', () async {
    await expectLater(
      persistence.save(
        CatalogData(
          anchors: <Anchor>[
            Anchor(
              id: 'a1',
              name: 'Якорь',
              nfcUid: 'SAME',
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          ],
          boxes: <Box>[
            Box(
              id: 'b1',
              name: 'Коробка',
              nfcUid: 'SAME',
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          ],
        ),
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('фотографии сохраняются по порядку', () async {
    final Item item = Item(
      id: 'i1',
      name: 'Кроссовки',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    await persistence.save(CatalogData(items: <Item>[item]));

    final CatalogStore store = CatalogStore(
      items: <Item>[item],
      persistence: persistence,
    );
    store.addPhoto(item.id, path: 'photos/a.jpg', caption: 'чек');
    store.addPhoto(item.id, path: 'photos/b.jpg');
    await store.flush();

    final CatalogData loaded = await persistence.load();

    expect(loaded.items.single.photos.map((ItemPhoto p) => p.path), <String>[
      'photos/a.jpg',
      'photos/b.jpg',
    ]);
  });

  test('хранилище загружает то, что сохранил предыдущий запуск', () async {
    final CatalogStore first = CatalogStore(persistence: persistence);
    first.addAnchor(name: 'Левый отсек', nfcUid: 'A-1');
    final Box box = first.addBox(name: 'Коробка', nfcUid: 'B-1');
    first.addItem(name: 'Кеды', boxId: box.id);
    await first.flush();

    final CatalogStore second = CatalogStore(persistence: persistence);
    await second.load();

    expect(second.anchors, hasLength(1));
    expect(second.boxes, hasLength(1));
    expect(second.items.single.name, 'Кеды');
    expect(second.items.single.boxId, second.boxes.single.id);
  });

  test('ошибка записи не ломает очередь сохранения', () async {
    final _FlakyPersistence flaky = _FlakyPersistence(db)..failuresLeft = 1;
    final CatalogStore store = CatalogStore(persistence: flaky);

    // Первая запись падает — очередь не должна умереть.
    store.addAnchor(name: 'Первый', nfcUid: 'A-1');
    store.addAnchor(name: 'Второй', nfcUid: 'A-2');
    await store.flush();

    expect(store.lastSaveError, isNotNull);

    // Следующее изменение снова пишется, ошибка сбрасывается.
    store.addBox(name: 'Коробка', nfcUid: 'B-1');
    await store.flush();

    expect(store.lastSaveError, isNull);

    final CatalogData loaded = await persistence.load();
    expect(loaded.anchors, hasLength(2));
    expect(loaded.boxes, hasLength(1));
  });

  test('несколько изменений подряд пишутся одним сохранением', () async {
    final _CountingPersistence counting = _CountingPersistence(db);
    final CatalogStore store = CatalogStore(persistence: counting);

    store.addAnchor(name: 'Первый', nfcUid: 'A-1');
    store.addAnchor(name: 'Второй', nfcUid: 'A-2');
    await store.flush();

    expect(counting.saves, 1);
    expect((await counting.load()).anchors, hasLength(2));
  });

  test('ручной повтор сохраняет каталог после ошибки', () async {
    final _FlakyPersistence flaky = _FlakyPersistence(db)..failuresLeft = 1;
    final CatalogStore store = CatalogStore(persistence: flaky);
    store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    await store.flush();
    expect(store.lastSaveError, isNotNull);

    await store.retrySave();

    expect(store.lastSaveError, isNull);
    expect((await flaky.load()).anchors, hasLength(1));
  });

  test('ошибка записи повторяется автоматически с задержкой', () async {
    final _FlakyPersistence flaky = _FlakyPersistence(db)..failuresLeft = 2;
    final CatalogStore store = CatalogStore(
      persistence: flaky,
      retryBaseDelay: const Duration(milliseconds: 10),
    );
    addTearDown(store.dispose);
    store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    await store.flush();
    expect(store.lastSaveError, isNotNull);

    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(store.lastSaveError, isNull);
    expect((await flaky.load()).anchors, hasLength(1));
  });

  test('изменение вещи обновляет только её строку', () async {
    final DateTime moment = DateTime(2026);
    final Anchor anchor = Anchor(
      id: 'a1',
      name: 'Якорь',
      nfcUid: 'A-1',
      createdAt: moment,
      updatedAt: moment,
    );
    final Box box = Box(
      id: 'b1',
      name: 'Коробка',
      nfcUid: 'B-1',
      anchorId: anchor.id,
      createdAt: moment,
      updatedAt: moment,
    );
    final ItemPhoto photo = ItemPhoto(
      id: 'p1',
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      createdAt: moment,
      modifiedAt: moment,
    );
    final Item item = Item(
      id: 'i1',
      name: 'Кеды',
      boxId: box.id,
      photos: <ItemPhoto>[photo],
      tagIds: const <String>['t1'],
      createdAt: moment,
      updatedAt: moment,
    );
    final TagType type = TagType(
      id: 'tt1',
      name: 'Сезон',
      color: kTagTypeColors[1],
      createdAt: moment,
      updatedAt: moment,
    );
    final Tag tag = Tag(
      id: 't1',
      tagTypeId: type.id,
      name: 'Лето',
      createdAt: moment,
      updatedAt: moment,
    );
    final CatalogData initial = CatalogData(
      anchors: <Anchor>[anchor],
      boxes: <Box>[box],
      items: <Item>[item],
      tagTypes: <TagType>[type],
      tags: <Tag>[tag],
    );
    await persistence.save(initial);

    final int before = await _totalChanges(db);
    await persistence.save(
      CatalogData(
        anchors: initial.anchors,
        boxes: initial.boxes,
        items: <Item>[item.copyWith(name: 'Ботинки')],
        tagTypes: initial.tagTypes,
        tags: initial.tags,
      ),
    );
    final int after = await _totalChanges(db);

    expect(after - before, 1);
    final CatalogData loaded = await persistence.load();
    expect(loaded.items.single.name, 'Ботинки');
    final ItemPhoto loadedPhoto = loaded.items.single.photos.single;
    expect(loadedPhoto.bytes, isNull);
    expect(loadedPhoto.inDatabase, isTrue);
    expect(await persistence.loadPhotoBytes(loadedPhoto.id), photo.bytes);
  });

  test('байты фото сохраняются в отдельной таблице', () async {
    final DateTime moment = DateTime(2026);
    final Item item = Item(
      id: 'i1',
      name: 'Кроссовки',
      createdAt: moment,
      updatedAt: moment,
    );
    final CatalogStore store = CatalogStore(
      items: <Item>[item],
      persistence: persistence,
    );
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
    store.addPhoto(item.id, bytes: bytes, origin: PhotoOrigin.camera);
    await store.flush();

    final CatalogData loaded = await persistence.load();
    final ItemPhoto loadedPhoto = loaded.items.single.photos.single;

    expect(loadedPhoto.bytes, isNull);
    expect(loadedPhoto.inDatabase, isTrue);
    expect(await persistence.loadPhotoBytes(loadedPhoto.id), bytes);
    expect(loadedPhoto.origin, PhotoOrigin.camera);
  });

  test('фото из базы переживают загрузку и следующую правку', () async {
    final CatalogStore first = CatalogStore(persistence: persistence);
    final Box box = first.addBox(name: 'Коробка', nfcUid: 'B-1');
    final Item item = first.addItem(name: 'Кеды', boxId: box.id);
    final Uint8List bytes = Uint8List.fromList(<int>[7, 8, 9]);
    first.addPhoto(item.id, bytes: bytes, origin: PhotoOrigin.camera);
    await first.flush();

    final CatalogStore second = CatalogStore(persistence: persistence);
    await second.load();

    expect(second.items.single.photos, hasLength(1));
    final ItemPhoto lazyPhoto = second.items.single.photos.single;
    expect(lazyPhoto.bytes, isNull);
    expect(lazyPhoto.inDatabase, isTrue);
    expect(await second.photoBytes(lazyPhoto), bytes);

    second.updateItem(second.items.single.copyWith(name: 'Ботинки'));
    await second.flush();

    final CatalogData loaded = await persistence.load();
    expect(loaded.items.single.name, 'Ботинки');
    expect(loaded.items.single.photos.single.bytes, isNull);
    expect(
      await persistence.loadPhotoBytes(loaded.items.single.photos.single.id),
      bytes,
    );
  });

  test('отмена удаления ленивого фото возвращает его blob', () async {
    final CatalogStore writer = CatalogStore(persistence: persistence);
    final Item item = writer.addItem(name: 'Кеды');
    final Uint8List bytes = Uint8List.fromList(<int>[4, 5, 6]);
    writer.addPhoto(item.id, bytes: bytes, origin: PhotoOrigin.camera);
    await writer.flush();

    final CatalogStore store = CatalogStore(persistence: persistence);
    await store.load();
    final ItemPhoto lazy = store.items.single.photos.single;
    expect(lazy.bytes, isNull);
    expect(lazy.inDatabase, isTrue);

    final CatalogUndo? undo = await store.removePhoto(item.id, lazy.id);
    await store.flush();
    expect((await persistence.load()).items.single.photos, isEmpty);
    expect(await persistence.loadPhotoBytes(lazy.id), isNull);

    undo!.undo();
    await store.flush();

    final ItemPhoto restored =
        (await persistence.load()).items.single.photos.single;
    expect(restored.inDatabase, isTrue);
    expect(await persistence.loadPhotoBytes(restored.id), bytes);
  });

  test('отмена удаления вещи с ленивым фото возвращает его blob', () async {
    final CatalogStore writer = CatalogStore(persistence: persistence);
    final Item item = writer.addItem(name: 'Кеды');
    final Uint8List bytes = Uint8List.fromList(<int>[7, 8, 9]);
    writer.addPhoto(item.id, bytes: bytes, origin: PhotoOrigin.camera);
    await writer.flush();

    final CatalogStore store = CatalogStore(persistence: persistence);
    await store.load();
    expect(store.items.single.photos.single.bytes, isNull);

    final CatalogUndo? undo = await store.removeItem(item.id);
    await store.flush();
    expect((await persistence.load()).items, isEmpty);

    undo!.undo();
    await store.flush();

    final CatalogData loaded = await persistence.load();
    final ItemPhoto restored = loaded.items.single.photos.single;
    expect(restored.inDatabase, isTrue);
    expect(await persistence.loadPhotoBytes(restored.id), bytes);
  });

  test('отмена удаления записывается в базу', () async {
    final CatalogStore store = CatalogStore(persistence: persistence);
    final Box box = store.addBox(name: 'Коробка', nfcUid: 'B-1');
    final Item item = store.addItem(name: 'Кеды', boxId: box.id);
    await store.flush();

    final CatalogUndo? undo = await store.removeItem(item.id);
    await store.flush();
    expect((await persistence.load()).items, isEmpty);

    undo!.undo();
    await store.flush();

    final CatalogData loaded = await persistence.load();
    expect(loaded.items.single.id, item.id);
    expect(loaded.items.single.boxId, box.id);
  });

  test('настройки в базе читаются и удаляются', () async {
    final DbSettingsStorage storage = DbSettingsStorage(db);

    await storage.save(
      const AppSettingsSnapshot(
        locale: Locale('ru'),
        photoStorage: PhotoStorageMode.fileSystem,
      ),
    );
    final AppSettingsSnapshot loaded = await storage.load();

    expect(loaded.locale, const Locale('ru'));
    expect(loaded.photoStorage, PhotoStorageMode.fileSystem);

    await storage.save(const AppSettingsSnapshot());
    expect((await storage.load()).locale, isNull);
  });
}
