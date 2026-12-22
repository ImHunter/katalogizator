import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_tree.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

/// Кейсы проверки модели. Номера совпадают с разделом «Кейсы» в концепции.
void main() {
  late CatalogStore store;
  late Anchor first;
  late Anchor second;
  late Anchor third;

  setUp(() {
    store = CatalogStore();
    first = store.addAnchor(name: 'Левый отсек', nfcUid: 'G-1');
    second = store.addAnchor(name: 'Центральный отсек', nfcUid: 'G-2');
    third = store.addAnchor(name: 'Правый отсек', nfcUid: 'G-3');
  });

  void chainNeighbors() {
    store.setNeighbors(first.id, <String>[second.id]);
    store.setNeighbors(second.id, <String>[first.id, third.id]);
  }

  test('C1: разметка шкафа — три якоря, соседство цепочкой, симметрия', () {
    chainNeighbors();

    expect(store.anchors, hasLength(3));
    expect(
      store.neighborsOf(first.id).map((Anchor anchor) => anchor.nfcUid),
      <String>['G-2'],
    );
    expect(
      store
          .neighborsOf(second.id)
          .map((Anchor anchor) => anchor.nfcUid)
          .toSet(),
      <String>{'G-1', 'G-3'},
    );
    // Связь 1-2 видна с обеих сторон.
    expect(store.anchorById(first.id)!.neighborIds, contains(second.id));
    expect(store.anchorById(second.id)!.neighborIds, contains(first.id));
  });

  test('C2: коробка — сущность с наименованием и якорем', () {
    final Box box = store.addBox(
      name: 'Коробка 12',
      nfcUid: 'B-12',
      anchorId: second.id,
      description: 'Зимняя обувь',
    );

    expect(box.name, 'Коробка 12');
    expect(box.anchorId, second.id);
    expect(store.boxesInAnchor(second.id).single.nfcUid, 'B-12');
  });

  test('C3: вещь кладётся в коробку', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Item item = store.addItem(name: 'Кроссовки', boxId: box.id);

    expect(item.boxId, box.id);
    expect(item.anchorId, isNull);
    expect(store.itemsInBox(box.id).single.name, 'Кроссовки');
    expect(store.itemCount(box.id), 1);
  });

  test('C4: вещь переложили в другую коробку', () {
    final Box boxA = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Box boxB = store.addBox(
      name: 'Коробка 2',
      nfcUid: 'B-2',
      anchorId: third.id,
    );
    final Item item = store.addItem(name: 'Сапоги', boxId: boxA.id);

    store.setItemBox(item.id, boxB.id);

    expect(store.itemsInBox(boxA.id), isEmpty);
    expect(store.itemsInBox(boxB.id).single.id, item.id);
  });

  test('C5: с вещи сняли коробку — она вне коробок', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Item item = store.addItem(name: 'Ботинки', boxId: box.id);

    store.setItemBox(item.id, null);

    expect(store.itemById(item.id)!.boxId, isNull);
    expect(store.itemsInBox(null).single.id, item.id);
    expect(store.itemsInBox(box.id), isEmpty);
  });

  test('C6: удаление коробки оставляет вещи без коробки с её якорем', () async {
    final Box boxA = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Item item = store.addItem(name: 'Кеды', boxId: boxA.id);

    await store.removeBox(boxA.id);

    expect(store.boxById(boxA.id), isNull);
    expect(store.itemById(item.id)!.boxId, isNull);
    expect(store.itemById(item.id)!.anchorId, first.id);
    expect(store.itemById(item.id)!.name, 'Кеды');
  });

  test('C7: удаление якоря оставляет коробки без якоря', () async {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );

    await store.removeAnchor(first.id);

    expect(store.anchorById(first.id), isNull);
    expect(store.boxById(box.id)!.anchorId, isNull);
  });

  test('C8: коробка без якоря допустима и попадает в «Без якоря»', () {
    final Box box = store.addBox(name: 'Прочее', nfcUid: 'B-9');
    store.addItem(name: 'Кроссовки старые', boxId: box.id);

    expect(box.anchorId, isNull);
    expect(store.boxesInAnchor(first.id), isEmpty);

    final CatalogTree tree = store.catalogTree();
    final AnchorNode orphans = tree.anchors.firstWhere(
      (AnchorNode node) => node.anchor == null,
    );
    expect(orphans.boxes.single.box!.id, box.id);
  });

  test('C9: вещь привязана только к якорю', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Item item = store.addItem(name: 'Ботинки', anchorId: first.id);

    expect(item.anchorId, first.id);
    expect(item.boxId, isNull);
    expect(
      () => store.addItem(name: 'Кеды', boxId: box.id, anchorId: first.id),
      throwsStateError,
    );

    // В каталоге вещь лежит под якорем в группе «Без коробки».
    final AnchorNode node = store.catalogTree().anchors.firstWhere(
      (AnchorNode node) => node.anchor?.id == first.id,
    );
    final BoxNode direct = node.boxes.firstWhere(
      (BoxNode box) => box.box == null,
    );
    expect(direct.items.single.id, item.id);
  });

  test('C10: поиск различает цель, соседа и чужой якорь', () {
    chainNeighbors();
    final Anchor target = second;
    final Anchor neighbor = first;
    final Anchor stranger = store.addAnchor(name: 'Девятый', nfcUid: 'G-9');

    expect(store.relationTo(target.id, target.id), GeoTagRelation.target);
    expect(store.relationTo(neighbor.id, target.id), GeoTagRelation.neighbor);
    expect(store.relationTo(stranger.id, target.id), GeoTagRelation.other);
  });

  test('C11: у вещи без привязки нет района для поиска', () {
    final Item item = store.addItem(name: 'Потеряшка');

    expect(store.itemById(item.id)!.boxId, isNull);
    expect(store.itemById(item.id)!.anchorId, isNull);
    expect(store.boxes, isEmpty);
  });

  test('C12: виды тегов по алфавиту, тег один на вид', () {
    final TagType season = store.addTagType('Сезон');
    final TagType owner = store.addTagType('Владелец');
    final Tag summer = store.addTag(tagTypeId: season.id, name: 'Летняя');
    final Tag winter = store.addTag(tagTypeId: season.id, name: 'Зимняя');
    final Tag sveta = store.addTag(tagTypeId: owner.id, name: 'Светина');

    expect(store.tagTypes.map((TagType type) => type.name), <String>[
      'Владелец',
      'Сезон',
    ]);

    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    expect(
      () => store.addItem(
        name: 'Босоножки',
        boxId: box.id,
        tagIds: <String>[summer.id, winter.id],
      ),
      throwsStateError,
    );

    final Item item = store.addItem(
      name: 'Босоножки',
      boxId: box.id,
      tagIds: <String>[summer.id, sveta.id],
    );
    expect(store.tagsOfItem(item.id), hasLength(2));
  });

  test(
    'C13: фото — основное первое, смена перемещением, файл один на вещь',
    () {
      final Box box = store.addBox(
        name: 'Коробка 1',
        nfcUid: 'B-1',
        anchorId: first.id,
      );
      final Item item = store.addItem(name: 'Туфли', boxId: box.id);

      store.addPhoto(item.id, path: 'a.jpg', caption: 'вид сбоку');
      final String bId = store
          .addPhoto(item.id, path: 'b.jpg', caption: 'чек')
          .id;

      expect(store.itemById(item.id)!.defaultPhoto?.path, 'a.jpg');

      store.setDefaultPhoto(item.id, bId);
      expect(store.itemById(item.id)!.photos.first.path, 'b.jpg');

      final Item other = store.addItem(name: 'Кеды', boxId: box.id);
      expect(() => store.addPhoto(other.id, path: 'b.jpg'), throwsStateError);
    },
  );

  test('C14: переклейка стикера — меняется подпись, вещи остаются', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    store.addItem(name: 'Сапоги', boxId: box.id);

    // Стикер переклеили на другую физическую коробку и переименовали.
    store.updateBox(box.copyWith(name: 'Коробка 7'));

    expect(store.boxById(box.id)!.name, 'Коробка 7');
    expect(store.itemsInBox(box.id), hasLength(1));
  });

  test('C15: выбрали вещь, прочекали метку коробки — вещь переехала', () {
    final Box boxA = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Box boxB = store.addBox(
      name: 'Коробка 2',
      nfcUid: 'B-2',
      anchorId: third.id,
    );
    final Item item = store.addItem(name: 'Кроссовки', boxId: boxA.id);

    store.bindItemByNfcUid(item.id, 'B-2');

    expect(store.itemById(item.id)!.boxId, boxB.id);
    expect(store.itemsInBox(boxA.id), isEmpty);
    expect(store.itemsInBox(boxB.id).single.id, item.id);
  });

  test('C16: скан якоря привязывает вещь к якорю и снимает коробку', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Item item = store.addItem(name: 'Кеды', boxId: box.id);

    store.bindItemByNfcUid(item.id, 'G-2');

    expect(store.itemById(item.id)!.anchorId, second.id);
    expect(store.itemById(item.id)!.boxId, isNull);
  });

  test('C17: скан неизвестной метки не привязывает вещь', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    final Item item = store.addItem(name: 'Кеды', boxId: box.id);

    expect(
      () => store.bindItemByNfcUid(item.id, 'НЕИЗВЕСТНАЯ'),
      throwsStateError,
    );
    expect(store.itemById(item.id)!.boxId, box.id);
  });

  test('C25: поиск по слогам — все слоги, затем слоги по алфавиту', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    for (final String name in <String>[
      'Пони',
      'Наездники',
      'Понарошку',
      'Понаехали',
      'Кроссовки',
    ]) {
      store.addItem(name: name, boxId: box.id);
    }

    final List<Item> result = store.searchItemsRanked('ПО НА');

    expect(result.map((Item item) => item.name), <String>[
      'Понаехали',
      'Понарошку',
      'Наездники',
      'Пони',
    ]);
  });

  test('C26: поиск по тегам — любой из выбранных, без ранжирования', () {
    final TagType season = store.addTagType('Сезон');
    final Tag summer = store.addTag(tagTypeId: season.id, name: 'Летняя');
    final Tag winter = store.addTag(tagTypeId: season.id, name: 'Зимняя');
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    store.addItem(
      name: 'Босоножки',
      boxId: box.id,
      tagIds: <String>[summer.id],
    );
    store.addItem(name: 'Сапоги', boxId: box.id, tagIds: <String>[winter.id]);
    store.addItem(name: 'Кеды', boxId: box.id);

    final List<Item> result = store.searchItemsRanked(
      '',
      tagIds: <String>[summer.id, winter.id],
    );

    expect(result.map((Item item) => item.name), <String>[
      'Босоножки',
      'Сапоги',
    ]);
  });

  test('C27: текст и теги складываются, теги не ранжируют', () {
    final TagType season = store.addTagType('Сезон');
    final Tag summer = store.addTag(tagTypeId: season.id, name: 'Летняя');
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    store.addItem(
      name: 'Понарошку',
      boxId: box.id,
      tagIds: <String>[summer.id],
    );
    store.addItem(name: 'Пони', boxId: box.id, tagIds: <String>[summer.id]);
    store.addItem(name: 'Полевые', boxId: box.id);

    final List<Item> result = store.searchItemsRanked(
      'по',
      tagIds: <String>[summer.id],
    );

    expect(result.map((Item item) => item.name), <String>['Понарошку', 'Пони']);
  });

  test('C28: «ё» и «е» считаются одной буквой', () {
    final Box box = store.addBox(
      name: 'Коробка 1',
      nfcUid: 'B-1',
      anchorId: first.id,
    );
    store.addItem(name: 'Ёлки', boxId: box.id);
    store.addItem(name: 'Еловый', boxId: box.id);
    store.addItem(name: 'Кроссовки', boxId: box.id);

    expect(
      store.searchItemsRanked('ел').map((Item item) => item.name),
      <String>['Ёлки', 'Еловый'],
    );
    expect(
      store.searchItemsRanked('ёл').map((Item item) => item.name),
      <String>['Ёлки', 'Еловый'],
    );
  });
}
