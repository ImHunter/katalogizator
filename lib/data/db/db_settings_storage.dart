import '../../core/settings/settings_storage.dart';
import 'app_database.dart';

/// Настройки в таблице `app_settings` той же базы, что и каталог.
class DbSettingsStorage extends SettingsStorage {
  DbSettingsStorage(this._db);

  final AppDatabase _db;

  @override
  Future<String?> readRaw(String key) async {
    final AppSettingsTableData? row = await (_db.select(_db.appSettingsTable)
          ..where((AppSettingsTable t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> writeRaw(String key, String? value) async {
    if (value == null) {
      await (_db.delete(_db.appSettingsTable)
            ..where((AppSettingsTable t) => t.key.equals(key)))
          .go();
      return;
    }
    await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
          AppSettingsTableCompanion.insert(key: key, value: value),
        );
  }
}
