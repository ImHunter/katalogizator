import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';

void main() {
  test('setEntityNfcUid ставит, заменяет и снимает метку', () {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Якорь');
    final Box box = store.addBox(name: 'Коробка', nfcUid: 'TAG-B');

    final undo = store.setEntityNfcUid(anchor.id, 'TAG-A');
    expect(store.anchorById(anchor.id)!.nfcUid, 'TAG-A');
    expect(undo, isNotNull);

    undo!.undo();
    expect(store.anchorById(anchor.id)!.nfcUid, isNull);

    expect(() => store.setEntityNfcUid(anchor.id, 'TAG-B'), throwsStateError);
    expect(store.boxById(box.id)!.nfcUid, 'TAG-B');
  });

  test('setEntityNfcUid снимает метку и не трогает вещь', () {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'TAG-A');
    final String itemId = store.addItem(name: 'Вещь').id;

    store.setEntityNfcUid(anchor.id, null);
    expect(store.anchorById(anchor.id)!.nfcUid, isNull);

    expect(() => store.setEntityNfcUid(itemId, 'TAG-X'), throwsStateError);
  });

  test('transferNfcUid переносит метку между якорями и заменяет текущую', () {
    final CatalogStore store = CatalogStore();
    final Anchor source = store.addAnchor(name: 'Источник', nfcUid: 'TAG-A');
    final Anchor target = store.addAnchor(name: 'Цель', nfcUid: 'TAG-B');

    final undo = store.transferNfcUid(target.id, 'TAG-A');
    expect(store.anchorById(source.id)!.nfcUid, isNull);
    expect(store.anchorById(target.id)!.nfcUid, 'TAG-A');
    expect(store.anchorByNfcUid('TAG-B'), isNull);
    expect(undo, isNotNull);

    undo!.undo();
    expect(store.anchorById(source.id)!.nfcUid, 'TAG-A');
    expect(store.anchorById(target.id)!.nfcUid, 'TAG-B');
  });

  test('transferNfcUid запрещает перенос между якорем и коробкой', () {
    final CatalogStore store = CatalogStore();
    store.addAnchor(name: 'Якорь', nfcUid: 'TAG-A');
    final Box box = store.addBox(name: 'Коробка');

    expect(() => store.transferNfcUid(box.id, 'TAG-A'), throwsStateError);
    expect(store.anchorByNfcUid('TAG-A')?.name, 'Якорь');
    expect(store.boxById(box.id)!.nfcUid, isNull);
  });
}
