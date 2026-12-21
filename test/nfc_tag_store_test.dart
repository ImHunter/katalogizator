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
}
