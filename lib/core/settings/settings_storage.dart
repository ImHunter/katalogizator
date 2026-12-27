import 'package:material_ui/material_ui.dart';

/// Где хранить сами изображения.
enum PhotoStorageMode {
  /// Байты лежат в базе, изображение сжато до 1024 px WebP.
  database,

  /// Файл лежит на диске, в каталоге только путь.
  fileSystem,
}

/// Снимок настроек: всё, что нужно сохранить между запусками.
@immutable
class AppSettingsSnapshot {
  const AppSettingsSnapshot({
    this.locale,
    this.themeMode = ThemeMode.system,
    this.photoStorage = PhotoStorageMode.database,
    this.scanFeedback = true,
  });

  /// `null` — следовать языку системы.
  final Locale? locale;

  final ThemeMode themeMode;

  final PhotoStorageMode photoStorage;

  /// Включён ли тактильный отклик сканирования.
  final bool scanFeedback;
}

/// Базовый загрузчик настроек.
///
/// Здесь живут ключи и разбор значений. Наследники отвечают только за среду
/// хранения: `shared_preferences`, таблица в базе или память.
abstract class SettingsStorage {
  static const String localeKey = 'settings.locale';
  static const String themeKey = 'settings.theme';
  static const String photoStorageKey = 'settings.photoStorage';
  static const String scanFeedbackKey = 'settings.scanFeedback';

  /// Читает настройки из среды. Отсутствующие значения — значения по умолчанию.
  Future<AppSettingsSnapshot> load() async {
    final String? localeCode = await readRaw(localeKey);
    final String? themeName = await readRaw(themeKey);
    final String? photoName = await readRaw(photoStorageKey);
    final String? scanFeedbackValue = await readRaw(scanFeedbackKey);

    return AppSettingsSnapshot(
      locale: (localeCode == null || localeCode.isEmpty)
          ? null
          : Locale(localeCode),
      themeMode: ThemeMode.values.firstWhere(
        (ThemeMode mode) => mode.name == themeName,
        orElse: () => ThemeMode.system,
      ),
      photoStorage: PhotoStorageMode.values.firstWhere(
        (PhotoStorageMode mode) => mode.name == photoName,
        orElse: () => PhotoStorageMode.database,
      ),
      scanFeedback: scanFeedbackValue != 'false',
    );
  }

  /// Сохраняет настройки в среду.
  Future<void> save(AppSettingsSnapshot snapshot) async {
    await writeRaw(localeKey, snapshot.locale?.languageCode);
    await writeRaw(themeKey, snapshot.themeMode.name);
    await writeRaw(photoStorageKey, snapshot.photoStorage.name);
    await writeRaw(scanFeedbackKey, snapshot.scanFeedback ? 'true' : 'false');
  }

  /// Прочитать произвольное значение по ключу.
  ///
  /// Нужно хранилищам рядом с настройками, например журналу резервных копий.
  Future<String?> readValue(String key) => readRaw(key);

  /// Записать произвольное значение; `null` — удалить.
  Future<void> writeValue(String key, String? value) => writeRaw(key, value);

  /// Прочитать одно значение. Реализуют наследники.
  @protected
  Future<String?> readRaw(String key);

  /// Записать одно значение; `null` — удалить. Реализуют наследники.
  @protected
  Future<void> writeRaw(String key, String? value);
}
