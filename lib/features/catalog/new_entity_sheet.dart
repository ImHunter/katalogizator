import 'package:material_ui/material_ui.dart';

import '../../data/models/entity.dart';
import '../../l10n/app_localizations.dart';

/// Меню для незнакомой NFC-метки: кем она окажется.
///
/// Заголовок объясняет, что просканирована именно неизвестная метка, а не
/// открылась карточка. Возвращает вид новой сущности или `null`, если выбрали
/// «Пропустить». Карточку новой сущности открывает вызывающий — он же знает
/// NFC-код.
Future<EntityKind?> showNewTagMenu(
  BuildContext context, {
  required String uid,
}) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  return showModalBottomSheet<EntityKind>(
    context: context,
    builder: (BuildContext context) {
      final TextTheme textTheme = Theme.of(context).textTheme;
      final ColorScheme colors = Theme.of(context).colorScheme;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.help_outline, color: colors.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(l10n.tagUnknownTitle, style: textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          l10n.tagUnknownHint,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.nfcTagValue(uid),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(l10n.entityKindBox),
              subtitle: Text(l10n.tagKindBoxSubtitle),
              onTap: () => Navigator.pop(context, EntityKind.box),
            ),
            ListTile(
              leading: const Icon(Icons.anchor_outlined),
              title: Text(l10n.entityKindAnchor),
              subtitle: Text(l10n.tagKindAnchorSubtitle),
              onTap: () => Navigator.pop(context, EntityKind.anchor),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(l10n.tagSkip),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      );
    },
  );
}

/// Меню незнакомой метки в режиме определения соседей (FR-180).
///
/// Возвращает `true`, если якорь с этой меткой нужно создать и сразу добавить
/// соседом; `false` — пропустить.
Future<bool> showNeighborUnknownTagMenu(BuildContext context) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final bool? result = await showModalBottomSheet<bool>(
    context: context,
    builder: (BuildContext context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.anchor_outlined),
            title: Text(l10n.neighborsCreateAnchor),
            onTap: () => Navigator.pop(context, true),
          ),
          ListTile(
            leading: const Icon(Icons.close),
            title: Text(l10n.tagSkip),
            onTap: () => Navigator.pop(context, false),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}
