import 'package:material_ui/material_ui.dart';

/// Базовый цвет бренда: из него Material 3 строит всю палитру.
const Color _seedColor = Color(0xFF2F6B4F);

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
