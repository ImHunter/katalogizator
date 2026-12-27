import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_languages.dart';
import 'settings/memory_settings_storage.dart';
import 'settings/settings_storage.dart';

/// Настройки, которые живут дольше одного экрана.
///
/// Значения держатся в памяти и сразу отдаются интерфейсу, а сохранение
/// уходит в [SettingsStorage]: `shared_preferences` или базу. Экран не ждёт
/// записи — смена темы не должна тормозить.
class AppSettings extends ChangeNotifier {
  AppSettings({SettingsStorage? storage})
    : _storage = storage ?? MemorySettingsStorage();

  final SettingsStorage _storage;

  Locale? _locale;
  ThemeMode _themeMode = ThemeMode.system;
  PhotoStorageMode _photoStorage = PhotoStorageMode.database;
  bool _scanFeedbackEnabled = true;

  /// Выбранный язык интерфейса. `null` — следовать языку системы.
  Locale? get locale => _locale;

  /// Выбранная тема оформления.
  ThemeMode get themeMode => _themeMode;

  /// Где хранить изображения.
  PhotoStorageMode get photoStorage => _photoStorage;

  /// Включён ли тактильный отклик сканирования.
  bool get scanFeedbackEnabled => _scanFeedbackEnabled;

  /// Текущее состояние одним снимком — для сохранения.
  AppSettingsSnapshot get snapshot => AppSettingsSnapshot(
    locale: _locale,
    themeMode: _themeMode,
    photoStorage: _photoStorage,
    scanFeedback: _scanFeedbackEnabled,
  );

  /// Читает настройки из хранилища. Вызывается до `runApp`.
  Future<void> load() async {
    final AppSettingsSnapshot snapshot = await _storage.load();
    final Locale? storedLocale = snapshot.locale;
    _locale =
        storedLocale != null &&
            isSupportedAppLanguageCode(storedLocale.languageCode)
        ? storedLocale
        : null;
    _themeMode = snapshot.themeMode;
    _photoStorage = snapshot.photoStorage;
    _scanFeedbackEnabled = snapshot.scanFeedback;
    notifyListeners();
  }

  void selectLocale(Locale? locale) {
    if (_locale == locale) {
      return;
    }
    _locale = locale;
    notifyListeners();
    _persist();
  }

  void selectThemeMode(ThemeMode mode) {
    if (_themeMode == mode) {
      return;
    }
    _themeMode = mode;
    notifyListeners();
    _persist();
  }

  void selectPhotoStorage(PhotoStorageMode mode) {
    if (_photoStorage == mode) {
      return;
    }
    _photoStorage = mode;
    notifyListeners();
    _persist();
  }

  void setScanFeedbackEnabled(bool enabled) {
    if (_scanFeedbackEnabled == enabled) {
      return;
    }
    _scanFeedbackEnabled = enabled;
    notifyListeners();
    _persist();
  }

  void _persist() {
    unawaited(_storage.save(snapshot));
  }
}
