import 'settings_storage.dart';

/// Настройки в памяти — для тестов и запуска без хранилища.
class MemorySettingsStorage extends SettingsStorage {
  MemorySettingsStorage([Map<String, String>? initial])
      : values = <String, String>{...?initial};

  final Map<String, String> values;

  @override
  Future<String?> readRaw(String key) async => values[key];

  @override
  Future<void> writeRaw(String key, String? value) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}
