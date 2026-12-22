import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_undo.dart';
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

CatalogStore _storeWithAnchors() {
  final CatalogStore store = CatalogStore();
  store.addAnchor(name: 'Левый отсек', nfcUid: 'G-1');
  store.addAnchor(name: 'Правый отсек', nfcUid: 'G-2');
  return store;
}

DateTime _moment() => DateTime(2026, 1, 1);

Anchor _anchor(
  String id, {
  String? nfcUid,
  String name = '',
  String description = '',
  List<String> neighborIds = const <String>[],
}) {
  return Anchor(
    id: id,
    name: name,
    description: description,
    nfcUid: nfcUid ?? 'UID-$id',
    neighborIds: neighborIds,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

Box _box(
  String id, {
  String? anchorId,
  String? nfcUid,
  String name = '',
  String description = '',
}) {
  return Box(
    id: id,
    name: name,
    description: description,
    nfcUid: nfcUid ?? 'UID-$id',
    anchorId: anchorId,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

Item _item(
  String id, {
  String? boxId,
  String? anchorId,
  String name = '',
  List<String> tagIds = const <String>[],
}) {
  return Item(
    id: id,
    name: name.isEmpty ? 'Вещь $id' : name,
    boxId: boxId,
    anchorId: anchorId,
    tagIds: tagIds,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

void main() {
  group('якоря', () {
    test('якорь создаётся с наименованием и NFC-кодом', () {
      final CatalogStore store = _storeWithAnchors();

      expect(store.anchors, hasLength(2));
      expect(store.anchorByNfcUid('G-1')?.name, 'Левый отсек');
      expect(store.anchorById(store.anchors.first.id)?.nfcUid, 'G-1');
    });

    test('якорь без NFC-кода создаётся', () {
      final CatalogStore store = _storeWithAnchors();

      final Anchor anchor = store.addAnchor(name: 'Без метки');
      final Anchor second = store.addAnchor(name: 'Ещё без метки');

      expect(anchor.nfcUid, isNull);
      expect(second.nfcUid, isNull);
      expect(store.anchors, hasLength(4));
      expect(store.anchorByNfcUid('G-1')?.name, 'Левый отсек');
    });

    test('повтор NFC-кода якоря запрещён', () {
      final CatalogStore store = _storeWithAnchors();
      expect(
        () => store.addAnchor(name: 'Третий', nfcUid: 'G-1'),
        throwsStateError,
      );
    });

    test('NFC-код уникален среди якорей и коробок', () {
      final CatalogStore store = _storeWithAnchors();

      expect(
        () => store.addBox(name: 'Коробка', nfcUid: 'G-1'),
        throwsStateError,
      );
      expect(store.anchorByNfcUid('G-1')?.name, 'Левый отсек');
      expect(store.boxByNfcUid('G-1'), isNull);
    });

    test('соседство симметрично', () {
      final CatalogStore store = _storeWithAnchors();
      final Anchor first = store.anchors.first;
      final Anchor second = store.anchors.last;

      store.setNeighbors(first.id, <String>[second.id]);

      expect(store.anchorById(first.id)!.neighborIds, <String>[second.id]);
      expect(store.anchorById(second.id)!.neighborIds, <String>[first.id]);
      expect(store.neighborsOf(second.id).single.id, first.id);
    });

    test('снятие соседства убирает обе стороны', () {
      final CatalogStore store = _storeWithAnchors();
      final Anchor first = store.anchors.first;
      final Anchor second = store.anchors.last;
      store.setNeighbors(first.id, <String>[second.id]);

      store.setNeighbors(first.id, const <String>[]);

      expect(store.anchorById(first.id)!.neighborIds, isEmpty);
      expect(store.anchorById(second.id)!.neighborIds, isEmpty);
    });

    test('якорь без соседей допустим', () {
      final CatalogStore store = _storeWithAnchors();
      expect(store.neighborsOf(store.anchors.first.id), isEmpty);
    });

    test('relationTo различает цель, соседа и чужой якорь', () {
      final CatalogStore store = _storeWithAnchors();
      final Anchor target = store.anchors.first;
      final Anchor neighbor = store.anchors.last;
      final Anchor stranger = store.addAnchor(name: 'Третий', nfcUid: 'G-3');
      store.setNeighbors(target.id, <String>[neighbor.id]);

      expect(store.relationTo(target.id, target.id), GeoTagRelation.target);
      expect(store.relationTo(neighbor.id, target.id), GeoTagRelation.neighbor);
      expect(store.relationTo(stranger.id, target.id), GeoTagRelation.other);
    });

    test('удаление якоря отвязывает его коробки', () async {
      final CatalogStore store = _storeWithAnchors();
      final Anchor anchor = store.anchors.first;
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );

      await store.removeAnchor(anchor.id);

      expect(store.anchorById(anchor.id), isNull);
      expect(store.boxById(box.id)!.anchorId, isNull);
    });

    test('удаление якоря отвязывает вещи, привязанные прямо к нему', () async {
      final CatalogStore store = _storeWithAnchors();
      final Anchor anchor = store.anchors.first;
      final Item item = store.addItem(name: 'Кеды', anchorId: anchor.id);

      await store.removeAnchor(anchor.id);

      expect(store.itemById(item.id)!.anchorId, isNull);
      expect(store.itemById(item.id)!.boxId, isNull);
    });

    test('якорь превращается в коробку: вещи в коробках не меняются', () {
      final CatalogStore store = _storeWithAnchors();
      final Anchor anchor = store.anchors.first;
      final Anchor neighbor = store.anchors.last;
      store.setNeighbors(anchor.id, <String>[neighbor.id]);
      final Box child = store.addBox(
        name: 'Вложенная',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );
      // Обычная вещь лежит в коробке — её привязка не должна измениться.
      final Item inBox = store.addItem(name: 'Кроссовки', boxId: child.id);
      // Эта вещь привязана прямо к якорю — привязка теряется.
      final Item onAnchor = store.addItem(name: 'Кеды', anchorId: anchor.id);
      store.addPhoto(anchor.id, path: 'photos/anchor.jpg');
      final String? uid = anchor.nfcUid;

      final Box box = store.convertAnchorToBox(anchor.id);

      expect(store.anchorById(anchor.id), isNull);
      expect(store.boxById(anchor.id), isNotNull);
      expect(box.nfcUid, uid);
      // При превращении фотографии удаляются.
      expect(box.photos, isEmpty);
      expect(store.neighborsOf(neighbor.id), isEmpty);
      // Вложенные коробки теряют якорь, но сами остаются.
      expect(store.boxById(child.id)!.anchorId, isNull);
      // Вещь в коробке: связь с коробкой сохранилась.
      expect(store.itemById(inBox.id)!.boxId, child.id);
      // Вещь на якоре: привязки больше нет.
      expect(store.itemById(onAnchor.id)!.anchorId, isNull);
      expect(store.itemById(onAnchor.id)!.boxId, isNull);
      // Новая коробка пустая: наполняется заново.
      expect(store.itemsInBox(box.id), isEmpty);
    });

    test('удаление якоря убирает его из соседей', () async {
      final CatalogStore store = _storeWithAnchors();
      final Anchor first = store.anchors.first;
      final Anchor second = store.anchors.last;
      store.setNeighbors(first.id, <String>[second.id]);

      await store.removeAnchor(first.id);

      expect(store.anchorById(first.id), isNull);
      expect(store.anchorById(second.id)!.neighborIds, isEmpty);
    });

    test('updateAnchor проверяет наименование и уникальность кода', () {
      final CatalogStore store = _storeWithAnchors();
      final Anchor first = store.anchors.first;

      expect(
        () => store.updateAnchor(first.copyWith(name: '  ')),
        throwsArgumentError,
      );
      expect(
        () => store.updateAnchor(first.copyWith(nfcUid: 'G-2')),
        throwsStateError,
      );

      store.updateAnchor(first.copyWith(name: 'Левый угол'));
      expect(store.anchorById(first.id)!.name, 'Левый угол');
    });
  });

  group('коробки', () {
    late CatalogStore store;
    late Anchor anchor;

    setUp(() {
      store = _storeWithAnchors();
      anchor = store.anchors.first;
    });

    test('коробка создаётся с наименованием и якорем', () {
      final Box box = store.addBox(
        name: 'Коробка 12',
        nfcUid: 'B-1',
        anchorId: anchor.id,
        description: 'Зимняя обувь',
      );

      expect(box.name, 'Коробка 12');
      expect(box.nfcUid, 'B-1');
      expect(box.anchorId, anchor.id);
      expect(box.description, 'Зимняя обувь');
      expect(store.boxById(box.id)?.id, box.id);
      expect(store.boxByNfcUid('B-1')?.id, box.id);
    });

    test('коробка без якоря допустима', () {
      final Box box = store.addBox(name: 'Прочее', nfcUid: 'B-1');

      expect(box.anchorId, isNull);
      expect(store.boxesInAnchor(anchor.id), isEmpty);
      expect(store.boxById(box.id)?.id, box.id);
    });

    test('коробка без NFC-кода создаётся', () {
      final Box box = store.addBox(name: 'Без метки', anchorId: anchor.id);

      expect(box.nfcUid, isNull);
      expect(box.anchorId, anchor.id);
      expect(store.boxById(box.id)?.id, box.id);
      expect(store.boxByNfcUid(''), isNull);
    });

    test('коробка с несуществующим якорем не создаётся', () {
      expect(
        () => store.addBox(name: 'Коробка', nfcUid: 'B-1', anchorId: 'нет'),
        throwsStateError,
      );
    });

    test('наименования коробок не уникальны', () {
      store.addBox(name: 'Коробка 12', nfcUid: 'B-1', anchorId: anchor.id);
      store.addBox(name: 'Коробка 12', nfcUid: 'B-2', anchorId: anchor.id);

      expect(
        store.boxes.where((Box box) => box.name == 'Коробка 12'),
        hasLength(2),
      );
    });

    test('коробки группируются по якорю', () {
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );

      expect(store.boxesInAnchor(anchor.id).single.id, box.id);
      expect(store.boxesInAnchor(store.anchors.last.id), isEmpty);
    });

    test('коробка превращается в якорь без фото и без вещей', () {
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );
      store.addPhoto(box.id, path: 'photos/box.jpg');
      final Item item = store.addItem(name: 'Кроссовки', boxId: box.id);
      final String? uid = box.nfcUid;

      final Anchor converted = store.convertBoxToAnchor(box.id);

      expect(store.boxById(box.id), isNull);
      expect(store.anchorById(box.id), isNotNull);
      expect(converted.nfcUid, uid);
      expect(converted.photos, isEmpty);
      expect(converted.neighborIds, isEmpty);
      expect(store.itemById(item.id)!.boxId, isNull);
    });

    test('удаление коробки оставляет вещи без коробки с её якорем', () async {
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );
      final Item item = store.addItem(name: 'Кроссовки', boxId: box.id);

      await store.removeBox(box.id);

      expect(store.boxById(box.id), isNull);
      expect(store.itemById(item.id)!.boxId, isNull);
      expect(store.itemById(item.id)!.anchorId, anchor.id);
    });

    test('пустую коробку удалить можно', () async {
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );

      await store.removeBox(box.id);

      expect(store.boxById(box.id), isNull);
    });

    test('updateBox меняет якорь и снимает его флагом', () {
      final Anchor second = store.anchors.last;
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );

      store.updateBox(box.copyWith(anchorId: second.id));
      expect(store.boxById(box.id)!.anchorId, second.id);
      expect(store.boxesInAnchor(second.id), hasLength(1));

      store.updateBox(store.boxById(box.id)!.copyWith(clearAnchor: true));
      expect(store.boxById(box.id)!.anchorId, isNull);
    });

    test('updateBox не принимает несуществующий якорь и чужой код', () {
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );

      expect(
        () => store.updateBox(box.copyWith(anchorId: 'нет-такого')),
        throwsStateError,
      );
      expect(
        () => store.updateBox(box.copyWith(nfcUid: 'G-2')),
        throwsStateError,
      );
    });
  });

  group('сущность', () {
    test('теги невозможны у якоря и коробки, возможны у вещи', () {
      final Anchor anchor = _anchor('a1');
      final Box box = _box('b1');
      final Item item = _item('i1');

      expect(anchor.tagIds, isNull);
      expect(box.tagIds, isNull);
      expect(anchor.hasTags, isFalse);
      expect(box.hasTags, isFalse);

      expect(item.tagIds, isEmpty);
      expect(item.hasTags, isTrue);
    });

    test('каталог доступен у якоря и коробки, у вещи — нет', () {
      expect(_anchor('a1').hasCatalog, isTrue);
      expect(_box('b1').hasCatalog, isTrue);
      expect(_item('i1').hasCatalog, isFalse);
    });

    test('соседи бывают только у якоря', () {
      expect(_anchor('a1').canHaveNeighbors, isTrue);
      expect(_box('b1').canHaveNeighbors, isFalse);
      expect(_item('i1').canHaveNeighbors, isFalse);
    });

    test('фотографии и основное фото есть у якоря, коробки и вещи', () {
      const ItemPhoto first = ItemPhoto(id: 'p1', path: 'a.jpg');
      const ItemPhoto second = ItemPhoto(id: 'p2', path: 'b.jpg');
      final DateTime moment = _moment();

      final Anchor anchor = Anchor(
        id: 'a1',
        name: 'Якорь',
        nfcUid: 'A-1',
        photos: const <ItemPhoto>[first, second],
        createdAt: moment,
        updatedAt: moment,
      );
      final Box box = Box(
        id: 'b1',
        name: 'Коробка',
        nfcUid: 'B-1',
        photos: const <ItemPhoto>[first, second],
        createdAt: moment,
        updatedAt: moment,
      );
      final Item item = Item(
        id: 'i1',
        name: 'Кроссовки',
        photos: const <ItemPhoto>[first, second],
        createdAt: moment,
        updatedAt: moment,
      );

      expect(anchor.defaultPhoto, first);
      expect(box.defaultPhoto, first);
      expect(item.defaultPhoto, first);
      expect(item.photos, <ItemPhoto>[first, second]);
    });

    test('без фотографий основного фото нет', () {
      expect(_anchor('a1').defaultPhoto, isNull);
      expect(_box('b1').defaultPhoto, isNull);
      expect(_item('i1').defaultPhoto, isNull);
    });

    test('равенство — по идентификатору и дате изменения', () {
      final DateTime moment = _moment();
      Item make(DateTime updatedAt) => Item(
        id: 'i1',
        name: 'Кроссовки',
        createdAt: moment,
        updatedAt: updatedAt,
      );

      expect(make(moment), make(moment));
      expect(make(moment).hashCode, make(moment).hashCode);
      expect(make(moment), isNot(make(moment.add(const Duration(seconds: 1)))));

      final Box box = Box(
        id: 'i1',
        name: 'Коробка',
        nfcUid: 'B-1',
        createdAt: moment,
        updatedAt: moment,
      );
      expect(make(moment), isNot(box));
    });

    test('copyWith сохраняет идентификатор и дату создания', () {
      final Anchor anchor = _anchor('a1', name: 'Якорь');
      final Anchor renamed = anchor.copyWith(name: 'Другой якорь');
      expect(renamed.id, anchor.id);
      expect(renamed.name, 'Другой якорь');
      expect(renamed.createdAt, anchor.createdAt);

      final Box box = _box('b1', anchorId: 'a1');
      expect(box.copyWith(clearAnchor: true).anchorId, isNull);

      final Item item = _item('i1', boxId: 'b1');
      expect(item.copyWith(clearBox: true).boxId, isNull);
      expect(item.copyWith(anchorId: 'a1', clearBox: true).anchorId, 'a1');
    });
  });

  group('вещи и привязка', () {
    late CatalogStore store;
    late Anchor anchor;
    late Box firstBox;
    late Box secondBox;

    setUp(() {
      store = _storeWithAnchors();
      anchor = store.anchors.first;
      firstBox = store.addBox(
        name: 'Коробка 1',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );
      secondBox = store.addBox(
        name: 'Коробка 2',
        nfcUid: 'B-2',
        anchorId: anchor.id,
      );
    });

    test('вещь может быть без привязки', () {
      final Item item = store.addItem(name: 'Кроссовки');

      expect(item.boxId, isNull);
      expect(item.anchorId, isNull);
      expect(store.itemsInBox(null), hasLength(1));
    });

    test('вещь с несуществующей коробкой не создаётся', () {
      expect(
        () => store.addItem(name: 'Кроссовки', boxId: 'нет'),
        throwsStateError,
      );
    });

    test('вещь с несуществующим якорем не создаётся', () {
      expect(
        () => store.addItem(name: 'Кроссовки', anchorId: 'нет'),
        throwsStateError,
      );
    });

    test('вещь привязывается только к якорю', () {
      final Item item = store.addItem(name: 'Ботинки', anchorId: anchor.id);

      expect(item.anchorId, anchor.id);
      expect(item.boxId, isNull);
      expect(store.itemById(item.id)!.anchorId, anchor.id);
    });

    test('коробка и якорь одновременно запрещены', () {
      expect(
        () => store.addItem(
          name: 'Кроссовки',
          boxId: firstBox.id,
          anchorId: anchor.id,
        ),
        throwsStateError,
      );
    });

    test('setItemBox затирает якорь', () {
      final Item item = store.addItem(name: 'Ботинки', anchorId: anchor.id);

      store.setItemBox(item.id, firstBox.id);

      expect(store.itemById(item.id)!.boxId, firstBox.id);
      expect(store.itemById(item.id)!.anchorId, isNull);
    });

    test('выбор другого якоря затирает коробку', () {
      final Item item = store.addItem(name: 'Кроссовки', boxId: firstBox.id);
      final Anchor other = store.anchors.last;

      store.setItemAnchor(item.id, other.id);

      expect(store.itemById(item.id)!.anchorId, other.id);
      expect(store.itemById(item.id)!.boxId, isNull);
      expect(store.itemsInBox(firstBox.id), isEmpty);
    });

    test('выбор того же якоря, что у коробки, оставляет коробку', () {
      final Item item = store.addItem(name: 'Кроссовки', boxId: firstBox.id);

      store.setItemAnchor(item.id, anchor.id);

      expect(store.itemById(item.id)!.boxId, firstBox.id);
      expect(store.itemById(item.id)!.anchorId, isNull);
      expect(store.itemsInBox(firstBox.id), hasLength(1));
    });

    test('якорь вещи в коробке без якоря записывается коробке', () {
      final Box emptyBox = store.addBox(name: 'Без якоря', nfcUid: 'B-3');
      final Item item = store.addItem(name: 'Кроссовки', boxId: emptyBox.id);
      final Anchor other = store.anchors.last;

      store.setItemAnchor(item.id, other.id);

      final Item updated = store.itemById(item.id)!;
      expect(updated.boxId, emptyBox.id);
      expect(updated.anchorId, isNull);
      expect(store.boxById(emptyBox.id)!.anchorId, other.id);
      expect(store.itemsInBox(emptyBox.id), hasLength(1));
    });

    test('выбор коробки снимает ручной якорь', () {
      final Anchor other = store.anchors.last;
      final Item item = store.addItem(name: 'Кроссовки', anchorId: other.id);

      store.setItemBox(item.id, firstBox.id);

      expect(store.itemById(item.id)!.boxId, firstBox.id);
      expect(store.itemById(item.id)!.anchorId, isNull);
    });

    test('перекладывание меняет коробку', () {
      final Item item = store.addItem(name: 'Кроссовки', boxId: firstBox.id);

      store.setItemBox(item.id, secondBox.id);

      expect(store.itemById(item.id)!.boxId, secondBox.id);
      expect(store.itemsInBox(firstBox.id), isEmpty);
      expect(store.itemsInBox(secondBox.id), hasLength(1));
    });

    test('снятие коробки сохраняет её якорь', () {
      final Item item = store.addItem(name: 'Кроссовки', boxId: firstBox.id);

      store.setItemBox(item.id, null);

      expect(store.itemById(item.id)!.boxId, isNull);
      expect(store.itemById(item.id)!.anchorId, anchor.id);
    });

    test('снятие коробки без якоря не оставляет якорь', () {
      final Box emptyBox = store.addBox(name: 'Пустая', nfcUid: 'B-3');
      final Item item = store.addItem(name: 'Ботинки', boxId: emptyBox.id);

      store.setItemBox(item.id, null);

      expect(store.itemById(item.id)!.boxId, isNull);
      expect(store.itemById(item.id)!.anchorId, isNull);
    });

    test('счётчик вещей в коробке', () {
      store.addItem(name: 'Кроссовки', boxId: firstBox.id);
      store.addItem(name: 'Ботинки', boxId: firstBox.id);

      expect(store.itemCount(firstBox.id), 2);
      expect(store.itemCount(secondBox.id), 0);
    });

    test('bindItemByNfcUid привязывает вещь к коробке по коду', () {
      final Item item = store.addItem(name: 'Кроссовки', boxId: firstBox.id);

      store.bindItemByNfcUid(item.id, 'B-2');

      expect(store.itemById(item.id)!.boxId, secondBox.id);
      expect(store.itemById(item.id)!.anchorId, isNull);
    });

    test('bindItemByNfcUid привязывает вещь к якорю по коду', () {
      final Item item = store.addItem(name: 'Кроссовки');

      store.bindItemByNfcUid(item.id, 'G-1');

      expect(store.itemById(item.id)!.anchorId, anchor.id);
      expect(store.itemById(item.id)!.boxId, isNull);
    });

    test('bindItemByNfcUid неизвестной метки бросает StateError', () {
      final Item item = store.addItem(name: 'Кроссовки', boxId: firstBox.id);

      expect(
        () => store.bindItemByNfcUid(item.id, 'НЕИЗВЕСТНАЯ'),
        throwsStateError,
      );
      expect(store.itemById(item.id)!.boxId, firstBox.id);
    });

    test('поиск по названию без учёта регистра', () {
      store.addItem(name: 'Кроссовки белые', boxId: firstBox.id);
      store.addItem(name: 'Ботинки зимние', boxId: secondBox.id);

      expect(store.searchItems('кросс'), hasLength(1));
      expect(store.searchItems('ЗИМН'), hasLength(1));
      expect(store.searchItems(''), hasLength(2));
    });
  });

  group('поиск шире названия (FR-177)', () {
    test('находит вещь по описанию', () {
      final CatalogStore store = CatalogStore();
      store.addItem(name: 'Кроссовки', description: 'Белые, для бега');
      store.addItem(name: 'Ботинки');

      expect(store.searchItems('бег').single.name, 'Кроссовки');
    });

    test('находит вещь по названию коробки', () {
      final CatalogStore store = CatalogStore();
      final Box box = store.addBox(name: 'Зимняя обувь', nfcUid: 'B-1');
      store.addItem(name: 'Кроссовки', boxId: box.id);
      store.addItem(name: 'Кеды');

      expect(store.searchItems('зимн').single.name, 'Кроссовки');
    });

    test('находит вещь по ручному якорю и по якорю коробки', () {
      final CatalogStore store = CatalogStore();
      final Anchor left = store.addAnchor(name: 'Левый отсек', nfcUid: 'A-1');
      final Anchor right = store.addAnchor(name: 'Правый отсек', nfcUid: 'A-2');
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: left.id,
      );
      store.addItem(name: 'Кеды в коробке', boxId: box.id);
      store.addItem(name: 'Ботинки на якоре', anchorId: right.id);

      expect(store.searchItems('лев').single.name, 'Кеды в коробке');
      expect(store.searchItems('прав').single.name, 'Ботинки на якоре');
    });

    test('находит вещь по названию тега', () {
      final CatalogStore store = CatalogStore();
      final TagType type = store.addTagType('Сезон');
      final Tag summer = store.addTag(tagTypeId: type.id, name: 'Летняя');
      store.addItem(name: 'Босоножки', tagIds: <String>[summer.id]);
      store.addItem(name: 'Сапоги');

      expect(store.searchItems('летн').single.name, 'Босоножки');
    });

    test('слоги из разных полей складываются в общий набор', () {
      final CatalogStore store = CatalogStore();
      final Box winter = store.addBox(name: 'Зимняя обувь', nfcUid: 'B-1');
      final Box summer = store.addBox(name: 'Летняя обувь', nfcUid: 'B-2');
      store.addItem(name: 'Кроссовки', boxId: winter.id);
      store.addItem(name: 'Кроссовки', boxId: summer.id);

      expect(
        store.searchItemsRanked('зим кросс').map((Item item) => item.boxId),
        <String?>[winter.id, summer.id],
      );
    });
  });

  group('фотографии', () {
    late CatalogStore store;
    late Item item;

    setUp(() {
      store = _storeWithAnchors();
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: store.anchors.first.id,
      );
      item = store.addItem(name: 'Кроссовки', boxId: box.id);
    });

    test('первое добавленное фото становится основным', () {
      store.addPhoto(item.id, path: 'photos/a.jpg');

      expect(store.itemById(item.id)!.defaultPhoto?.path, 'photos/a.jpg');
    });

    test('фото есть не только у вещи: якорь и коробка', () {
      final Anchor anchor = store.anchors.first;
      final Box box = store.boxes.first;

      store.addPhoto(anchor.id, path: 'photos/anchor.jpg');
      store.addPhoto(box.id, path: 'photos/box.jpg');

      expect(
        store.anchorById(anchor.id)!.defaultPhoto?.path,
        'photos/anchor.jpg',
      );
      expect(store.boxById(box.id)!.defaultPhoto?.path, 'photos/box.jpg');
    });

    test('главное фото — первое, нумерация у каждой сущности своя', () {
      final Anchor anchor = store.anchors.first;
      store.addPhoto(anchor.id, path: 'photos/a1.jpg');
      final String a2 = store.addPhoto(anchor.id, path: 'photos/a2.jpg').id;
      store.addPhoto(item.id, path: 'photos/i1.jpg');

      expect(store.anchorById(anchor.id)!.defaultPhoto?.path, 'photos/a1.jpg');
      expect(store.itemById(item.id)!.defaultPhoto?.path, 'photos/i1.jpg');

      // Смена главного переносит фото в начало — главным становится оно.
      store.setDefaultPhoto(anchor.id, a2);
      expect(store.anchorById(anchor.id)!.photos.first.path, 'photos/a2.jpg');
      expect(store.itemById(item.id)!.photos.first.path, 'photos/i1.jpg');
    });

    test('смена основного перемещает фото в начало массива', () {
      store.addPhoto(item.id, path: 'photos/a.jpg');
      final String bId = store.addPhoto(item.id, path: 'photos/b.jpg').id;

      store.setDefaultPhoto(item.id, bId);

      expect(
        store.itemById(item.id)!.photos.map((ItemPhoto p) => p.path),
        <String>['photos/b.jpg', 'photos/a.jpg'],
      );
    });

    test('удаление основного делает основным первое оставшееся', () async {
      final String aId = store.addPhoto(item.id, path: 'photos/a.jpg').id;
      store.addPhoto(item.id, path: 'photos/b.jpg');

      await store.removePhoto(item.id, aId);

      expect(store.itemById(item.id)!.defaultPhoto?.path, 'photos/b.jpg');
    });

    test('описание фото меняется', () {
      final String aId = store
          .addPhoto(item.id, path: 'photos/a.jpg', caption: 'вид сбоку')
          .id;
      store.updatePhotoCaption(item.id, aId, 'чек');

      expect(store.itemById(item.id)!.photos.single.caption, 'чек');
    });

    test('фото можно хранить байтами, а не путём', () {
      final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3]);
      final ItemPhoto photo = store.addPhoto(
        item.id,
        bytes: bytes,
        origin: PhotoOrigin.camera,
      );

      expect(photo.path, isNull);
      expect(photo.bytes, bytes);
      expect(photo.origin, PhotoOrigin.camera);
      expect(store.itemById(item.id)!.defaultPhoto!.isInDatabase, isTrue);
    });

    test('замена фото сохраняет позицию и подпись', () {
      final ItemPhoto first = store.addPhoto(
        item.id,
        path: 'photos/a.jpg',
        caption: 'чек',
      );
      store.addPhoto(item.id, path: 'photos/b.jpg');

      store.replacePhoto(
        item.id,
        first.id,
        bytes: Uint8List.fromList(<int>[9, 9]),
      );

      final List<ItemPhoto> photos = store.itemById(item.id)!.photos;
      expect(photos, hasLength(2));
      expect(photos.first.id, first.id);
      expect(photos.first.bytes, isNotNull);
      expect(photos.first.caption, 'чек');
      expect(photos.last.path, 'photos/b.jpg');
    });

    test('нужен ровно один источник: путь или байты', () {
      expect(() => store.addPhoto(item.id), throwsStateError);
      expect(
        () => store.addPhoto(
          item.id,
          path: 'photos/a.jpg',
          bytes: Uint8List.fromList(<int>[1]),
        ),
        throwsStateError,
      );
    });

    test('повторный путь не добавляется', () {
      store.addPhoto(item.id, path: 'photos/a.jpg');

      expect(
        () => store.addPhoto(item.id, path: 'photos/a.jpg'),
        throwsStateError,
      );
    });

    test('файл фото не может принадлежать двум сущностям', () {
      final Item second = store.addItem(name: 'Ботинки');
      store.addPhoto(item.id, path: 'photos/a.jpg');

      expect(
        () => store.addPhoto(second.id, path: 'photos/a.jpg'),
        throwsStateError,
      );
    });

    test('файл якоря не может повториться у вещи', () {
      final Anchor anchor = store.anchors.first;
      store.addPhoto(anchor.id, path: 'photos/a.jpg');

      expect(
        () => store.addPhoto(item.id, path: 'photos/a.jpg'),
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
      store = _storeWithAnchors();
      box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: store.anchors.first.id,
      );
      seasonType = store.addTagType('Сезон');
      ownerType = store.addTagType('Владелец');
      summer = store.addTag(tagTypeId: seasonType.id, name: 'Летняя');
      winter = store.addTag(tagTypeId: seasonType.id, name: 'Зимняя');
      sveta = store.addTag(tagTypeId: ownerType.id, name: 'Светина');
    });

    test('виды тегов идут по алфавиту', () {
      expect(store.tagTypes.map((TagType type) => type.name), <String>[
        'Владелец',
        'Сезон',
      ]);
    });

    test('порядок видов не настраивается: он всегда алфавитный', () {
      expect(store.tagTypes.map((TagType type) => type.name), <String>[
        'Владелец',
        'Сезон',
      ]);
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
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      expect(store.tagsOfItem(item.id).map((Tag tag) => tag.name), <String>[
        'Летняя',
        'Светина',
      ]);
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

    test('удаление тега снимает его с вещей', () {
      final Item item = store.addItem(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTag(summer.id);

      expect(store.itemById(item.id)!.tagIds, <String>[sveta.id]);
    });

    test('удаление вида снимает его значения с вещей', () {
      final Item item = store.addItem(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, sveta.id],
      );

      store.removeTagType(seasonType.id);

      expect(store.itemById(item.id)!.tagIds, <String>[sveta.id]);
    });
  });

  group('целостность данных', () {
    test('коробка с якорем на себя остаётся без якоря', () {
      final CatalogStore store = CatalogStore(
        anchors: <Anchor>[_anchor('g1')],
        boxes: <Box>[_box('b1', anchorId: 'b1')],
        items: <Item>[_item('i1', boxId: 'b1')],
      );

      store.repairIntegrity();

      expect(store.boxes.single.anchorId, isNull);
      expect(store.items.single.boxId, 'b1');
    });

    test('коробка с якорем на другую коробку остаётся без якоря', () {
      final CatalogStore store = CatalogStore(
        anchors: <Anchor>[_anchor('g1')],
        boxes: <Box>[
          _box('b1', anchorId: 'b2'),
          _box('b2', anchorId: 'b1'),
        ],
        items: <Item>[_item('i1', boxId: 'b1')],
      );

      store.repairIntegrity();

      expect(store.boxes, hasLength(2));
      expect(store.boxes.every((Box box) => box.anchorId == null), isTrue);
      expect(store.items.single.boxId, 'b1');
    });

    test('симметрия соседства восстанавливается', () {
      final CatalogStore store = CatalogStore(
        anchors: <Anchor>[
          _anchor('g1', neighborIds: <String>['g2']),
          _anchor('g2'),
        ],
      );

      store.repairIntegrity();

      expect(store.anchorById('g1')!.neighborIds, contains('g2'));
      expect(store.anchorById('g2')!.neighborIds, contains('g1'));
    });

    test('битая соседняя ссылка удаляется', () {
      final CatalogStore store = CatalogStore(
        anchors: <Anchor>[
          _anchor('g1', neighborIds: <String>['нет-такой']),
        ],
      );

      store.repairIntegrity();

      expect(
        store.anchors.every((Anchor anchor) => anchor.neighborIds.isEmpty),
        isTrue,
      );
    });

    test('несуществующие коробка и якорь снимаются с вещи', () {
      final CatalogStore store = CatalogStore(
        anchors: <Anchor>[_anchor('g1')],
        boxes: <Box>[_box('b1', anchorId: 'g1')],
        items: <Item>[
          _item('i1', boxId: 'нет-такой'),
          _item('i2', anchorId: 'нет-такой'),
        ],
      );

      store.repairIntegrity();

      expect(
        store.items.every(
          (Item item) => item.boxId == null && item.anchorId == null,
        ),
        isTrue,
      );
    });

    test('повторный NFC-код отсекается', () {
      final CatalogStore store = CatalogStore(
        anchors: <Anchor>[
          _anchor('g1'),
          _anchor('g2', nfcUid: 'UID-g1'),
        ],
      );

      store.repairIntegrity();

      expect(
        store.anchors.where((Anchor anchor) => anchor.nfcUid == 'UID-g1'),
        hasLength(1),
      );
    });

    test('при повторе NFC-кода сущность остаётся без кода', () {
      final CatalogStore store = CatalogStore(
        anchors: <Anchor>[
          _anchor('g1'),
          _anchor('g2', nfcUid: 'UID-g1'),
        ],
        boxes: <Box>[
          _box('b1'),
          _box('b2', nfcUid: 'UID-b1'),
        ],
      );

      final List<String> issues = store.repairIntegrity();

      expect(issues, isNotEmpty);
      expect(store.anchors, hasLength(2));
      expect(store.boxes, hasLength(2));
      expect(store.anchorById('g1')!.nfcUid, 'UID-g1');
      expect(store.anchorById('g2')!.nfcUid, isNull);
      expect(store.boxes.firstWhere((Box b) => b.id == 'b1').nfcUid, 'UID-b1');
      expect(store.boxes.firstWhere((Box b) => b.id == 'b2').nfcUid, isNull);
    });

    test('фото из базы переживает проверку целостности', () {
      final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final CatalogStore store = CatalogStore(
        boxes: <Box>[_box('b1')],
        items: <Item>[
          Item(
            id: 'i1',
            name: 'Кроссовки',
            boxId: 'b1',
            photos: <ItemPhoto>[ItemPhoto(id: 'p1', bytes: bytes)],
            createdAt: _moment(),
            updatedAt: _moment(),
          ),
        ],
      );

      final List<String> issues = store.repairIntegrity();

      expect(issues, isEmpty);
      expect(store.items.single.photos.single.bytes, bytes);
    });

    test('ленивое фото из базы переживает проверку целостности', () {
      final CatalogStore store = CatalogStore(
        boxes: <Box>[_box('b1')],
        items: <Item>[
          Item(
            id: 'i1',
            name: 'Кроссовки',
            boxId: 'b1',
            photos: const <ItemPhoto>[ItemPhoto(id: 'p1', inDatabase: true)],
            createdAt: _moment(),
            updatedAt: _moment(),
          ),
        ],
      );

      final List<String> issues = store.repairIntegrity();

      expect(issues, isEmpty);
      expect(store.items.single.photos.single.inDatabase, isTrue);
    });

    test('фото без пути и байтов убирается', () {
      final CatalogStore store = CatalogStore(
        boxes: <Box>[_box('b1')],
        items: <Item>[
          Item(
            id: 'i1',
            name: 'Кроссовки',
            boxId: 'b1',
            photos: const <ItemPhoto>[ItemPhoto(id: 'p1')],
            createdAt: _moment(),
            updatedAt: _moment(),
          ),
        ],
      );

      final List<String> issues = store.repairIntegrity();

      expect(issues, isNotEmpty);
      expect(store.items.single.photos, isEmpty);
    });

    test('тег с несуществующим видом снимается с вещи', () {
      final CatalogStore store = CatalogStore(
        items: <Item>[
          _item('i1', tagIds: const <String>['t1']),
        ],
        tags: <Tag>[
          Tag(
            id: 't1',
            tagTypeId: 'нет-такого',
            name: 'Битый',
            createdAt: _moment(),
            updatedAt: _moment(),
          ),
        ],
      );

      final List<String> issues = store.repairIntegrity();

      expect(issues, isNotEmpty);
      expect(store.items.single.tagIds, isEmpty);
      expect(store.tags, isEmpty);
    });
  });

  group('отмена действий (FR-32)', () {
    test('удаление вещи отменяется с фото, тегами и привязкой', () async {
      final CatalogStore store = CatalogStore();
      final TagType type = store.addTagType('Сезон');
      final Tag tag = store.addTag(tagTypeId: type.id, name: 'Зима');
      final Box box = store.addBox(name: 'Коробка', nfcUid: 'B-1');
      final Item item = store.addItem(
        name: 'Кроссовки',
        boxId: box.id,
        tagIds: <String>[tag.id],
      );
      store.addPhoto(item.id, path: 'photos/a.jpg', caption: 'фото');

      final CatalogUndo? undo = await store.removeItem(item.id);
      expect(store.itemById(item.id), isNull);

      expect(undo, isNotNull);
      expect(undo!.undo(), isTrue);

      final Item restored = store.itemById(item.id)!;
      expect(restored.boxId, box.id);
      expect(restored.tagIds, <String>[tag.id]);
      expect(restored.photos.single.path, 'photos/a.jpg');
      expect(restored.photos.single.caption, 'фото');
      expect(store.itemsInBox(box.id), hasLength(1));
    });

    test('отмена удаления якоря возвращает соседей и связи', () async {
      final CatalogStore store = _storeWithAnchors();
      final Anchor first = store.anchors.first;
      final Anchor second = store.anchors.last;
      store.setNeighbors(first.id, <String>[second.id]);
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: first.id,
      );
      final Item itemInBox = store.addItem(name: 'В коробке', boxId: box.id);
      final Item itemOnAnchor = store.addItem(
        name: 'На якоре',
        anchorId: first.id,
      );

      final CatalogUndo? undo = await store.removeAnchor(first.id);
      expect(store.anchorById(first.id), isNull);
      expect(store.anchorById(second.id)!.neighborIds, isEmpty);
      expect(store.boxById(box.id)!.anchorId, isNull);
      expect(store.itemById(itemOnAnchor.id)!.anchorId, isNull);

      undo!.undo();

      expect(store.anchorById(first.id), isNotNull);
      expect(store.anchorById(second.id)!.neighborIds, contains(first.id));
      expect(store.anchorById(first.id)!.neighborIds, contains(second.id));
      expect(store.boxById(box.id)!.anchorId, first.id);
      expect(store.itemById(itemOnAnchor.id)!.anchorId, first.id);
      expect(store.itemById(itemInBox.id)!.boxId, box.id);
    });

    test('отмена удаления коробки возвращает вещи и якорь', () async {
      final CatalogStore store = CatalogStore();
      final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'G-1');
      final Box box = store.addBox(
        name: 'Коробка',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );
      final Item item = store.addItem(name: 'Кеды', boxId: box.id);

      final CatalogUndo? undo = await store.removeBox(box.id);
      expect(store.itemById(item.id)!.boxId, isNull);
      expect(store.itemById(item.id)!.anchorId, anchor.id);

      undo!.undo();

      expect(store.boxById(box.id), isNotNull);
      expect(store.boxById(box.id)!.anchorId, anchor.id);
      expect(store.itemById(item.id)!.boxId, box.id);
      expect(store.itemById(item.id)!.anchorId, isNull);
    });

    test('отмена удаления тега возвращает его на вещи', () {
      final CatalogStore store = CatalogStore();
      final TagType type = store.addTagType('Сезон');
      final Tag winter = store.addTag(tagTypeId: type.id, name: 'Зима');
      final Item item = store.addItem(
        name: 'Кеды',
        tagIds: <String>[winter.id],
      );

      final CatalogUndo? undo = store.removeTag(winter.id);
      expect(store.itemById(item.id)!.tagIds, isEmpty);

      undo!.undo();

      expect(store.catalogTagById(winter.id), isNotNull);
      expect(store.itemById(item.id)!.tagIds, <String>[winter.id]);
    });

    test('отмена удаления вида возвращает вид, теги и привязки', () {
      final CatalogStore store = CatalogStore();
      final TagType season = store.addTagType('Сезон');
      final Tag winter = store.addTag(tagTypeId: season.id, name: 'Зима');
      final Tag summer = store.addTag(tagTypeId: season.id, name: 'Лето');
      final TagType owner = store.addTagType('Владелец');
      final Tag sveta = store.addTag(tagTypeId: owner.id, name: 'Света');
      final Item item = store.addItem(
        name: 'Кеды',
        tagIds: <String>[winter.id, sveta.id],
      );

      final CatalogUndo? undo = store.removeTagType(season.id);
      expect(store.tagTypeById(season.id), isNull);
      expect(store.catalogTagById(winter.id), isNull);
      expect(store.catalogTagById(summer.id), isNull);
      expect(store.itemById(item.id)!.tagIds, <String>[sveta.id]);

      undo!.undo();

      expect(store.tagTypeById(season.id), isNotNull);
      expect(store.catalogTagById(winter.id), isNotNull);
      expect(store.catalogTagById(summer.id), isNotNull);
      expect(store.catalogTagById(sveta.id), isNotNull);
      expect(store.itemById(item.id)!.tagIds, <String>[winter.id, sveta.id]);
    });

    test('отмена удаления фото возвращает его в ту же позицию', () async {
      final CatalogStore store = CatalogStore();
      final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'G-1');
      store.addPhoto(anchor.id, path: 'photos/a.jpg');
      store.addPhoto(anchor.id, path: 'photos/b.jpg');
      final ItemPhoto first = store.anchorById(anchor.id)!.photos.first;

      final CatalogUndo? undo = await store.removePhoto(anchor.id, first.id);
      expect(
        store.anchorById(anchor.id)!.photos.map((ItemPhoto p) => p.path),
        <String>['photos/b.jpg'],
      );

      undo!.undo();

      expect(
        store.anchorById(anchor.id)!.photos.map((ItemPhoto p) => p.path),
        <String>['photos/a.jpg', 'photos/b.jpg'],
      );
    });

    test('отмена быстрой привязки возвращает прежнюю коробку', () {
      final CatalogStore store = CatalogStore();
      final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'G-1');
      final Box first = store.addBox(
        name: 'Первая',
        nfcUid: 'B-1',
        anchorId: anchor.id,
      );
      final Box second = store.addBox(
        name: 'Вторая',
        nfcUid: 'B-2',
        anchorId: anchor.id,
      );
      final Item item = store.addItem(name: 'Кеды', boxId: first.id);

      final CatalogUndo? undo = store.setItemBox(item.id, second.id);
      expect(store.itemById(item.id)!.boxId, second.id);

      undo!.undo();

      expect(store.itemById(item.id)!.boxId, first.id);
      expect(store.itemById(item.id)!.anchorId, isNull);
    });

    test('отмена привязки якоря к коробке без якоря снимает его', () {
      final CatalogStore store = CatalogStore();
      final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'G-1');
      final Box box = store.addBox(name: 'Коробка', nfcUid: 'B-1');
      final Item item = store.addItem(name: 'Кеды', boxId: box.id);

      final CatalogUndo? undo = store.setItemAnchor(item.id, anchor.id);
      expect(store.boxById(box.id)!.anchorId, anchor.id);

      undo!.undo();

      expect(store.boxById(box.id)!.anchorId, isNull);
      expect(store.itemById(item.id)!.boxId, box.id);
      expect(store.itemById(item.id)!.anchorId, isNull);
    });

    test('отмена не откатывает посторонние правки', () async {
      final CatalogStore store = CatalogStore();
      final Box box = store.addBox(name: 'Коробка', nfcUid: 'B-1');
      final Item item = store.addItem(name: 'Кеды', boxId: box.id);

      final CatalogUndo? undo = await store.removeItem(item.id);
      final Box later = store.addBox(name: 'Позже', nfcUid: 'B-2');

      undo!.undo();

      expect(store.itemById(item.id), isNotNull);
      expect(store.boxById(later.id), isNotNull);
    });

    test(
      'пустая операция не даёт отмены, повторная отмена не работает',
      () async {
        final CatalogStore store = CatalogStore();
        final Box box = store.addBox(name: 'Коробка', nfcUid: 'B-1');
        final Item item = store.addItem(name: 'Кеды', boxId: box.id);

        expect(store.setItemBox(item.id, box.id), isNull);
        expect(await store.removeItem('нет-такой'), isNull);

        final CatalogUndo? undo = await store.removeItem(item.id);
        expect(undo!.undo(), isTrue);
        expect(undo.undo(), isFalse);
        expect(store.itemById(item.id), isNotNull);
      },
    );

    test('отмена не действует после замены каталога', () async {
      final CatalogStore store = CatalogStore();
      final Item item = store.addItem(name: 'Кеды');
      final CatalogUndo? undo = await store.removeItem(item.id);

      await store.replaceAll(const CatalogData());

      expect(undo!.undo(), isFalse);
      expect(store.itemById(item.id), isNull);
    });
  });
}
