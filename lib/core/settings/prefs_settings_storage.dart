import 'package:shared_preferences/shared_preferences.dart';

import 'settings_storage.dart';

/// Настройки в `shared_preferences`.
///
/// Кэш экземпляра ленивый: `SharedPreferences.getInstance()` вызывается
/// один раз, дальше чтение идёт из памяти плагина.
class PrefsSettingsStorage extends SettingsStorage {
  PrefsSettingsStorage([this._preferences]);

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async =>
      _preferences ??= await SharedPreferences.getInstance();

  @override
  Future<String?> readRaw(String key) async => (await _prefs()).getString(key);

  @override
  Future<void> writeRaw(String key, String? value) async {
    final SharedPreferences prefs = await _prefs();
    if (value == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  }
}
