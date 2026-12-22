import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/tag_colors.dart';
import '../models/entity.dart' show EntityKind;

part 'app_database.g.dart';

/// Якоря.
class Anchors extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Соседство якорей. Симметрию держит хранилище, в базе просто пары.
class AnchorNeighbors extends Table {
  TextColumn get anchorId =>
      text().references(Anchors, #id, onDelete: KeyAction.cascade)();
  TextColumn get neighborId =>
      text().references(Anchors, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{anchorId, neighborId};
}

/// Коробки. Якорь необязателен: коробка без якоря допустима.
class Boxes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get anchorId =>
      text().nullable().references(Anchors, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Реестр NFC-меток: один код принадлежит только одной сущности.
///
/// Владелец задаётся видом ([ownerKind]) и идентификатором ([ownerId]);
/// внешнего ключа нет, потому что владелец бывает якорем или коробкой.
class NfcTags extends Table {
  TextColumn get uid => text()();
  IntColumn get ownerKind => integer()();
  TextColumn get ownerId => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{uid};

  @override
  List<Set<Column>> get uniqueKeys => <Set<Column>>[
    <Column>{ownerKind, ownerId},
  ];
}

/// Вещи. Привязка — коробка или якорь, взаимоисключающе.
class Items extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get boxId =>
      text().nullable().references(Boxes, #id, onDelete: KeyAction.setNull)();
  TextColumn get anchorId =>
      text().nullable().references(Anchors, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Фотографии любой сущности: вид владельца плюс его идентификатор.
///
/// Полиморфная связь, поэтому внешнего ключа на владельца нет — целостность
/// держит хранилище.
class Photos extends Table {
  TextColumn get id => text()();
  IntColumn get ownerKind => integer()();
  TextColumn get ownerId => text()();
  IntColumn get position => integer()();
  TextColumn get caption => text().withDefault(const Constant(''))();
  TextColumn get path => text().nullable()();
  IntColumn get origin => integer().withDefault(const Constant(0))();
  TextColumn get sourcePath => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get modifiedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Байты изображения. Отдельная таблица, чтобы список фото не тянул мегабайты.
class PhotoBlobs extends Table {
  TextColumn get photoId =>
      text().references(Photos, #id, onDelete: KeyAction.cascade)();
  BlobColumn get bytes => blob()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{photoId};
}

/// Виды тегов.
class TagTypes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  IntColumn get color => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Теги внутри вида.
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get tagTypeId =>
      text().references(TagTypes, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Теги вещи. Не больше одного тега каждого вида держит хранилище.
class ItemTags extends Table {
  TextColumn get itemId =>
      text().references(Items, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{itemId, tagId};
}

/// Настройки в базе — для `DbSettingsStorage`.
class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

@DriftDatabase(
  tables: <Type>[
    Anchors,
    AnchorNeighbors,
    Boxes,
    NfcTags,
    Items,
    Photos,
    PhotoBlobs,
    TagTypes,
    Tags,
    ItemTags,
    AppSettingsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'katalogizator'));

  /// База по явному пути — например, на съёмной карте памяти.
  AppDatabase.atPath(String path)
    : super(
        driftDatabase(
          name: 'katalogizator',
          native: DriftNativeOptions(databasePath: () async => path),
        ),
      );

  /// База в памяти — для тестов.
  AppDatabase.forTesting(super.executor);

  /// Переписывает пути фото из старой папки данных в новую после переноса.
  Future<void> rewritePhotoPaths(String oldPrefix, String newPrefix) async {
    await customStatement(
      'UPDATE photos SET path = ? || substr(path, ?) '
      'WHERE substr(path, 1, ?) = ?',
      <Object?>[newPrefix, oldPrefix.length + 1, oldPrefix.length, oldPrefix],
    );
  }

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        // v2: путь к фото стал необязательным. SQLite не умеет менять
        // NOT NULL на месте, поэтому таблица пересоздаётся.
        await customStatement('ALTER TABLE photos RENAME TO photos_v1');
        await customStatement('''
              CREATE TABLE photos (
                id TEXT NOT NULL PRIMARY KEY,
                owner_kind INTEGER NOT NULL,
                owner_id TEXT NOT NULL,
                position INTEGER NOT NULL,
                caption TEXT NOT NULL DEFAULT '',
                path TEXT NULL
              )
            ''');
        await customStatement(
          'INSERT INTO photos (id, owner_kind, owner_id, position, caption, path) '
          'SELECT id, owner_kind, owner_id, position, caption, path FROM photos_v1',
        );
        await customStatement('DROP TABLE photos_v1');
      }
      if (from < 3) {
        // v3: происхождение, исходный путь и даты; байты — отдельной таблицей.
        await customStatement(
          'ALTER TABLE photos ADD COLUMN origin INTEGER NOT NULL DEFAULT 0',
        );
        await customStatement(
          'ALTER TABLE photos ADD COLUMN source_path TEXT NULL',
        );
        await customStatement(
          'ALTER TABLE photos ADD COLUMN created_at INTEGER NULL',
        );
        await customStatement(
          'ALTER TABLE photos ADD COLUMN modified_at INTEGER NULL',
        );
        await customStatement('''
              CREATE TABLE photo_blobs (
                photo_id TEXT NOT NULL PRIMARY KEY
                  REFERENCES photos(id) ON DELETE CASCADE,
                bytes BLOB NOT NULL
              )
            ''');
      }
      if (from < 4) {
        // v4: у вида тегов появился цвет.
        await customStatement(
          'ALTER TABLE tag_types ADD COLUMN color INTEGER NOT NULL '
          'DEFAULT $kDefaultTagTypeColor',
        );
      }
      if (from < 6) {
        // v6: NFC-метки вынесены в отдельный реестр с общим уникальным кодом
        // для якорей и коробок. Старые колонки nfc_uid переносятся в реестр,
        // затем таблицы пересоздаются без них. При редком дубле между
        // якорем и коробкой приоритет у якоря — так же, как в repairIntegrity.
        await m.createTable(nfcTags);
        await customStatement(
          'INSERT OR IGNORE INTO nfc_tags (uid, owner_kind, owner_id) '
          'SELECT nfc_uid, ${EntityKind.anchor.index}, id FROM anchors '
          "WHERE nfc_uid IS NOT NULL AND trim(nfc_uid) <> ''",
        );
        await customStatement(
          'INSERT OR IGNORE INTO nfc_tags (uid, owner_kind, owner_id) '
          'SELECT nfc_uid, ${EntityKind.box.index}, id FROM boxes '
          "WHERE nfc_uid IS NOT NULL AND trim(nfc_uid) <> ''",
        );
        await m.alterTable(TableMigration(anchors));
        await m.alterTable(TableMigration(boxes));
      }
    },
  );
}
