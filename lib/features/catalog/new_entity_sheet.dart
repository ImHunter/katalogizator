import 'package:material_ui/material_ui.dart';

import '../../data/models/entity.dart';
import '../../l10n/app_localizations.dart';

/// Меню для незнакомой NFC-метки: кем она окажется.
///
/// Возвращает вид новой сущности или `null`, если выбрали «Пропустить».
/// Карточку новой сущности открывает вызывающий — он же знает NFC-код.
Future<EntityKind?> showNewTagMenu(BuildContext context) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  return showModalBottomSheet<EntityKind>(
    context: context,
    builder: (BuildContext context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: Text(l10n.tagIsBox),
            onTap: () => Navigator.pop(context, EntityKind.box),
          ),
          ListTile(
            leading: const Icon(Icons.anchor_outlined),
            title: Text(l10n.tagIsAnchor),
            onTap: () => Navigator.pop(context, EntityKind.anchor),
          ),
          ListTile(
            leading: const Icon(Icons.close),
            title: Text(l10n.tagSkip),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    ),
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
