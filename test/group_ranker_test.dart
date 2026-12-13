import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/catalog_tree.dart';
import 'package:katalogizator/data/group_ranker.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';

void main() {
  test('якоря поднимаются по лучшему совпадению', () {
    final CatalogStore store = CatalogStore();
    final Anchor alpha = store.addAnchor(name: 'Альфа', nfcUid: 'A-1');
    final Anchor beta = store.addAnchor(name: 'Бета', nfcUid: 'A-2');
    final Box alphaBox = store.addBox(
      name: 'Альфа-коробка',
      nfcUid: 'B-1',
      anchorId: alpha.id,
    );
    final Box betaBox = store.addBox(
      name: 'Бета-коробка',
      nfcUid: 'B-2',
      anchorId: beta.id,
    );
    store.addItem(name: 'Ботинки на молнии', boxId: alphaBox.id);
    store.addItem(name: 'Кеды на шнурках', boxId: betaBox.id);

    final CatalogTree ordinary = store.catalogTree(query: 'на шн');
    final CatalogTree ranked = store.catalogTree(
      query: 'на шн',
      rankGroups: true,
    );

    // Без ранжирования якоря идут по алфавиту.
    expect(ordinary.anchors.first.anchor!.id, alpha.id);
    // «Кеды» совпали по обоим слогам — их якорь выше.
    expect(ranked.anchors.first.anchor!.id, beta.id);
  });

  test('коробки внутри якоря поднимаются по лучшему совпадению', () {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Отсек', nfcUid: 'A-1');
    final Box first = store.addBox(
      name: 'А',
      nfcUid: 'B-1',
      anchorId: anchor.id,
    );
    final Box second = store.addBox(
      name: 'Б',
      nfcUid: 'B-2',
      anchorId: anchor.id,
    );
    store.addItem(name: 'Ботинки на молнии', boxId: first.id);
    store.addItem(name: 'Кеды на шнурках', boxId: second.id);

    final CatalogTree tree = store.catalogTree(
      query: 'на шн',
      rankGroups: true,
    );

    expect(tree.anchors.single.boxes.first.box!.id, second.id);
  });

  test('«Без коробки» тоже участвует в ранжировании', () {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Отсек', nfcUid: 'A-1');
    final Box box = store.addBox(
      name: 'Коробка',
      nfcUid: 'B-1',
      anchorId: anchor.id,
    );
    store.addItem(name: 'Ботинки на молнии', boxId: box.id);
    store.addItem(name: 'Кеды на шнурках', anchorId: anchor.id);

    final CatalogTree tree = store.catalogTree(
      query: 'на шн',
      rankGroups: true,
    );

    expect(tree.anchors.single.boxes.first.box, isNull);
  });

  test('без текста группы не ранжируются', () {
    final CatalogStore store = CatalogStore();
    final Anchor alpha = store.addAnchor(name: 'Альфа', nfcUid: 'A-1');
    final Anchor beta = store.addAnchor(name: 'Бета', nfcUid: 'A-2');
    final Box alphaBox = store.addBox(
      name: 'А',
      nfcUid: 'B-1',
      anchorId: alpha.id,
    );
    final Box betaBox = store.addBox(
      name: 'Б',
      nfcUid: 'B-2',
      anchorId: beta.id,
    );
    store.addItem(name: 'Кеды', boxId: alphaBox.id);
    store.addItem(name: 'Кеды', boxId: betaBox.id);

    final CatalogTree tree = store.catalogTree();
    final GroupRanker ranker = GroupRanker(store.items);

    expect(tree.anchors.first.anchor!.id, alpha.id);
    expect(ranker.boxRank(alphaBox.id), isNotNull);
  });
}
