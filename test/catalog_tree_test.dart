import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_tree.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';

DateTime _moment() => DateTime(2026, 1, 1);

Anchor _anchor(
  String id, {
  String nfcUid = '',
  String name = '',
  String description = '',
}) {
  return Anchor(
    id: id,
    name: name,
    nfcUid: nfcUid.isEmpty ? 'G-$id' : nfcUid,
    description: description,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

Box _box(
  String id, {
  String nfcUid = '',
  String name = '',
  String description = '',
  String? anchorId,
}) {
  return Box(
    id: id,
    name: name,
    nfcUid: nfcUid.isEmpty ? 'B-$id' : nfcUid,
    description: description,
    anchorId: anchorId,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

Item _item(String id, {String? boxId, String? anchorId, String name = ''}) {
  return Item(
    id: id,
    name: name.isEmpty ? 'Вещь $id' : name,
    boxId: boxId,
    anchorId: anchorId,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

CatalogStore _store(List<Anchor> anchors, List<Box> boxes, List<Item> items) =>
    CatalogStore(anchors: anchors, boxes: boxes, items: items);

void main() {
  test('C29: иерархия якорь → коробки → вещи', () {
    final CatalogTree tree = buildCatalogTree(
      anchors: <Anchor>[_anchor('g1')],
      boxes: <Box>[
        _box('b1', anchorId: 'g1'),
        _box('b2', anchorId: 'g1'),
      ],
      items: <Item>[
        _item('i1', boxId: 'b1', name: 'Кроссовки'),
        _item('i2', boxId: 'b2', name: 'Сапоги'),
      ],
    );

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g1');
    expect(
      tree.anchors.single.boxes.map((BoxNode node) => node.box!.id),
      <String>['b1', 'b2'],
    );
    expect(tree.anchors.single.boxes.first.items.single.name, 'Кроссовки');
  });

  test('C30: коробка без якоря и вещь без привязки', () {
    final CatalogTree tree = buildCatalogTree(
      anchors: <Anchor>[_anchor('g1')],
      boxes: <Box>[
        _box('b1', anchorId: 'g1'),
        _box('b-orphan', anchorId: 'нет-такого'),
      ],
      items: <Item>[
        _item('i1', boxId: 'b1'),
        _item('i2', boxId: 'b-orphan'),
        _item('i3'),
      ],
    );

    expect(tree.anchors, hasLength(2));
    expect(tree.anchors.first.anchor!.id, 'g1');
    expect(tree.anchors.last.anchor, isNull);

    final AnchorNode orphans = tree.anchors.last;
    expect(orphans.boxes.map((BoxNode node) => node.box?.id), <String?>[
      'b-orphan',
      null,
    ]);
    expect(orphans.boxes.last.items.single.id, 'i3');
  });

  test('C31: сортировка по названию, затем по NFC-коду', () {
    final CatalogTree tree = buildCatalogTree(
      anchors: <Anchor>[
        _anchor('g3', nfcUid: 'C-3'),
        _anchor('g1', nfcUid: 'A-1', description: 'Яблочный'),
        _anchor('g2', nfcUid: 'B-2', description: 'Банановый'),
      ],
      boxes: <Box>[
        _box('b1', anchorId: 'g1', description: 'Зимняя'),
        _box('b2', anchorId: 'g1', name: 'Летняя'),
        _box('b3', anchorId: 'g1', nfcUid: 'D-4'),
        _box('b4', anchorId: 'g2'),
        _box('b5', anchorId: 'g3'),
      ],
      items: <Item>[
        _item('i1', boxId: 'b1'),
        _item('i2', boxId: 'b2'),
        _item('i3', boxId: 'b3'),
        _item('i4', boxId: 'b4'),
        _item('i5', boxId: 'b5'),
      ],
    );

    final List<String?> uids = tree.anchors
        .where((AnchorNode node) => node.anchor != null)
        .map((AnchorNode node) => node.anchor!.nfcUid)
        .toList();

    // Названные раньше безымянных, внутри названных — по алфавиту.
    expect(uids, <String?>['B-2', 'A-1', 'C-3']);

    final List<String?> boxUids = tree.anchors
        .firstWhere((AnchorNode node) => node.anchor?.id == 'g1')
        .boxes
        .map((BoxNode node) => node.box?.nfcUid)
        .toList();

    // «Зимняя» и «Летняя» — по алфавиту, безымянная D-4 после них.
    expect(boxUids, <String>['B-b1', 'B-b2', 'D-4']);
  });

  test('C32: «Показать по якорю» оставляет только его ветку', () {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g1'), _anchor('g2')],
      <Box>[_box('b1', anchorId: 'g1'), _box('b2', anchorId: 'g2')],
      <Item>[_item('i1', boxId: 'b1'), _item('i2', boxId: 'b2')],
    );

    final CatalogTree tree = store.catalogTree(onlyAnchorId: 'g1');

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g1');
    expect(tree.anchors.single.boxes.single.box!.id, 'b1');
    expect(tree.anchors.single.boxes.single.items.single.id, 'i1');
  });

  test('C33: «Показать по коробке» оставляет якорь и эту коробку', () {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g1')],
      <Box>[_box('b1', anchorId: 'g1'), _box('b2', anchorId: 'g1')],
      <Item>[_item('i1', boxId: 'b1'), _item('i2', boxId: 'b2')],
    );

    final CatalogTree tree = store.catalogTree(onlyBoxId: 'b2');

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g1');
    expect(tree.anchors.single.boxes.single.box!.id, 'b2');
    expect(tree.anchors.single.boxes.single.items.single.id, 'i2');
  });

  test('каталог коробки без якоря показывает её вещи', () {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g1')],
      <Box>[_box('b1')],
      <Item>[_item('i1', boxId: 'b1')],
    );

    final CatalogTree tree = store.catalogTree(onlyBoxId: 'b1');

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor, isNull);
    expect(tree.anchors.single.boxes.single.box!.id, 'b1');
    expect(tree.anchors.single.boxes.single.items.single.id, 'i1');
  });

  test('C34: пустые якоря и коробки показываются', () {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g-empty'), _anchor('g-full')],
      <Box>[
        _box('b1', anchorId: 'g-full'),
        _box('b-empty', anchorId: 'g-full'),
        _box('b-orphan-empty'),
      ],
      <Item>[_item('i1', boxId: 'b1')],
    );

    final CatalogTree tree = store.catalogTree();

    final AnchorNode emptyAnchor = tree.anchors.firstWhere(
      (AnchorNode node) => node.anchor?.id == 'g-empty',
    );
    expect(emptyAnchor.boxes, isEmpty);

    final AnchorNode fullAnchor = tree.anchors.firstWhere(
      (AnchorNode node) => node.anchor?.id == 'g-full',
    );
    expect(
      fullAnchor.boxes.map((BoxNode node) => node.box?.id),
      containsAll(<String?>['b1', 'b-empty']),
    );
    final BoxNode emptyBox = fullAnchor.boxes.firstWhere(
      (BoxNode node) => node.box?.id == 'b-empty',
    );
    expect(emptyBox.items, isEmpty);

    final AnchorNode orphans = tree.anchors.firstWhere(
      (AnchorNode node) => node.anchor == null,
    );
    expect(orphans.boxes.map((BoxNode node) => node.box?.id), <String?>[
      'b-orphan-empty',
    ]);
    expect(orphans.boxes.single.items, isEmpty);
  });

  test('поиск показывает только ветки с совпавшими вещами', () {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g-empty'), _anchor('g-full')],
      <Box>[
        _box('b1', anchorId: 'g-full'),
        _box('b-empty', anchorId: 'g-full'),
      ],
      <Item>[_item('i1', boxId: 'b1', name: 'Кроссовки')],
    );

    final CatalogTree tree = store.catalogTree(query: 'Кроссовки');

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g-full');
    expect(
      tree.anchors.single.boxes.map((BoxNode node) => node.box?.id),
      <String?>['b1'],
    );
  });

  test('вещь, привязанная к якорю, лежит в группе «Без коробки»', () {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g1', name: 'Левый отсек')],
      <Box>[_box('b1', anchorId: 'g1')],
      <Item>[
        _item('i1', boxId: 'b1', name: 'Кроссовки'),
        _item('i2', anchorId: 'g1', name: 'Ботинки'),
      ],
    );

    final CatalogTree tree = store.catalogTree();
    final AnchorNode node = tree.anchors.single;

    expect(node.boxes, hasLength(2));
    expect(node.boxes.first.box!.id, 'b1');
    expect(node.boxes.last.box, isNull);
    expect(node.boxes.last.items.single.id, 'i2');

    // В режиме «по якорю» группа тоже остаётся.
    final CatalogTree byAnchor = store.catalogTree(onlyAnchorId: 'g1');
    expect(byAnchor.anchors.single.boxes.last.box, isNull);
    expect(byAnchor.anchors.single.boxes.last.items.single.id, 'i2');
  });

  test('фильтр по тегу работает без текста и не меняет иерархию', () {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g1', name: 'Левый отсек')],
      <Box>[_box('b1', anchorId: 'g1', name: 'Лето')],
      <Item>[
        _item('i1', boxId: 'b1', name: 'Сандалии'),
        _item('i2', boxId: 'b1', name: 'Кроссовки'),
      ],
    );
    final TagType type = store.addTagType('Сезон');
    final Tag summer = store.addTag(tagTypeId: type.id, name: 'Летняя');
    store.setItemTags('i1', <String>[summer.id]);

    final CatalogTree tree = store.catalogTree(tagIds: <String>[summer.id]);

    // Якорь и коробка на месте, но вещь только с тегом.
    expect(tree.anchors.single.anchor!.id, 'g1');
    expect(
      tree.anchors.single.boxes.single.items.map((Item item) => item.name),
      <String>['Сандалии'],
    );
  });

  test('удалённая область показа не оставляет пустой экран', () async {
    final CatalogStore store = _store(
      <Anchor>[_anchor('g1', name: 'Левый отсек')],
      <Box>[_box('b1', anchorId: 'g1')],
      <Item>[
        _item('i1', boxId: 'b1', name: 'Кроссовки'),
        _item('i2', anchorId: 'g1', name: 'Ботинки'),
      ],
    );

    await store.removeBox('b1');

    final CatalogTree tree = store.catalogTree(onlyBoxId: 'b1');

    // Коробки больше нет — фильтр игнорируется. Её вещь сохранила якорь
    // коробки и осталась под тем же якорем, но уже без коробки.
    expect(tree.anchors.map((AnchorNode node) => node.anchor?.id), <String?>[
      'g1',
    ]);
    expect(tree.anchors.single.boxes.single.box, isNull);
    expect(
      tree.anchors.single.boxes.single.items
          .map((Item item) => item.id)
          .toSet(),
      <String>{'i1', 'i2'},
    );
  });
}
