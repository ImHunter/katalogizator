import 'package:material_ui/material_ui.dart';

/// Палитра цветов видов тегов (ARGB).
///
/// Тёмные цвета дают светлый текст, светлые — тёмный; контраст считает
/// [tagColorForeground].
const List<int> kTagTypeColors = <int>[
  0xFF1565C0,
  0xFF2E7D32,
  0xFF00796B,
  0xFF4527A0,
  0xFF6A1B9A,
  0xFFAD1457,
  0xFFC62828,
  0xFFBF360C,
  0xFF4E342E,
  0xFF37474F,
  0xFF90CAF9,
  0xFFA5D6A7,
  0xFFFFE082,
  0xFFF48FB1,
];

/// Цвет вида тегов по умолчанию.
const int kDefaultTagTypeColor = 0xFF1565C0;

/// Фон тега (чипса) цвета вида.
Color tagColorBackground(int argb) => Color(argb);

/// Контрастный цвет текста и значков на фоне цвета вида тегов.
Color tagColorForeground(int argb) =>
    ThemeData.estimateBrightnessForColor(Color(argb)) == Brightness.dark
    ? Colors.white
    : Colors.black;

/// Фон невыбранного фильтра по тегу: полупрозрачный цвет вида на поверхности.
Color tagFilterBackground(int argb, Color surface) =>
    Color.alphaBlend(Color(argb).withAlpha(56), surface);
