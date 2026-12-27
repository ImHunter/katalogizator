import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';

/// Пиктограмма вещи для списка каталога.
///
/// Верх символа показывает наличие фотографии, низ — наличие описания:
/// отсутствующая часть приглушена, присутствующая выделена фирменным цветом.
/// Рисунок зависит от темы. SVG-мастера лежат в
/// `assets/icons/items/source`, PNG собирает `tool/generate_item_icons.ps1`.
class ItemPictogram extends StatelessWidget {
  const ItemPictogram({super.key, required this.item, this.size = 24});

  final Item item;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      itemPictogramAsset(
        hasPhoto: item.photos.isNotEmpty,
        hasDescription: item.description.trim().isNotEmpty,
        brightness: Theme.of(context).brightness,
      ),
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// Имя PNG-ассета пиктограммы вещи для списка.
String itemPictogramAsset({
  required bool hasPhoto,
  required bool hasDescription,
  required Brightness brightness,
}) {
  final String content = switch ((hasPhoto, hasDescription)) {
    (false, false) => 'empty',
    (true, false) => 'photo',
    (false, true) => 'text',
    (true, true) => 'photo_text',
  };
  final String theme = brightness == Brightness.dark ? 'dark' : 'light';
  return 'assets/icons/items/item_${content}_$theme.png';
}
