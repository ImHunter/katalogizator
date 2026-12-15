import 'package:material_ui/material_ui.dart';

/// Базовый цвет бренда: из него Material 3 строит всю палитру.
const Color _seedColor = Color(0xFF2F6B4F);

/// Цвет индикатора NFC, когда сканирование активно.
const Color kNfcActiveColor = Color(0xFF43A047);

/// Цвет индикатора NFC, когда сканирование на паузе.
const Color kNfcPausedColor = Color(0xFFFBC02D);

/// Цвет индикатора NFC, когда NFC недоступен.
const Color kNfcUnavailableColor = Color(0xFFE53935);

/// Собирает тему для светлого или тёмного режима.
ThemeData buildTheme(Brightness brightness) {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: _seedColor,
    brightness: brightness,
  );

  return ThemeData(
    colorScheme: scheme,
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
}
