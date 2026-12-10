import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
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
  group('реестр меток', () {
    test('географические точки создаются по UID', () {
      final CatalogStore store = _storeWithShelf();

      expect(store.geoTags, hasLength(2));
      expect(store.tagByUid('G-1')?.kind, NfcTagKind.geo);
      expect(store.tagByUid('G-1')?.isGeo, isTrue);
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

    test('нельзя удалить точку, на которую ссылается коробка', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      store.addBoxTag(uid: 'B-1', geoTagId: geo.id);

      expect(() => store.removeNfcTag(geo.id), throwsStateError);
    });
  });

  group('коробка — это метка', () {
    test('метке коробки нужен район', () {
      final CatalogStore store = _storeWithShelf();
      expect(
        () => store.addBoxTag(uid: 'B-1', geoTagId: 'нет-такой'),
        throwsStateError,
      );
    });

    test('подпись и описание хранятся на метке', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag box = store.addBoxTag(
        uid: 'B-1',
        geoTagId: store.geoTags.first.id,
        label: 'Коробка 12',
        description: 'Зимняя обувь',
      );

      expect(box.isBox, isTrue);
      expect(box.label, 'Коробка 12');
      expect(box.description, 'Зимняя обувь');
      expect(box.displayName, 'Коробка 12');
    });

    test('подписи коробок не уникальны', () {
      final CatalogStore store = _storeWithShelf();
      final String geoId = store.geoTags.first.id;
      store.addBoxTag(uid: 'B-1', geoTagId: geoId, label: 'Коробка 12');
      store.addBoxTag(uid: 'B-2', geoTagId: geoId, label: 'Коробка 12');

      expect(
        store.boxTags.where((NfcTag t) => t.label == 'Коробка 12'),
        hasLength(2),
      );
    });

    test('без подписи показывается UID', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag box =
          store.addBoxTag(uid: 'B-1', geoTagId: store.geoTags.first.id);

      expect(box.displayName, 'B-1');
    });

    test('коробки группируются по точке', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      final NfcTag box = store.addBoxTag(uid: 'B-1', geoTagId: geo.id);

      expect(store.boxesInGeo(geo.id).single.id, box.id);
      expect(store.boxesInGeo(store.geoTags.last.id), isEmpty);
    });

    test('нельзя удалить коробку, в которой лежат вещи', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag box =
          store.addBoxTag(uid: 'B-1', geoTagId: store.geoTags.first.id);
      store.addItem(name: 'Кроссовки', boxTagId: box.id);

      expect(() => store.removeNfcTag(box.id), throwsStateError);
    });

    test('пустую коробку удалить можно', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag box =
          store.addBoxTag(uid: 'B-1', geoTagId: store.geoTags.first.id);

      store.removeNfcTag(box.id);

      expect(store.tagById(box.id), isNull);
    });

    test('признак меняется с точки на коробку', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;

      store.changeKind(
        geo.id,
        geoTagId: store.geoTags.last.id,
        label: 'Коробка 9',
      );

      final NfcTag changed = store.tagById(geo.id)!;
      expect(changed.kind, NfcTagKind.box);
      expect(changed.label, 'Коробка 9');
      expect(changed.geoTagId, store.geoTags.last.id);
    });

    test('признак меняется с коробки на точку', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag box = store.addBoxTag(
        uid: 'B-1',
        geoTagId: store.geoTags.first.id,
        label: 'Коробка 1',
      );

      store.changeKind(box.id);

      final NfcTag changed = store.tagById(box.id)!;
      expect(changed.kind, NfcTagKind.geo);
      expect(changed.geoTagId, isNull);
      expect(changed.label, isEmpty);
    });

    test('коробку с вещами в точку не превратить', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag box =
          store.addBoxTag(uid: 'B-1', geoTagId: store.geoTags.first.id);
      store.addItem(name: 'Кроссовки', boxTagId: box.id);

      expect(() => store.changeKind(box.id), throwsStateError);
    });

    test('превращение в коробку требует района', () {
      final CatalogStore store = _storeWithShelf();

      expect(
        () => store.changeKind(store.geoTags.first.id),
        throwsStateError,
      );
    });

    test('став коробкой, метка уходит из чужих соседей', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag first = store.geoTags.first;
      final NfcTag second = store.geoTags.last;
      store.setNeighbors(first.id, <String>[second.id]);

      store.changeKind(first.id, geoTagId: second.id);

      expect(store.tagById(second.id)!.neighborIds, isEmpty);
    });
  });

  group('вещи и их коробка', () {
    late CatalogStore store;
    late NfcTag firstBox;
    late NfcTag secondBox;

    setUp(() {
      store = _storeWithShelf();
      final String geoId = store.geoTags.first.id;
      firstBox = store.addBoxTag(uid: 'B-1', geoTagId: geoId, label: 'Коробка 1');
      secondBox =
          store.addBoxTag(uid: 'B-2', geoTagId: geoId, label: 'Коробка 2');
    });

    test('вещь может быть без метки коробки', () {
      final Item item = store.addItem(name: 'Кроссовки');

      expect(item.boxTagId, isNull);
      expect(store.itemsInBox(null), hasLength(1));
    });

    test('вещь с несуществующей меткой не создаётся', () {
      expect(
        () => store.addItem(name: 'Кроссовки', boxTagId: 'нет'),
        throwsStateError,
      );
    });

    test('перекладывание меняет коробку', () {
      final Item item =
          store.addItem(name: 'Кроссовки', boxTagId: firstBox.id);

      store.moveItem(item.id, secondBox.id);

      expect(store.itemById(item.id)!.boxTagId, secondBox.id);
      expect(store.itemsInBox(firstBox.id), isEmpty);
      expect(store.itemsInBox(secondBox.id), hasLength(1));
    });

    test('метку коробки можно снять с вещи', () {
      final Item item =
          store.addItem(name: 'Кроссовки', boxTagId: firstBox.id);

      store.moveItem(item.id, null);

      expect(store.itemById(item.id)!.boxTagId, isNull);
    });

    test('счётчик вещей в коробке', () {
      store.addItem(name: 'Кроссовки', boxTagId: firstBox.id);
      store.addItem(name: 'Ботинки', boxTagId: firstBox.id);

      expect(store.itemCount(firstBox.id), 2);
      expect(store.itemCount(secondBox.id), 0);
    });

    test('поиск по названию без учёта регистра', () {
      store.addItem(name: 'Кроссовки белые', boxTagId: firstBox.id);
      store.addItem(name: 'Ботинки зимние', boxTagId: secondBox.id);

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
      final NfcTag box =
          store.addBoxTag(uid: 'B-1', geoTagId: store.geoTags.first.id);
      item = store.addItem(name: 'Кроссовки', boxTagId: box.id);
    });

    test('первое добавленное фото становится основным', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg');

      expect(store.itemById(item.id)!.defaultPhoto?.path, 'photos/a.jpg');
    });

    test('смена основного перемещает фото в начало массива', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg');
      store.addItemPhoto(item.id, path: 'photos/b.jpg');

      store.setDefaultPhoto(item.id, 'photos/b.jpg');

      expect(
        store.itemById(item.id)!.photos.map((ItemPhoto p) => p.path),
        <String>['photos/b.jpg', 'photos/a.jpg'],
      );
    });

    test('удаление основного делает основным первое оставшееся', () {
      store.addItemPhoto(item.id, path: 'photos/a.jpg');
      store.addItemPhoto(item.id, path: 'photos/b.jpg');

      store.removeItemPhoto(item.id, 'photos/a.jpg');

      expect(store.itemById(item.id)!.defaultPhoto?.path, 'photos/b.jpg');
    });

    test('описание фото меняется', () {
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

    test('файл фото не может принадлежать двум вещам', () {
      final Item second = store.addItem(name: 'Ботинки');
      store.addItemPhoto(item.id, path: 'photos/a.jpg');

      expect(
        () => store.addItemPhoto(second.id, path: 'photos/a.jpg'),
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
    late NfcTag box;

    setUp(() {
      store = _storeWithShelf();
      box = store.addBoxTag(uid: 'B-1', geoTagId: store.geoTags.first.id);
      seasonType = store.addTagType('Сезон');
      ownerType = store.addTagType('Владелец');
      summer = store.addTag(tagTypeId: seasonType.id, name: 'Летняя');
      winter = store.addTag(tagTypeId: seasonType.id, name: 'Зимняя');
      sveta = store.addTag(tagTypeId: ownerType.id, name: 'Светина');
    });

    test('виды тегов идут в порядке добавления', () {
      expect(
        store.tagTypes.map((TagType type) => type.name),
        <String>['Сезон', 'Владелец'],
      );
    });

    test('порядок видов меняется перестановкой', () {
      store.moveTagType(ownerType.id, 0);

      expect(
        store.tagTypes.map((TagType type) => type.name),
        <String>['Владелец', 'Сезон'],
      );
    });

    test('теги внутри вида по алфавиту', () {
      expect(
        store.tagsOfType(seasonType.id).map((Tag tag) => tag.name),
        <String>['Зимняя', 'Летняя'],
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
        boxTagId: box.id,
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
          boxTagId: box.id,
          tagIds: <String>[summer.id, winter.id],
        ),
        throwsStateError,
      );
    });

    test('удаление тега снимает его с вещей', () {
      final Item item = store.addItem(
        name: 'Босоножки',
        boxTagId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTag(summer.id);

      expect(store.itemById(item.id)!.tagIds, <String>[sveta.id]);
    });

    test('удаление вида снимает его значения с вещей', () {
      final Item item = store.addItem(
        name: 'Босоножки',
        boxTagId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTagType(seasonType.id);

      expect(store.itemById(item.id)!.tagIds, <String>[sveta.id]);
    });
  });

  group('файл каталога', () {
    test('JSON переживает сохранение и восстановление', () {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      final NfcTag other = store.geoTags.last;
      store.setNeighbors(geo.id, <String>[other.id]);
      final NfcTag box = store.addBoxTag(
        uid: 'B-12',
        geoTagId: geo.id,
        label: 'Коробка 12',
        description: 'Зимняя обувь',
      );
      store.addItem(
        name: 'Сапоги',
        boxTagId: box.id,
        description: 'Зимние, 42',
        photos: const <ItemPhoto>[
          ItemPhoto(path: 'photos/sapogi.jpg'),
          ItemPhoto(path: 'photos/chek.jpg', caption: 'чек'),
        ],
      );

      final CatalogStore restored =
          CatalogStore.fromJsonString(store.toJsonString());

      expect(restored.geoTags, hasLength(2));
      expect(restored.boxTags.single.label, 'Коробка 12');
      expect(restored.boxTags.single.geoTagId, geo.id);
      expect(restored.items.single.name, 'Сапоги');
      expect(restored.items.single.description, 'Зимние, 42');
      expect(restored.items.single.photos, hasLength(2));
      expect(restored.items.single.defaultPhoto?.path, 'photos/sapogi.jpg');
      expect(restored.tagById(geo.id)!.neighborIds, <String>[other.id]);
    });

    test('импорт заменяет содержимое целиком', () {
      final CatalogStore source = _storeWithShelf();
      source.addBoxTag(uid: 'B-1', geoTagId: source.geoTags.first.id);

      final CatalogStore target = CatalogStore();
      target.addGeoTag('G-OLD');
      target.replaceWith(source);

      expect(target.geoTags, hasLength(2));
      expect(target.tagByUid('G-OLD'), isNull);
    });
  });

  group('целостность после импорта', () {
    Map<String, dynamic> baseJson() {
      final CatalogStore store = _storeWithShelf();
      final NfcTag geo = store.geoTags.first;
      final NfcTag box = store.addBoxTag(uid: 'B-1', geoTagId: geo.id);
      store.addItem(name: 'Кроссовки', boxTagId: box.id);
      return jsonDecode(store.toJsonString()) as Map<String, dynamic>;
    }

    CatalogStore parse(Map<String, dynamic> json) =>
        CatalogStore.fromJsonString(jsonEncode(json));

    List<Map<String, dynamic>> tagsOf(Map<String, dynamic> json) {
      return (json['nfcTags'] as List<dynamic>)
          .map((dynamic e) => e as Map<String, dynamic>)
          .toList();
    }

    test('метка коробки с самоссылкой района удаляется', () {
      final Map<String, dynamic> json = baseJson();
      for (final Map<String, dynamic> tag in tagsOf(json)) {
        if (tag['kind'] == 'box') {
          tag['geoTagId'] = tag['id'];
        }
      }

      final CatalogStore restored = parse(json);

      expect(restored.boxTags, isEmpty);
      expect(restored.items.single.boxTagId, isNull);
    });

    test('метка коробки с районом на коробку удаляется', () {
      final Map<String, dynamic> json = baseJson();
      final String boxTagId =
          tagsOf(json).firstWhere((Map<String, dynamic> t) => t['kind'] == 'box')['id']
              as String;
      for (final Map<String, dynamic> tag in tagsOf(json)) {
        if (tag['kind'] == 'box') {
          tag['geoTagId'] = boxTagId;
        }
      }

      final CatalogStore restored = parse(json);

      expect(restored.boxTags, isEmpty);
      expect(restored.items.single.boxTagId, isNull);
    });

    test('симметрия соседства восстанавливается', () {
      final Map<String, dynamic> json = baseJson();
      final List<Map<String, dynamic>> geos = tagsOf(json)
          .where((Map<String, dynamic> t) => t['kind'] == 'geo')
          .toList();
      final String firstId = geos.first['id'] as String;
      final String secondId = geos.last['id'] as String;
      geos.first['neighborIds'] = <String>[secondId];
      geos.last['neighborIds'] = <dynamic>[];

      final CatalogStore restored = parse(json);

      expect(restored.tagById(firstId)!.neighborIds, contains(secondId));
      expect(restored.tagById(secondId)!.neighborIds, contains(firstId));
    });

    test('битая соседняя ссылка удаляется', () {
      final Map<String, dynamic> json = baseJson();
      for (final Map<String, dynamic> tag in tagsOf(json)) {
        if (tag['kind'] == 'geo') {
          tag['neighborIds'] = <String>['нет-такой'];
        }
      }

      final CatalogStore restored = parse(json);

      expect(
        restored.geoTags.every((NfcTag t) => t.neighborIds.isEmpty),
        isTrue,
      );
    });

    test('несуществующая метка коробки снимается с вещи', () {
      final Map<String, dynamic> json = baseJson();
      (json['items'] as List<dynamic>).first['boxTagId'] = 'нет-такой';

      final CatalogStore restored = parse(json);

      expect(restored.items.single.boxTagId, isNull);
    });

    test('повторный UID отсекается', () {
      final Map<String, dynamic> json = baseJson();
      (json['nfcTags'] as List<dynamic>).add(<String, dynamic>{
        'id': 'dup',
        'uid': 'G-1',
        'kind': 'geo',
        'label': '',
        'description': '',
        'geoTagId': null,
        'neighborIds': <dynamic>[],
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });

      final CatalogStore restored = parse(json);

      expect(
        restored.nfcTags.where((NfcTag t) => t.uid == 'G-1'),
        hasLength(1),
      );
    });
  });
}
