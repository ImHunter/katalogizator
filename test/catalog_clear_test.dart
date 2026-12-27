import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item_photo.dart';

void main() {
  test('clearAll очищает каталог и не удаляет файл фото на диске', () async {
    final Directory dir = Directory.systemTemp.createTempSync(
      'katalogizator_clear_test_',
    );
    addTearDown(() {
      if (dir.existsSync()) {
        dir.deleteSync(recursive: true);
      }
    });
    final File photoFile = File('${dir.path}/photo.webp')
      ..writeAsBytesSync(<int>[1, 2, 3, 4]);
    final CatalogStore store = CatalogStore();
    store.addItem(name: 'Вещь');
    store.addPhoto(
      store.items.single.id,
      path: photoFile.path,
      origin: PhotoOrigin.gallery,
    );
    store.addTagType('Цвет');
    store.addTag(tagTypeId: store.tagTypes.single.id, name: 'Красный');
    expect(store.items.single.photos, hasLength(1));

    await store.clearAll();

    expect(store.anchors, isEmpty);
    expect(store.boxes, isEmpty);
    expect(store.items, isEmpty);
    expect(store.tagTypes, isEmpty);
    expect(store.tags, isEmpty);
    expect(photoFile.existsSync(), isTrue);
  });
}
