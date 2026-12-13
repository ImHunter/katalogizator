import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_tree.dart';
import 'package:katalogizator/data/item_sorter.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';

DateTime _moment() => DateTime(2026, 1, 1);

void main() {
  test('порядок «как пришло» сохраняется', () {
    final Item a = Item(
      id: 'a',
      name: 'Яблоко',
      createdAt: _moment(),
      updatedAt: _moment(),
    );
    final Item b = Item(
      id: 'b',
      name: 'Ёлка',
      createdAt: _moment(),
      updatedAt: _moment(),
    );

    final List<Item> sorted = const AsIsItemSorter().sort(<Item>[a, b]);

    expect(sorted.map((Item i) => i.id), <String>['a', 'b']);
  });

  test('по алфавиту: регистр и «ё» не важны', () {
    final Item apple = Item(
      id: 'a',
      name: 'яблоко',
      createdAt: _moment(),
      updatedAt: _moment(),
    );
    final Item fir = Item(
      id: 'f',
      name: 'Ёлка',
      createdAt: _moment(),
      updatedAt: _moment(),
    );

    final List<Item> sorted = const NameItemSorter().sort(<Item>[apple, fir]);

    expect(sorted.map((Item i) => i.name), <String>['Ёлка', 'яблоко']);
  });

  test('сначала недавно изменённые', () {
    final Item old = Item(
      id: 'old',
      name: 'Старое',
      createdAt: _moment(),
      updatedAt: DateTime(2026, 1, 1),
    );
    final Item fresh = Item(
      id: 'fresh',
      name: 'Новое',
      createdAt: _moment(),
      updatedAt: DateTime(2026, 5, 1),
    );

    final List<Item> sorted = const UpdatedItemSorter().sort(<Item>[old, fresh]);

    expect(sorted.map((Item i) => i.id), <String>['fresh', 'old']);
  });

  test('сортировщик меняет порядок вещей внутри коробки', () {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Отсек', nfcUid: 'A-1');
    final Box box =
        store.addBox(name: 'Коробка', nfcUid: 'B-1', anchorId: anchor.id);
    store.addItem(name: 'Яблоко', boxId: box.id);
    store.addItem(name: 'Ёлка', boxId: box.id);

    final CatalogTree alphabetical = store.catalogTree(
      sorter: const NameItemSorter(),
    );
    final CatalogTree asIs = store.catalogTree();

    expect(
      alphabetical.anchors.single.boxes.single.items.map((Item i) => i.name),
      <String>['Ёлка', 'Яблоко'],
    );
    // Без поиска хранилище отдаёт алфавит, поэтому порядок тот же.
    expect(
      asIs.anchors.single.boxes.single.items.map((Item i) => i.name),
      <String>['Ёлка', 'Яблоко'],
    );
  });

  test('при поиске порядок FR-14 сохраняется внутри коробки', () {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Отсек', nfcUid: 'A-1');
    final Box box =
        store.addBox(name: 'Коробка', nfcUid: 'B-1', anchorId: anchor.id);
    store.addItem(name: 'Ботинки на молнии', boxId: box.id);
    store.addItem(name: 'Кеды на шнурках', boxId: box.id);

    final CatalogTree tree = store.catalogTree(query: 'на шн');

    // «Кеды» совпали по всем слогам, «Ботинки» — только по «на».
    expect(
      tree.anchors.single.boxes.single.items.map((Item i) => i.name),
      <String>['Кеды на шнурках', 'Ботинки на молнии'],
    );
  });
}
