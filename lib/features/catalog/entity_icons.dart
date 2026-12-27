import 'package:material_ui/material_ui.dart';

import '../../data/models/entity.dart';

/// Иконка вида сущности: по ней сразу видно, что за карточка открыта.
///
/// Для вещи используется собственная контурная пиктограмма из ассетов,
/// для коробки и якоря — Material-иконки.
class EntityKindIcon extends StatelessWidget {
  const EntityKindIcon(this.kind, {super.key, this.size, this.color});

  final EntityKind kind;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (kind == EntityKind.item) {
      final String theme = Theme.of(context).brightness == Brightness.dark
          ? 'dark'
          : 'light';
      return Image.asset(
        'assets/icons/items/item_outline_$theme.png',
        width: size ?? 24,
        height: size ?? 24,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
      );
    }
    return Icon(_kindIconData(kind), size: size, color: color);
  }
}

/// Material-иконки видов, у которых нет собственной пиктограммы.
IconData _kindIconData(EntityKind kind) {
  return switch (kind) {
    EntityKind.item => Icons.toys_outlined,
    EntityKind.box => Icons.inventory_2_outlined,
    EntityKind.anchor => Icons.anchor_outlined,
  };
}
