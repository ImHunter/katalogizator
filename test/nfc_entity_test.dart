import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/nfc_entity.dart';

void main() {
  test('якорь и коробка — NfcEntity, вещь — нет', () {
    final DateTime now = DateTime(2026, 12, 21);
    final Anchor anchor = Anchor(
      id: 'anchor-1',
      name: 'Якорь',
      createdAt: now,
      updatedAt: now,
      nfcUid: null,
    );
    final Box box = Box(
      id: 'box-1',
      name: 'Коробка',
      createdAt: now,
      updatedAt: now,
      nfcUid: 'T-1',
    );
    final Item item = Item(
      id: 'item-1',
      name: 'Вещь',
      createdAt: now,
      updatedAt: now,
    );

    expect(anchor, isA<NfcEntity>());
    expect(box, isA<NfcEntity>());
    expect(item, isNot(isA<NfcEntity>()));
    expect(anchor, isA<Entity>());
    expect(item, isA<Entity>());
  });

  test('withNfcUid меняет и снимает метку, сохраняя вид сущности', () {
    final DateTime now = DateTime(2026, 12, 21);
    final Anchor anchor = Anchor(
      id: 'anchor-1',
      name: 'Якорь',
      createdAt: now,
      updatedAt: now,
      nfcUid: null,
    );
    final Box box = Box(
      id: 'box-1',
      name: 'Коробка',
      createdAt: now,
      updatedAt: now,
      nfcUid: 'T-1',
    );

    final Anchor withTag = anchor.withNfcUid('T-2');
    expect(withTag, isA<Anchor>());
    expect(withTag.nfcUid, 'T-2');
    expect(anchor.nfcUid, isNull);

    final Box withoutTag = box.withNfcUid(null);
    expect(withoutTag, isA<Box>());
    expect(withoutTag.nfcUid, isNull);
    expect(box.nfcUid, 'T-1');
  });
}
