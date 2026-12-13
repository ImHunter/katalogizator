import 'package:material_ui/material_ui.dart';

/// Тема прототипа — тот же Material 3, что у основного приложения.
ThemeData buildPrototypeTheme(Brightness brightness) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E7D32),
      brightness: brightness,
    ),
  );
}
