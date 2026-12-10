import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/models/nfc_tag.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

CatalogStore _storeWithShelf() {
  final CatalogStore store = CatalogStore();
  store.addGeoTag('G-1');
  store.addGeoTag('G-2');
  return store;
}

void main() {
  group('реестр NFC-меток', () {
    test('географические точки создаются по одному UID', () {
      final CatalogStore store = _storeWithShelf();

      expect(store.geoTags, hasLength(2));
      expect(store.tagByUid('G-1')?.kind, NfcTagKind.geo);
      expect(store.findByUid('G-1'), isA<NfcTag>());
    });

    test('повтор UID запрещён', () {
      final CatalogStore store = _storeWithShelf();
      expect(() => store.addGeoTag('G-1'), throwsStateError);
    });

    test('соседство симметрично', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag first = store.geoTags.first;
      final NfcTag second = store.geoTags.last;

      store.setNeighbors(first.id, <String>[second.id]);

      expect(store.tagById(first.id)!.neighborIds, <String>[second.id]);
      expect(store.tagById(second.id)!.neighborIds, <String>[first.id]);
      expect(store.neighborsOf(second.id).single.id, first.id);
    });

    test('снятие соседства убирает обе стороны', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag first = store.geoTags.first;
      final NfcTag second = store.geoTags.last;
      store.setNeighbors(first.id, <String>[second.id]);

      store.setNeighbors(first.id, const <String>[]);

      expect(store.tagById(first.id)!.neighborIds, isEmpty);
      expect(store.tagById(second.id)!.neighborIds, isEmpty);
    });

    test('метка без соседей допустима', () {
      final CatalogStore store = _storeWithShelf();
      expect(store.neighborsOf(store.geoTags.first.id), isEmpty);
    });

    test('relationTo различает цель, соседа и чужую метку', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag target = store.geoTags.first;
      final NfcTag neighbor = store.geoTags.last;
      final NfcTag stranger = store.addGeoTag('G-3');
      store.setNeighbors(target.id, <String>[neighbor.id]);

      expect(store.relationTo(target.id, target.id), GeoTagRelation.target);
      expect(store.relationTo(neighbor.id, target.id), GeoTagRelation.neighbor);
      expect(store.relationTo(stranger.id, target.id), GeoTagRelation.other);
    });

    test('нельзя удалить точку, на которую ссылается метка коробки', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: geo.id,
      );

      expect(() => store.removeGeoTag(geo.id), throwsStateError);
    });
  });

  group('коробки и их метки', () {
    test('коробка без метки создаётся', () {
      final CatalogStore store = _storeWithShelf();
      final Box box = store.addBox(label: 'Коробка 1');

      expect(box.tagId, isNull);
      expect(store.tagOfBox(box.id), isNull);
    });

    test('метка коробки знает свой район', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      final Box box = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: geo.id,
      );

      expect(store.tagOfBox(box.id)?.uid, 'B-1');
      expect(store.geoTagOfBox(box.id)?.id, geo.id);
      expect(store.boxByUid('B-1')?.id, box.id);
      expect(store.boxesInGeo(geo.id).single.id, box.id);
    });

    test('метке коробки нужен район', () {
      final CatalogStore store = _storeWithShelf();
      expect(
        () => store.addBox(label: 'Коробка 1', uid: 'B-1'),
        throwsStateError,
      );
    });

    test('переклейка молча переносит метку на другую коробку', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      final Box first = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: geo.id,
      );
      final Box second = store.addBox(
        label: 'Коробка 2',
        uid: 'B-1',
        geoTagId: geo.id,
      );

      expect(store.boxById(first.id)!.tagId, isNull);
      expect(store.tagOfBox(second.id)?.uid, 'B-1');
      expect(store.boxByUid('B-1')!.id, second.id);
    });

    test('метку географической точки нельзя наклеить на коробку', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;

      expect(
        () => store.addBox(label: 'Коробка 1', uid: 'G-2', geoTagId: geo.id),
        throwsStateError,
      );
    });

    test('район метки можно сменить', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag first = store.geoTags.first;
      final NfcTag second = store.geoTags.last;
      final Box box = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: first.id,
      );

      store.setBoxGeoTag(box.id, second.id);

      expect(store.geoTagOfBox(box.id)?.id, second.id);
      expect(store.boxesInGeo(first.id), isEmpty);
      expect(store.boxesInGeo(second.id), hasLength(1));
    });

    test('метку можно снять без удаления из реестра', () {
      final CatalogStore store = _storeWithShelf();
      final Box box = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: store.geoTags.first.id,
      );

      store.clearBoxTag(box.id);

      expect(store.boxById(box.id)!.tagId, isNull);
      expect(store.tagByUid('B-1'), isNotNull);
    });

    test('нельзя удалить коробку, в которой лежат вещи', () {
      final CatalogStore store = _storeWithShelf();
      final Box box = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: store.geoTags.first.id,
      );
      store.addItem(name: 'Кроссовки', boxId: box.id);

      expect(() => store.removeBox(box.id), throwsStateError);
    });
  });

  group('вещи', () {
    late CatalogStore store;
    late Box firstBox;
    late Box secondBox;

    setUp(() {
      store = _storeWithShelf();
      final String geoTagId = store.geoTags.first.id;
      firstBox = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: geoTagId,
      );
      secondBox = store.addBox(
        label: 'Коробка 2',
        uid: 'B-2',
        geoTagId: geoTagId,
      );
    });

    test('вещь без коробки не создаётся', () {
      expect(
        () => store.addItem(name: 'Кроссовки', boxId: 'нет-такой'),
        throwsStateError,
      );
    });

    test('перекладывание меняет коробку', () {
      final Item item =
          store.addItem(name: 'Кроссовки белые', boxId: firstBox.id);

      store.moveItem(item.id, secondBox.id);

      expect(store.itemById(item.id)?.boxId, secondBox.id);
      expect(store.itemsIn(firstBox.id), isEmpty);
      expect(store.itemsIn(secondBox.id), hasLength(1));
    });

    test('счётчик вещей в коробке', () {
      store.addItem(name: 'Кроссовки', boxId: firstBox.id);
      store.addItem(name: 'Ботинки', boxId: firstBox.id);

      expect(store.itemCount(firstBox.id), 2);
      expect(store.itemCount(secondBox.id), 0);
    });

    test('поиск по названию без учёта регистра', () {
      store.addItem(name: 'Кроссовки белые', boxId: firstBox.id);
      store.addItem(name: 'Ботинки зимние', boxId: secondBox.id);

      expect(store.searchItems('кросс'), hasLength(1));
      expect(store.searchItems('ЗИМН'), hasLength(1));
      expect(store.searchItems(''), hasLength(2));
    });
  });

  group('фотографии вещи', () {
    late CatalogStore store;
    late Item item;

    setUp(() {
      store = _storeWithShelf();
      final Box box = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: store.geoTags.first.id,
      );
      item = store.addItem(name: 'Кроссовки', boxId: box.id);
    });

    test('первое добавленное фото становится по умолчанию', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg');

      final Item updated = store.itemById(item.id)!;
      expect(updated.defaultPhotoPath, 'photos/a.jpg');
      expect(updated.defaultPhoto?.path, 'photos/a.jpg');
    });

    test('можно назначить другое фото по умолчанию', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg');
      store.addItemPhoto(item.id, path: 'photos/b.jpg');

      store.setDefaultPhoto(item.id, 'photos/b.jpg');

      expect(store.itemById(item.id)!.defaultPhotoPath, 'photos/b.jpg');
    });

    test('удаление основного фото делает основным первое оставшееся', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg');
      store.addItemPhoto(item.id, path: 'photos/b.jpg');

      store.removeItemPhoto(item.id, 'photos/a.jpg');

      expect(store.itemById(item.id)!.defaultPhotoPath, 'photos/b.jpg');
    });

    test('описание фото сохраняется и меняется', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg', caption: 'вид сбоку');
      store.updateItemPhotoCaption(item.id, 'photos/a.jpg', 'чек');

      expect(store.itemById(item.id)!.photos.single.caption, 'чек');
    });

    test('повторный путь не добавляется', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg');

      expect(
        () => store.addItemPhoto(item.id, path: 'photos/a.jpg'),
        throwsStateError,
      );
    });
  });

  group('теги', () {
    late CatalogStore store;
    late TagType seasonType;
    late TagType ownerType;
    late Tag summer;
    late Tag winter;
    late Tag sveta;
    late Box box;

    setUp(() {
      store = _storeWithShelf();
      box = store.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: store.geoTags.first.id,
      );
      seasonType = store.addTagType('Сезон');
      ownerType = store.addTagType('Владелец');
      summer = store.addTag(tagTypeId: seasonType.id, name: 'Летняя');
      winter = store.addTag(tagTypeId: seasonType.id, name: 'Зимняя');
      sveta = store.addTag(tagTypeId: ownerType.id, name: 'Светина');
    });

    test('виды тегов упорядочены по рангу', () {
      expect(
        store.tagTypes.map((TagType type) => type.name),
        <String>['Сезон', 'Владелец'],
      );
      expect(
        store.tagsOfType(seasonType.id).map((Tag tag) => tag.name),
        <String>['Зимняя', 'Летняя'],
      );
    });

    test('сортировка по рангу, а не по алфавиту', () {
      store.updateTagType(ownerType.copyWith(rank: 0));
      store.updateTagType(seasonType.copyWith(rank: 5));

      expect(
        store.tagTypes.map((TagType type) => type.name),
        <String>['Владелец', 'Сезон'],
      );
    });

    test('повтор вида тегов запрещён', () {
      expect(() => store.addTagType('Сезон'), throwsStateError);
    });

    test('повтор тега внутри вида запрещён', () {
      expect(
        () => store.addTag(tagTypeId: seasonType.id, name: 'Летняя'),
        throwsStateError,
      );
    });

    test('у вещи несколько тегов разных видов', () {
      final Item item = store.addItem(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      expect(
        store.tagsOfItem(item.id).map((Tag tag) => tag.name),
        <String>['Летняя', 'Светина'],
      );
    });

    test('два тега одного вида у вещи запрещены', () {
      expect(
        () => store.addItem(
          name: 'Босоножки',
          boxId: box.id,
          tagIds: <String>[summer.id, winter.id],
        ),
        throwsStateError,
      );
    });

    test('тег неизвестного вида не принимается', () {
      expect(
        () => store.addItem(
          name: 'Босоножки',
          boxId: box.id,
          tagIds: <String>['нет'],
        ),
        throwsStateError,
      );
    });

    test('setItemTags заменяет набор тегов', () {
      final Item item = store.addItem(
        name: 'Сапоги',
        boxId: box.id,
        tagIds: <String>[winter.id],
      );

      store.setItemTags(item.id, <String>[summer.id, sveta.id]);

      expect(store.itemById(item.id)!.tagIds, <String>[summer.id, sveta.id]);
    });

    test('фильтрация по тегам', () {
      store.addItem(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );
      store.addItem(
        name: 'Сапоги',
        boxId: box.id,
        tagIds: <String>[winter.id],
      );

      expect(store.itemsWithTag(summer.id).single.name, 'Босоножки');
      expect(
        store.itemsWithAnyTag(<String>[summer.id, winter.id]),
        hasLength(2),
      );
    });

    test('удаление тега снимает его с вещей', () {
      final Item item = store.addItem(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTag(summer.id);

      expect(store.itemById(item.id)!.tagIds, <String>[sveta.id]);
    });

    test('удаление вида тегов снимает его значения с вещей', () {
      final Item item = store.addItem(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTagType(seasonType.id);

      expect(store.itemById(item.id)!.tagIds, <String>[sveta.id]);
      expect(store.tagsOfType(seasonType.id), isEmpty);
    });
  });

  group('файл каталога', () {
    test('JSON переживает сохранение и восстановление', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      final NfcTag other = store.geoTags.last;
      store.setNeighbors(geo.id, <String>[other.id]);
      final Box box = store.addBox(
        label: 'Коробка 12',
        uid: 'B-12',
        geoTagId: geo.id,
        description: 'Зимняя обувь',
      );
      store.addItem(
        name: 'Сапоги',
        boxId: box.id,
        description: 'Зимние, 42',
        photos: const <ItemPhoto>[
          ItemPhoto(path: 'photos/sapogi.jpg'),
          ItemPhoto(path: 'photos/chek.jpg', caption: 'чек'),
        ],
      );

      final CatalogStore restored =
          CatalogStore.fromJsonString(store.toJsonString());

      expect(restored.geoTags, hasLength(2));
      expect(restored.boxes.single.label, 'Коробка 12');
      expect(restored.tagOfBox(restored.boxes.single.id)?.uid, 'B-12');
      expect(
        restored.geoTagOfBox(restored.boxes.single.id)?.id,
        geo.id,
      );
      expect(restored.items.single.name, 'Сапоги');
      expect(restored.items.single.description, 'Зимние, 42');
      expect(restored.items.single.photos, hasLength(2));
      expect(restored.items.single.defaultPhotoPath, 'photos/sapogi.jpg');
      expect(restored.items.single.photos.last.caption, 'чек');
      expect(restored.tagById(geo.id)!.neighborIds, <String>[other.id]);
    });

    test('импорт заменяет содержимое целиком', () {
      final CatalogStore source = _storeWithShelf();
      source.addBox(
        label: 'Коробка 1',
        uid: 'B-1',
        geoTagId: source.geoTags.first.id,
      );

      final CatalogStore target = CatalogStore();
      target.addGeoTag('G-OLD');
      target.replaceWith(source);

      expect(target.geoTags, hasLength(2));
      expect(target.boxes, hasLength(1));
      expect(target.tagByUid('G-OLD'), isNull);
    });
  });
}
