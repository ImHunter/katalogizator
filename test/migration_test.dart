import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/db/app_database.dart';

void main() {
  test('миграция v4→v5 сохраняет данные и разрешает NFC без метки', () async {
    final AppDatabase db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (db) {
          db.execute('''
            CREATE TABLE anchors (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT '',
              nfc_uid TEXT NOT NULL UNIQUE,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          db.execute('''
            CREATE TABLE boxes (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT '',
              nfc_uid TEXT NOT NULL UNIQUE,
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
            "INSERT INTO boxes (id, name, description, nfc_uid, anchor_id, created_at, updated_at) "
            "VALUES ('b1', 'Коробка', '', 'B-1', 'a1', 0, 0)",
          );
          db.execute('PRAGMA user_version = 4');
        },
      ),
    );
    addTearDown(db.close);

    final anchorRows = await db.select(db.anchors).get();
    final boxRows = await db.select(db.boxes).get();
    expect(anchorRows.single.name, 'Якорь');
    expect(anchorRows.single.nfcUid, 'A-1');
    expect(boxRows.single.name, 'Коробка');
    expect(boxRows.single.nfcUid, 'B-1');
    expect(boxRows.single.anchorId, 'a1');

    await db
        .into(db.anchors)
        .insert(
          AnchorsCompanion.insert(
            id: 'a2',
            name: 'Якорь без метки',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );
    await db
        .into(db.boxes)
        .insert(
          BoxesCompanion.insert(
            id: 'b2',
            name: 'Коробка без метки',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );

    final anchors = await db.select(db.anchors).get();
    final boxes = await db.select(db.boxes).get();
    expect(anchors.where((row) => row.id == 'a2').single.nfcUid, isNull);
    expect(boxes.where((row) => row.id == 'b2').single.nfcUid, isNull);
  });
}
