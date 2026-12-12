import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../l10n/app_localizations.dart';
import 'entity_card.dart';

/// Карточка коробки или якоря на общем базовом виджете сущности.
///
/// Вещь сюда не попадает: у неё своя карточка с привязкой и тегами.
class EntityPage extends StatelessWidget {
  const EntityPage({super.key, required this.entityId});

  final String entityId;

  void _delete(BuildContext context, Entity entity) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.read<CatalogStore>();
    try {
      store.removeEntity(entity.id);
    } on StateError {
      final String message = entity.kind == EntityKind.anchor
          ? l10n.deleteBlockedAnchor
          : l10n.deleteBlockedBox;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final Entity? entity = store.entityById(entityId);
    if (entity == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(entity.name),
        actions: <Widget>[
          IconButton(
            onPressed: () => _delete(context, entity),
            tooltip: l10n.delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          EntityCard(
            entityId: entity.id,
            footer: _Details(entity: entity, store: store),
          ),
        ],
      ),
    );
  }
}

/// Что показать под фото: у коробки — её якорь, у якоря — соседи.
class _Details extends StatelessWidget {
  const _Details({required this.entity, required this.store});

  final Entity entity;
  final CatalogStore store;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    if (entity is Box) {
      final Box box = entity as Box;
      final Anchor? anchor =
          box.anchorId == null ? null : store.anchorById(box.anchorId!);
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.anchor_outlined),
        title: Text(anchor?.name ?? l10n.entityNoAnchor),
        subtitle: anchor == null ? null : Text(anchor.nfcUid),
      );
    }

    if (entity is Anchor) {
      final Anchor anchor = entity as Anchor;
      final List<Anchor> neighbors =
          store.neighborsOf(anchor.id);
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.hub_outlined),
        title: Text(l10n.anchorNeighbors(neighbors.length)),
        subtitle: neighbors.isEmpty
            ? null
            : Text(neighbors.map((Anchor a) => a.name).join(' · ')),
      );
    }

    // Вещь сюда не открывается, но тип должен быть покрыт.
    return const SizedBox.shrink();
  }
}
