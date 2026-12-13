import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Якоря.
class Anchors extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get nfcUid => text().unique()();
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
  TextColumn get nfcUid => text().unique()();
  TextColumn get anchorId =>
      text().nullable().references(Anchors, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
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
  TextColumn get path => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Виды тегов.
class TagTypes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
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
    Items,
    Photos,
    TagTypes,
    Tags,
    ItemTags,
    AppSettingsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'katalogizator'));

  /// База в памяти — для тестов.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
