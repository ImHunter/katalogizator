import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/core/settings/prefs_settings_storage.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';

void main() {
  group('настройки в памяти', () {
    test('снимок сохраняется и читается обратно', () async {
      final SettingsStorage storage = MemorySettingsStorage();

      await storage.save(
        const AppSettingsSnapshot(
          locale: Locale('ru'),
          themeMode: ThemeMode.dark,
          photoStorage: PhotoStorageMode.fileSystem,
          scanFeedback: false,
        ),
      );
      final AppSettingsSnapshot loaded = await storage.load();

      expect(loaded.locale, const Locale('ru'));
      expect(loaded.themeMode, ThemeMode.dark);
      expect(loaded.photoStorage, PhotoStorageMode.fileSystem);
      expect(loaded.scanFeedback, isFalse);
    });

    test('пустое хранилище даёт значения по умолчанию', () async {
      final AppSettingsSnapshot loaded = await MemorySettingsStorage().load();

      expect(loaded.locale, isNull);
      expect(loaded.themeMode, ThemeMode.system);
      expect(loaded.photoStorage, PhotoStorageMode.database);
      expect(loaded.scanFeedback, isTrue);
    });

    test('неизвестные значения не ломают загрузку', () async {
      final SettingsStorage storage = MemorySettingsStorage(<String, String>{
        SettingsStorage.themeKey: 'несуществующая',
        SettingsStorage.photoStorageKey: 'что-то',
      });

      final AppSettingsSnapshot loaded = await storage.load();

      expect(loaded.themeMode, ThemeMode.system);
      expect(loaded.photoStorage, PhotoStorageMode.database);
    });
  });

  group('настройки в shared_preferences', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('сохраняет и читает обратно', () async {
      final SettingsStorage storage = PrefsSettingsStorage();

      await storage.save(
        const AppSettingsSnapshot(
          locale: Locale('en'),
          themeMode: ThemeMode.light,
        ),
      );
      final AppSettingsSnapshot loaded = await storage.load();

      expect(loaded.locale, const Locale('en'));
      expect(loaded.themeMode, ThemeMode.light);
    });

    test('язык сбрасывается удалением значения', () async {
      final SettingsStorage storage = PrefsSettingsStorage();
      await storage.save(const AppSettingsSnapshot(locale: Locale('ru')));

      await storage.save(const AppSettingsSnapshot());

      expect((await storage.load()).locale, isNull);
    });
  });

  group('AppSettings', () {
    test('загружает сохранённое и пишет изменения', () async {
      final MemorySettingsStorage storage = MemorySettingsStorage(
        <String, String>{
          SettingsStorage.themeKey: 'dark',
          SettingsStorage.photoStorageKey: 'fileSystem',
          SettingsStorage.scanFeedbackKey: 'false',
        },
      );
      final AppSettings settings = AppSettings(storage: storage);

      await settings.load();

      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.photoStorage, PhotoStorageMode.fileSystem);
      expect(settings.scanFeedbackEnabled, isFalse);

      settings.selectLocale(const Locale('ru'));
      settings.selectThemeMode(ThemeMode.light);
      settings.setScanFeedbackEnabled(true);
      await Future<void>.delayed(Duration.zero);

      expect(storage.values[SettingsStorage.localeKey], 'ru');
      expect(storage.values[SettingsStorage.themeKey], 'light');
      expect(storage.values[SettingsStorage.scanFeedbackKey], 'true');
    });

    test('неизвестный сохранённый язык сбрасывается на системный', () async {
      final MemorySettingsStorage storage = MemorySettingsStorage(
        <String, String>{SettingsStorage.localeKey: 'it'},
      );
      final AppSettings settings = AppSettings(storage: storage);

      await settings.load();

      expect(settings.locale, isNull);
    });
  });
}
