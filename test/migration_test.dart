import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/db/app_database.dart';
import 'package:katalogizator/data/models/entity.dart';

void main() {
  test(
    'миграция v5→v6 переносит NFC-метки в реестр и сохраняет данные',
    () async {
      final AppDatabase db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (db) {
            db.execute('''
            CREATE TABLE anchors (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT '',
              nfc_uid TEXT NULL UNIQUE,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            db.execute('''
            CREATE TABLE boxes (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT '',
              nfc_uid TEXT NULL UNIQUE,
              anchor_id TEXT NULL REFERENCES anchors(id) ON DELETE SET NULL,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            db.execute(
              "INSERT INTO anchors (id, name, description, nfc_uid, created_at, updated_at) "
              "VALUES ('a1', 'Якорь', '', 'A-1', 0, 0)",
            );
            db.execute(
              "INSERT INTO anchors (id, name, description, nfc_uid, created_at, updated_at) "
              "VALUES ('a2', 'Якорь без метки', '', NULL, 0, 0)",
            );
            db.execute(
              "INSERT INTO boxes (id, name, description, nfc_uid, anchor_id, created_at, updated_at) "
              "VALUES ('b1', 'Коробка', '', 'B-1', 'a1', 0, 0)",
            );
            db.execute(
              "INSERT INTO boxes (id, name, description, nfc_uid, anchor_id, created_at, updated_at) "
              "VALUES ('b2', 'Коробка без метки', '', NULL, 'a1', 0, 0)",
            );
            db.execute('PRAGMA user_version = 5');
          },
        ),
      );
      addTearDown(db.close);

      final anchorRows = await db.select(db.anchors).get();
      final boxRows = await db.select(db.boxes).get();
      final tags = await db.select(db.nfcTags).get();
      expect(anchorRows.map((row) => row.name), contains('Якорь'));
      expect(boxRows.map((row) => row.name), contains('Коробка'));
      expect(tags.map((row) => row.uid).toSet(), <String>{'A-1', 'B-1'});
      final NfcTag anchorTag = tags.firstWhere((row) => row.uid == 'A-1');
      expect(anchorTag.ownerKind, EntityKind.anchor.index);
      expect(anchorTag.ownerId, 'a1');
      final NfcTag boxTag = tags.firstWhere((row) => row.uid == 'B-1');
      expect(boxTag.ownerKind, EntityKind.box.index);
      expect(boxTag.ownerId, 'b1');

      await db
          .into(db.anchors)
          .insert(
            AnchorsCompanion.insert(
              id: 'a3',
              name: 'Новый',
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          );
      await db
          .into(db.boxes)
          .insert(
            BoxesCompanion.insert(
              id: 'b3',
              name: 'Новая',
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          );
      expect((await db.select(db.nfcTags).get()).length, 2);
    },
  );

  test('реестр не даёт один код двум владельцам', () async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await db
        .into(db.nfcTags)
        .insert(
          NfcTagsCompanion.insert(
            uid: 'SAME',
            ownerKind: EntityKind.anchor.index,
            ownerId: 'a1',
          ),
        );
    await expectLater(
      db
          .into(db.nfcTags)
          .insert(
            NfcTagsCompanion.insert(
              uid: 'SAME',
              ownerKind: EntityKind.box.index,
              ownerId: 'b1',
            ),
          ),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      db
          .into(db.nfcTags)
          .insert(
            NfcTagsCompanion.insert(
              uid: 'OTHER',
              ownerKind: EntityKind.anchor.index,
              ownerId: 'a1',
            ),
          ),
      throwsA(isA<Exception>()),
    );
  });
}
