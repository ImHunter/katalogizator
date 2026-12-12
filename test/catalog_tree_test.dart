import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_tree.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/nfc_tag.dart';

DateTime _moment() => DateTime(2026, 1, 1);

NfcTag _geo(String id, {String uid = '', String description = ''}) {
  return NfcTag(
    id: id,
    uid: uid.isEmpty ? 'G-$id' : uid,
    kind: NfcTagKind.geo,
    description: description,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

NfcTag _box(
  String id, {
  String uid = '',
  String label = '',
  String description = '',
  String? geoTagId,
}) {
  return NfcTag(
    id: id,
    uid: uid.isEmpty ? 'B-$id' : uid,
    kind: NfcTagKind.box,
    label: label,
    description: description,
    geoTagId: geoTagId,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

Item _item(String id, {String? boxTagId, String name = ''}) {
  return Item(
    id: id,
    name: name.isEmpty ? 'Вещь $id' : name,
    boxTagId: boxTagId,
    createdAt: _moment(),
    updatedAt: _moment(),
  );
}

CatalogStore _store(List<NfcTag> tags, List<Item> items) =>
    CatalogStore(nfcTags: tags, items: items);

void main() {
  test('C29: иерархия якорь → коробки → вещи', () {
    final CatalogStore store = _store(
      <NfcTag>[
        _geo('g1'),
        _box('b1', geoTagId: 'g1'),
        _box('b2', geoTagId: 'g1'),
      ],
      <Item>[
        _item('i1', boxTagId: 'b1', name: 'Кроссовки'),
        _item('i2', boxTagId: 'b2', name: 'Сапоги'),
      ],
    );

    final CatalogTree tree = store.catalogTree();

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g1');
    expect(
      tree.anchors.single.boxes.map((BoxNode node) => node.box!.id),
      <String>['b1', 'b2'],
    );
    expect(tree.anchors.single.boxes.first.items.single.name, 'Кроссовки');
  });

  test('C30: коробка без якоря и вещь без коробки', () {
    final CatalogStore store = _store(
      <NfcTag>[
        _geo('g1'),
        _box('b1', geoTagId: 'g1'),
        _box('b-orphan', geoTagId: 'нет-такого'),
      ],
      <Item>[
        _item('i1', boxTagId: 'b1'),
        _item('i2', boxTagId: 'b-orphan'),
        _item('i3'),
      ],
    );

    final CatalogTree tree = store.catalogTree();

    expect(tree.anchors, hasLength(2));
    expect(tree.anchors.first.anchor!.id, 'g1');
    expect(tree.anchors.last.anchor, isNull);

    final AnchorNode orphans = tree.anchors.last;
    expect(
      orphans.boxes.map((BoxNode node) => node.box?.id),
      <String?>['b-orphan', null],
    );
    expect(orphans.boxes.last.items.single.id, 'i3');
  });

  test('C31: сортировка по названию, затем по UID', () {
    final CatalogStore store = _store(
      <NfcTag>[
        _geo('g3', uid: 'C-3'),
        _geo('g1', uid: 'A-1', description: 'Яблочный'),
        _geo('g2', uid: 'B-2', description: 'Банановый'),
        _box('b1', geoTagId: 'g1', description: 'Зимняя'),
        _box('b2', geoTagId: 'g1', label: 'Летняя'),
        _box('b3', geoTagId: 'g1', uid: 'D-4'),
        _box('b4', geoTagId: 'g2'),
        _box('b5', geoTagId: 'g3'),
      ],
      <Item>[
        _item('i1', boxTagId: 'b1'),
        _item('i2', boxTagId: 'b2'),
        _item('i3', boxTagId: 'b3'),
        _item('i4', boxTagId: 'b4'),
        _item('i5', boxTagId: 'b5'),
      ],
    );

    final CatalogTree tree = store.catalogTree();
    final List<String> uids = tree.anchors
        .where((AnchorNode node) => node.anchor != null)
        .map((AnchorNode node) => node.anchor!.uid)
        .toList();

    // Названные раньше безымянных, внутри названных — по алфавиту.
    expect(uids, <String>['B-2', 'A-1', 'C-3']);

    final List<String?> boxUids = tree.anchors
        .firstWhere((AnchorNode node) => node.anchor?.id == 'g1')
        .boxes
        .map((BoxNode node) => node.box?.uid)
        .toList();

    // «Зимняя» и «Летняя» — по алфавиту, безымянная D-4 после них.
    expect(boxUids, <String>['B-b1', 'B-b2', 'D-4']);
  });

  test('C32: «Показать по якорю» оставляет только его ветку', () {
    final CatalogStore store = _store(
      <NfcTag>[
        _geo('g1'),
        _geo('g2'),
        _box('b1', geoTagId: 'g1'),
        _box('b2', geoTagId: 'g2'),
      ],
      <Item>[
        _item('i1', boxTagId: 'b1'),
        _item('i2', boxTagId: 'b2'),
      ],
    );

    final CatalogTree tree = store.catalogTree(onlyGeoTagId: 'g1');

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g1');
    expect(tree.anchors.single.boxes.single.box!.id, 'b1');
    expect(tree.anchors.single.boxes.single.items.single.id, 'i1');
  });

  test('C33: «Показать по коробке» оставляет якорь и эту коробку', () {
    final CatalogStore store = _store(
      <NfcTag>[
        _geo('g1'),
        _box('b1', geoTagId: 'g1'),
        _box('b2', geoTagId: 'g1'),
      ],
      <Item>[
        _item('i1', boxTagId: 'b1'),
        _item('i2', boxTagId: 'b2'),
      ],
    );

    final CatalogTree tree = store.catalogTree(onlyBoxTagId: 'b2');

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g1');
    expect(tree.anchors.single.boxes.single.box!.id, 'b2');
    expect(tree.anchors.single.boxes.single.items.single.id, 'i2');
  });

  test('C34: пустые уровни скрыты', () {
    final CatalogStore store = _store(
      <NfcTag>[
        _geo('g-empty'),
        _geo('g-full'),
        _box('b1', geoTagId: 'g-full'),
      ],
      <Item>[_item('i1', boxTagId: 'b1')],
    );

    final CatalogTree tree = store.catalogTree();

    expect(tree.anchors, hasLength(1));
    expect(tree.anchors.single.anchor!.id, 'g-full');
  });
}
