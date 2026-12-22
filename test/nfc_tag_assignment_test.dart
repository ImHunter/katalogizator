import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/nfc/nfc_tag_assignment.dart';

void main() {
  test('сервис различает свободную, свою, чужую метку и другой вид', () {
    final CatalogStore store = CatalogStore();
    final Anchor tagged = store.addAnchor(name: 'A', nfcUid: 'TAG-A');
    final Anchor freeAnchor = store.addAnchor(name: 'B');
    final freeBox = store.addBox(name: 'C');
    final NfcTagAssignmentService assignments = NfcTagAssignmentService(store);

    expect(assignments.decide(freeAnchor, 'NEW'), isA<NfcTagFree>());
    expect(assignments.decide(tagged, 'TAG-A'), isA<NfcTagOwn>());

    final NfcTagTransferRequired transfer =
        assignments.decide(freeAnchor, 'TAG-A') as NfcTagTransferRequired;
    expect(transfer.owner.id, tagged.id);

    final NfcTagWrongKind wrong =
        assignments.decide(freeBox, 'TAG-A') as NfcTagWrongKind;
    expect(wrong.owner.id, tagged.id);
  });

  test('сервис ставит, переносит и снимает метку', () {
    final CatalogStore store = CatalogStore();
    final NfcTagAssignmentService assignments = NfcTagAssignmentService(store);
    final Anchor first = store.addAnchor(name: 'Первый');
    final Anchor second = store.addAnchor(name: 'Второй');

    assignments.assignFree(first, 'TAG-1');
    expect(store.anchorById(first.id)!.nfcUid, 'TAG-1');

    final undo = assignments.transfer(second, 'TAG-1');
    expect(store.anchorById(first.id)!.nfcUid, isNull);
    expect(store.anchorById(second.id)!.nfcUid, 'TAG-1');
    expect(undo, isNotNull);

    assignments.remove(second);
    expect(store.anchorById(second.id)!.nfcUid, isNull);
  });
}
