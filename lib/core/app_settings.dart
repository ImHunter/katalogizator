import 'package:material_ui/material_ui.dart';

/// Настройки, которые живут дольше одного экрана.
///
/// Хранятся в памяти. Когда понадобится помнить выбор между запусками,
/// достаточно добавить сохранение в `shared_preferences` в сеттеры.
class AppSettings extends ChangeNotifier {
  Locale? _locale;
  ThemeMode _themeMode = ThemeMode.system;

  /// Выбранный язык интерфейса. `null` — следовать языку системы.
  Locale? get locale => _locale;

  /// Выбранная тема оформления.
  ThemeMode get themeMode => _themeMode;

  void selectLocale(Locale? locale) {
    if (_locale == locale) {
      return;
    }
    _locale = locale;
    notifyListeners();
  }

  void selectThemeMode(ThemeMode mode) {
    if (_themeMode == mode) {
      return;
    }
    _themeMode = mode;
    notifyListeners();
  }
}
