import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/db/app_database.dart' show AppDatabase;
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/photo_converter.dart';

PhotoConverter _converter(
  String root, {
  Future<Uint8List> Function(String sourcePath)? encode,
}) {
  return PhotoConverter(
    dataRoot: root,
    encode: encode ?? (String _) async => Uint8List.fromList(<int>[9, 9]),
  );
}

void main() {
  late Directory temp;
  late String root;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('katalogizator_convert_');
    root = '${temp.path}/data';
    Directory(root).createSync(recursive: true);
  });

  tearDown(() {
    if (temp.existsSync()) {
      temp.deleteSync(recursive: true);
    }
  });

  test('база → файлы: имя из вида, id сущности, названия и id фото',
      () async {
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Кроссовки белые');
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
    final DateTime modified = DateTime(2026, 1, 2, 3, 5, 6);
    final ItemPhoto photo = store.addPhoto(
      item.id,
      bytes: bytes,
      origin: PhotoOrigin.camera,
      createdAt: DateTime(2026, 1, 2, 3, 4, 5),
      modifiedAt: modified,
    );
    final PhotoConverter converter = _converter(root);

    expect(converter.countToConvert(store, PhotoStorageMode.fileSystem), 1);
    final PhotoConversionResult result =
        await converter.convert(store, PhotoStorageMode.fileSystem);

    expect(result.total, 1);
    expect(result.converted, 1);
    expect(result.failed, 0);
    expect(result.saveError, isNull);
    final ItemPhoto converted = store.itemById(item.id)!.photos.single;
    expect(converted.bytes, isNull);
    final String expectedName =
        'item_${item.id}_Кроссовки_белые_${photo.id}.webp';
    expect(converted.path, '$root/photos/$expectedName');
    final File file = File(converted.path!);
    expect(file.existsSync(), isTrue);
    expect(file.readAsBytesSync(), bytes);
    // Даты съёмки восстановлены на файле.
    final DateTime actual = file.lastModifiedSync();
    expect(actual.difference(modified).inSeconds.abs(), lessThanOrEqualTo(2));
  });

  test('база → файлы: галерейное фото с доступным исходником остаётся на нём',
      () async {
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Куртка');
    final File original = File('${temp.path}/gallery.jpg')
      ..writeAsBytesSync(<int>[7, 7, 7]);
    final ItemPhoto photo = store.addPhoto(
      item.id,
      bytes: Uint8List.fromList(<int>[1, 2]),
      origin: PhotoOrigin.gallery,
      sourcePath: original.path,
    );
    final PhotoConverter converter = _converter(root);

    final PhotoConversionResult result =
        await converter.convert(store, PhotoStorageMode.fileSystem);

    expect(result.failed, 0);
    final ItemPhoto converted = store.itemById(item.id)!.photos.single;
    expect(converted.path, original.path);
    expect(converted.bytes, isNull);
    expect(converted.sourcePath, original.path);
    expect(converted.path, isNot(contains(photo.id)));
    expect(Directory('$root/photos').existsSync(), isFalse);
  });

  test('база → файлы: недоступный исходник галереи уходит в photos/',
      () async {
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Куртка');
    final ItemPhoto photo = store.addPhoto(
      item.id,
      bytes: Uint8List.fromList(<int>[1, 2]),
      origin: PhotoOrigin.gallery,
      sourcePath: '${temp.path}/gone.jpg',
    );
    final PhotoConverter converter = _converter(root);

    final PhotoConversionResult result =
        await converter.convert(store, PhotoStorageMode.fileSystem);

    expect(result.failed, 0);
    final ItemPhoto converted = store.itemById(item.id)!.photos.single;
    expect(
      converted.path,
      '$root/photos/item_${item.id}_Куртка_${photo.id}.webp',
    );
    expect(File(converted.path!).existsSync(), isTrue);
    expect(converted.bytes, isNull);
  });

  test('две коробки с одинаковым названием получают разные имена файлов',
      () async {
    final CatalogStore store = CatalogStore();
    final Box first = store.addBox(name: 'Одинаковая', nfcUid: 'BOX-1');
    final Box second = store.addBox(name: 'Одинаковая', nfcUid: 'BOX-2');
    store.addPhoto(first.id,
        bytes: Uint8List.fromList(<int>[1]), origin: PhotoOrigin.camera);
    store.addPhoto(second.id,
        bytes: Uint8List.fromList(<int>[2]), origin: PhotoOrigin.camera);
    final PhotoConverter converter = _converter(root);

    final PhotoConversionResult result =
        await converter.convert(store, PhotoStorageMode.fileSystem);

    expect(result.converted, 2);
    expect(result.failed, 0);
    final String firstPath = store.boxById(first.id)!.photos.single.path!;
    final String secondPath = store.boxById(second.id)!.photos.single.path!;
    expect(firstPath, isNot(secondPath));
    expect(File(firstPath).existsSync(), isTrue);
    expect(File(secondPath).existsSync(), isTrue);
  });

  test('файлы → база: внутренняя копия удаляется, внешнее фото остаётся',
      () async {
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Куртка');
    final Directory photos = Directory('$root/photos')
      ..createSync(recursive: true);
    final File cameraCopy = File('${photos.path}/camera.jpg')
      ..writeAsBytesSync(<int>[1, 2, 3]);
    final File galleryOriginal = File('${temp.path}/gallery.jpg')
      ..writeAsBytesSync(<int>[4, 5, 6]);
    store.addPhoto(item.id, path: cameraCopy.path, origin: PhotoOrigin.camera);
    store.addPhoto(
      item.id,
      path: galleryOriginal.path,
      origin: PhotoOrigin.gallery,
      sourcePath: galleryOriginal.path,
    );
    final List<String> encoded = <String>[];
    final PhotoConverter converter = _converter(
      root,
      encode: (String path) async {
        encoded.add(path);
        return Uint8List.fromList(<int>[9, 9]);
      },
    );

    expect(converter.countToConvert(store, PhotoStorageMode.database), 2);
    final PhotoConversionResult result =
        await converter.convert(store, PhotoStorageMode.database);

    expect(result.total, 2);
    expect(result.converted, 2);
    expect(result.failed, 0);
    final Item updated = store.itemById(item.id)!;
    expect(updated.photos.every((ItemPhoto p) => p.bytes != null), isTrue);
    expect(updated.photos.every((ItemPhoto p) => p.path == null), isTrue);
    expect(cameraCopy.existsSync(), isFalse);
    expect(galleryOriginal.existsSync(), isTrue);
    expect(updated.photos[1].sourcePath, galleryOriginal.path);
    expect(encoded, containsAll(<String>[cameraCopy.path, galleryOriginal.path]));
  });

  test('файлы → база: отсутствующий файл в ошибках, остальные конвертируются',
      () async {
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Вещь');
    final Directory photos = Directory('$root/photos')
      ..createSync(recursive: true);
    final File ok = File('${photos.path}/ok.jpg')
      ..writeAsBytesSync(<int>[1, 2]);
    final String missing = '${photos.path}/missing.jpg';
    store.addPhoto(item.id, path: ok.path, origin: PhotoOrigin.camera);
    store.addPhoto(item.id, path: missing, origin: PhotoOrigin.camera);
    final PhotoConverter converter = _converter(root);
    final List<int> progress = <int>[];

    final PhotoConversionResult result = await converter.convert(
      store,
      PhotoStorageMode.database,
      onProgress: (PhotoConversionProgress p) => progress.add(p.done),
    );

    expect(result.total, 2);
    expect(result.converted, 1);
    expect(result.failed, 1);
    expect(result.errors.single.kind, PhotoConversionErrorKind.fileMissing);
    expect(result.errors.single.entityName, 'Вещь');
    expect(progress, <int>[1, 2]);
    final Item updated = store.itemById(item.id)!;
    expect(updated.photos[0].bytes, isNotNull);
    expect(updated.photos[0].path, isNull);
    expect(updated.photos[1].path, missing);
    expect(updated.photos[1].bytes, isNull);
  });

  test('счётчиков: уже в целевом режиме конвертировать нечего', () async {
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Вещь');
    store.addPhoto(item.id,
        bytes: Uint8List.fromList(<int>[1]), origin: PhotoOrigin.camera);
    final PhotoConverter converter = _converter(root);

    expect(converter.countToConvert(store, PhotoStorageMode.database), 0);
    final PhotoConversionResult result =
        await converter.convert(store, PhotoStorageMode.database);
    expect(result.total, 0);
    expect(result.converted, 0);
    expect(result.errors, isEmpty);
  });

  test('ленивое фото из базы конвертируется в файл и убирает blob', () async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final CatalogPersistence persistence = CatalogPersistence(db);
    final CatalogStore writer = CatalogStore(persistence: persistence);
    final Item item = writer.addItem(name: 'Кеды');
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3]);
    writer.addPhoto(item.id, bytes: bytes, origin: PhotoOrigin.camera);
    await writer.flush();

    final CatalogStore store = CatalogStore(persistence: persistence);
    await store.load();
    expect(store.items.single.photos.single.bytes, isNull);

    final PhotoConversionResult result =
        await _converter(root).convert(store, PhotoStorageMode.fileSystem);

    expect(result.converted, 1);
    final ItemPhoto converted = store.itemById(item.id)!.photos.single;
    expect(converted.inDatabase, isFalse);
    expect(converted.bytes, isNull);
    expect(File(converted.path!).readAsBytesSync(), bytes);
    expect(await persistence.loadPhotoBytes(converted.id), isNull);
  });
}
