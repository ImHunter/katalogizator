import 'package:material_ui/material_ui.dart';

import '../../data/models/entity.dart';
import 'entity_icons.dart';

/// Шапка экрана сущности: пиктограмма вида, наименование и подзаголовок.
///
/// Одна на всех: карточка сущности, её содержимое и каталог в её области.
/// Наименование и подзаголовок занимают по одной строке; слишком длинные
/// обрезаются многоточием. В карточке полное наименование остаётся в поле
/// редактирования.
class EntityHeaderTitle extends StatelessWidget {
  const EntityHeaderTitle({
    super.key,
    required this.kind,
    required this.name,
    this.subtitle,
    this.iconKey,
    this.nameKey,
    this.subtitleKey,
  });

  final EntityKind kind;
  final String name;
  final String? subtitle;
  final Key? iconKey;
  final Key? nameKey;
  final Key? subtitleKey;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? subtitle = this.subtitle;
    return Row(
      children: <Widget>[
        EntityKindIcon(kind, key: iconKey),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                name,
                key: nameKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  key: subtitleKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
