import 'package:material_ui/material_ui.dart';

import '../../data/models/entity.dart';

/// Иконка вида сущности: по ней сразу видно, что за карточка открыта.
IconData entityKindIcon(EntityKind kind) {
  return switch (kind) {
    EntityKind.item => Icons.toys_outlined,
    EntityKind.box => Icons.inventory_2_outlined,
    EntityKind.anchor => Icons.anchor_outlined,
  };
}
