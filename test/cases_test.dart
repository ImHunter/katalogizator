import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/nfc_tag.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

/// Кейсы проверки модели. Номера совпадают с разделом «Кейсы» в концепции.
void main() {
  late CatalogStore store;
  late NfcTag first;
  late NfcTag second;
  late NfcTag third;

  setUp(() {
    store = CatalogStore();
    first = store.addGeoTag('G-1');
    second = store.addGeoTag('G-2');
    third = store.addGeoTag('G-3');
  });

  void chainNeighbors() {
    store.setNeighbors(first.id, <String>[second.id]);
    store.setNeighbors(second.id, <String>[first.id, third.id]);
  }

  test('C1: разметка шкафа — три точки, соседство цепочкой, симметрия', () {
    chainNeighbors();

    expect(store.geoTags, hasLength(3));
    expect(store.neighborsOf(first.id).map((NfcTag t) => t.uid), <String>['G-2']);
    expect(
      store.neighborsOf(second.id).map((NfcTag t) => t.uid).toSet(),
      <String>{'G-1', 'G-3'},
    );
    // Связь 1-2 видна с обеих сторон.
    expect(store.tagById(first.id)!.neighborIds, contains(second.id));
    expect(store.tagById(second.id)!.neighborIds, contains(first.id));
  });

  test('C2: коробка — это метка с подписью и районом', () {
    final NfcTag box = store.addBoxTag(
      uid: 'B-12',
      geoTagId: second.id,
      label: 'Коробка 12',
      description: 'Зимняя обувь',
    );

    expect(box.isBox, isTrue);
    expect(box.displayName, 'Коробка 12');
    expect(box.geoTagId, second.id);
    expect(store.boxesInGeo(second.id).single.uid, 'B-12');
  });

  test('C3: вещь кладётся в коробку', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final Item item = store.addItem(name: 'Кроссовки', boxTagId: box.id);

    expect(item.boxTagId, box.id);
    expect(store.itemsInBox(box.id).single.name, 'Кроссовки');
    expect(store.itemCount(box.id), 1);
  });

  test('C4: вещь переложили в другую коробку', () {
    final NfcTag boxA =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final NfcTag boxB =
        store.addBoxTag(uid: 'B-2', geoTagId: third.id, label: 'Коробка 2');
    final Item item = store.addItem(name: 'Сапоги', boxTagId: boxA.id);

    store.moveItem(item.id, boxB.id);

    expect(store.itemsInBox(boxA.id), isEmpty);
    expect(store.itemsInBox(boxB.id).single.id, item.id);
  });

  test('C5: с вещи сняли коробку — она вне коробок', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final Item item = store.addItem(name: 'Ботинки', boxTagId: box.id);

    store.moveItem(item.id, null);

    expect(store.itemById(item.id)!.boxTagId, isNull);
    expect(store.itemsInBox(null).single.id, item.id);
    expect(store.itemsInBox(box.id), isEmpty);
  });

  test('C6: коробку с вещами удалить нельзя, после переноса — можно', () {
    final NfcTag boxA =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final NfcTag boxB =
        store.addBoxTag(uid: 'B-2', geoTagId: first.id, label: 'Коробка 2');
    final Item item = store.addItem(name: 'Кеды', boxTagId: boxA.id);

    expect(() => store.removeNfcTag(boxA.id), throwsStateError);

    store.moveItem(item.id, boxB.id);
    store.removeNfcTag(boxA.id);

    expect(store.tagById(boxA.id), isNull);
    expect(store.itemsInBox(boxB.id), hasLength(1));
  });

  test('C7: точку с коробками удалить нельзя; после смены района — можно', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');

    expect(() => store.removeNfcTag(first.id), throwsStateError);

    store.updateBoxTag(box.copyWith(geoTagId: second.id));
    store.removeNfcTag(first.id);

    expect(store.tagById(first.id), isNull);
    expect(store.boxesInGeo(second.id), hasLength(1));
  });

  test('C8: точка становится коробкой и уходит из соседей', () {
    chainNeighbors();

    store.changeKind(third.id, geoTagId: second.id, label: 'Коробка 3');

    final NfcTag changed = store.tagById(third.id)!;
    expect(changed.isBox, isTrue);
    expect(changed.geoTagId, second.id);
    expect(store.neighborsOf(second.id).map((NfcTag t) => t.uid),
        isNot(contains('G-3')));
  });

  test('C9: коробку с вещами в точку не превратить', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    store.addItem(name: 'Кроссовки', boxTagId: box.id);

    expect(() => store.changeKind(box.id), throwsStateError);
  });

  test('C10: поиск различает цель, соседа и чужую точку', () {
    chainNeighbors();
    final NfcTag target = second;
    final NfcTag neighbor = first;
    final NfcTag stranger = store.addGeoTag('G-9');

    expect(store.relationTo(target.id, target.id), GeoTagRelation.target);
    expect(store.relationTo(neighbor.id, target.id), GeoTagRelation.neighbor);
    expect(store.relationTo(stranger.id, target.id), GeoTagRelation.other);
  });

  test('C11: у вещи без коробки нет района для поиска', () {
    final Item item = store.addItem(name: 'Потеряшка');

    expect(store.itemById(item.id)!.boxTagId, isNull);
    expect(store.boxTags, isEmpty);
  });

  test('C12: виды тегов по алфавиту, тег один на вид', () {
    final season = store.addTagType('Сезон');
    final owner = store.addTagType('Владелец');
    final summer = store.addTag(tagTypeId: season.id, name: 'Летняя');
    final winter = store.addTag(tagTypeId: season.id, name: 'Зимняя');
    final sveta = store.addTag(tagTypeId: owner.id, name: 'Светина');

    expect(
      store.tagTypes.map((dynamic t) => t.name),
      <String>['Владелец', 'Сезон'],
    );

    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    expect(
      () => store.addItem(
        name: 'Босоножки',
        boxTagId: box.id,
        tagIds: <String>[summer.id, winter.id],
      ),
      throwsStateError,
    );

    final Item item = store.addItem(
      name: 'Босоножки',
      boxTagId: box.id,
      tagIds: <String>[summer.id, sveta.id],
    );
    expect(store.tagsOfItem(item.id), hasLength(2));
  });

  test('C13: фото — основное первое, смена перемещением, файл один на вещь', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final Item item = store.addItem(name: 'Туфли', boxTagId: box.id);

    store.addItemPhoto(item.id, path: 'a.jpg', caption: 'вид сбоку');
    store.addItemPhoto(item.id, path: 'b.jpg', caption: 'чек');

    expect(store.itemById(item.id)!.defaultPhoto?.path, 'a.jpg');

    store.setDefaultPhoto(item.id, 'b.jpg');
    expect(store.itemById(item.id)!.photos.first.path, 'b.jpg');

    final Item other = store.addItem(name: 'Кеды', boxTagId: box.id);
    expect(
      () => store.addItemPhoto(other.id, path: 'b.jpg'),
      throwsStateError,
    );
  });

  test('C14: переклейка стикера — меняется подпись, вещи остаются', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    store.addItem(name: 'Сапоги', boxTagId: box.id);

    // Стикер переклеили на другую физическую коробку и переименовали.
    store.updateBoxTag(box.copyWith(label: 'Коробка 7'));

    expect(store.tagById(box.id)!.label, 'Коробка 7');
    expect(store.itemsInBox(box.id), hasLength(1));
  });

  test('C15: выбрали вещь, прочекали метку коробки — вещь переехала', () {
    final NfcTag boxA =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final NfcTag boxB =
        store.addBoxTag(uid: 'B-2', geoTagId: third.id, label: 'Коробка 2');
    final Item item = store.addItem(name: 'Кроссовки', boxTagId: boxA.id);

    final NfcTag scanned = store.bindItemByTagUid(item.id, 'B-2');

    expect(scanned.id, boxB.id);
    expect(store.itemById(item.id)!.boxTagId, boxB.id);
    expect(store.itemsInBox(boxA.id), isEmpty);
    expect(store.itemsInBox(boxB.id).single.id, item.id);
  });

  test('C16: скан точки вместо метки коробки не привязывает вещь', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final Item item = store.addItem(name: 'Кеды', boxTagId: box.id);

    expect(
      () => store.bindItemByTagUid(item.id, 'G-2'),
      throwsStateError,
    );
    expect(store.itemById(item.id)!.boxTagId, box.id);
  });

  test('C17: скан неизвестной метки не привязывает вещь', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    final Item item = store.addItem(name: 'Кеды', boxTagId: box.id);

    expect(
      () => store.bindItemByTagUid(item.id, 'НЕИЗВЕСТНАЯ'),
      throwsStateError,
    );
    expect(store.itemById(item.id)!.boxTagId, box.id);
  });

  test('C25: поиск по слогам — все слоги, затем слоги по алфавиту', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    for (final String name in <String>[
      'Пони',
      'Наездники',
      'Понарошку',
      'Понаехали',
      'Кроссовки',
    ]) {
      store.addItem(name: name, boxTagId: box.id);
    }

    final List<Item> result = store.searchItemsRanked('ПО НА');

    expect(
      result.map((Item item) => item.name),
      <String>['Понаехали', 'Понарошку', 'Наездники', 'Пони'],
    );
  });

  test('C26: поиск по тегам — любой из выбранных, без ранжирования', () {
    final TagType season = store.addTagType('Сезон');
    final Tag summer = store.addTag(tagTypeId: season.id, name: 'Летняя');
    final Tag winter = store.addTag(tagTypeId: season.id, name: 'Зимняя');
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    store.addItem(name: 'Босоножки', boxTagId: box.id, tagIds: <String>[summer.id]);
    store.addItem(name: 'Сапоги', boxTagId: box.id, tagIds: <String>[winter.id]);
    store.addItem(name: 'Кеды', boxTagId: box.id);

    final List<Item> result = store.searchItemsRanked(
      '',
      tagIds: <String>[summer.id, winter.id],
    );

    expect(
      result.map((Item item) => item.name),
      <String>['Босоножки', 'Сапоги'],
    );
  });

  test('C27: текст и теги складываются, теги не ранжируют', () {
    final TagType season = store.addTagType('Сезон');
    final Tag summer = store.addTag(tagTypeId: season.id, name: 'Летняя');
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    store.addItem(
      name: 'Понарошку',
      boxTagId: box.id,
      tagIds: <String>[summer.id],
    );
    store.addItem(
      name: 'Пони',
      boxTagId: box.id,
      tagIds: <String>[summer.id],
    );
    store.addItem(name: 'Полевые', boxTagId: box.id);

    final List<Item> result = store.searchItemsRanked(
      'по',
      tagIds: <String>[summer.id],
    );

    expect(
      result.map((Item item) => item.name),
      <String>['Понарошку', 'Пони'],
    );
  });

  test('C28: «ё» и «е» считаются одной буквой', () {
    final NfcTag box =
        store.addBoxTag(uid: 'B-1', geoTagId: first.id, label: 'Коробка 1');
    store.addItem(name: 'Ёлки', boxTagId: box.id);
    store.addItem(name: 'Еловый', boxTagId: box.id);
    store.addItem(name: 'Кроссовки', boxTagId: box.id);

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
