import 'package:material_ui/material_ui.dart';

import '../../core/section_header.dart';
import '../../core/undo_snack_bar.dart';
import '../../data/catalog_store.dart';
import '../../data/catalog_tree.dart';
import '../../data/catalog_undo.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/models/tag.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_controller.dart';
import 'confirm.dart';
import 'entity_icons.dart';
import 'item_pictogram.dart';

/// Дерево каталога: якорь → коробки → вещи.
class CatalogTreeView extends StatelessWidget {
  const CatalogTreeView({
    super.key,
    required this.tree,
    required this.store,
    required this.controller,
    required this.expandAll,
    required this.onItemTap,
    required this.onOpenEntity,
    required this.onOpenCatalog,
    required this.depth,
  });

  final CatalogTree tree;
  final CatalogStore store;
  final CatalogController controller;

  /// При поиске раскрываем все якоря, иначе совпадения спрятаны.
  final bool expandAll;
  final ValueChanged<Item>? onItemTap;
  final ValueChanged<Entity>? onOpenEntity;
  final ValueChanged<Entity>? onOpenCatalog;
  final EntityKind depth;

  /// Заголовок сущности на всю ширину строки.
  ///
  /// Долгий тап должен срабатывать не только по тексту, но и по пустому месту
  /// и подписи — иначе на телефоне в него трудно попасть.
  Widget _entityHeader(
    BuildContext context, {
    required Entity entity,
    required String title,
    String? subtitle,
  }) {
    final ThemeData theme = Theme.of(context);
    final Widget header;
    if (entity.kind == EntityKind.anchor) {
      header = SectionHeader(
        icon: Icons.anchor_outlined,
        title: title,
        subtitle: subtitle,
      );
    } else {
      header = Row(
        children: <Widget>[
          EntityKindIcon(
            entity.kind,
            size: 24,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleMedium),
                if (subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return GestureDetector(
      key: ValueKey<String>('entity-header-${entity.id}'),
      behavior: HitTestBehavior.opaque,
      onLongPress: () => _entityMenu(context, entity),
      child: SizedBox(width: double.infinity, child: header),
    );
  }

  /// Заголовок коробки для строки каталога.
  Widget _boxTitle(BuildContext context, BoxNode box, AppLocalizations l10n) {
    final Box? boxEntity = box.box;
    if (boxEntity == null) {
      return Text(
        l10n.catalogWithoutBox,
        style: Theme.of(context).textTheme.titleMedium,
      );
    }
    return _entityHeader(
      context,
      entity: boxEntity,
      title: _boxLabel(boxEntity),
      subtitle: _boxSubtitle(boxEntity),
    );
  }

  /// Долгий тап по сущности: меню зависит от её вида.
  ///
  /// «Открыть каталог» есть только у коробки и якоря — это свойство модели
  /// (`Entity.hasCatalog`), а не проверка типа в виджете.
  Future<void> _entityMenu(BuildContext context, Entity entity) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final _EntityAction? action = await showModalBottomSheet<_EntityAction>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.article_outlined),
              title: Text(l10n.entityOpenCard),
              onTap: () => Navigator.pop(context, _EntityAction.openCard),
            ),
            if (entity.hasCatalog)
              ListTile(
                leading: const Icon(Icons.account_tree_outlined),
                title: Text(l10n.entityOpenCatalog),
                onTap: () => Navigator.pop(context, _EntityAction.openCatalog),
              ),
            ListTile(
              iconColor: Theme.of(context).colorScheme.error,
              textColor: Theme.of(context).colorScheme.error,
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.delete),
              onTap: () => Navigator.pop(context, _EntityAction.delete),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) {
      return;
    }
    switch (action) {
      case _EntityAction.openCard:
        onOpenEntity?.call(entity);
        break;
      case _EntityAction.openCatalog:
        if (onOpenCatalog != null) {
          onOpenCatalog!(entity);
        } else if (entity is Anchor) {
          controller.showAnchor(entity.id);
        } else {
          controller.showBox(entity.id);
        }
        break;
      case _EntityAction.delete:
        await _delete(context, entity);
        break;
    }
  }

  Future<void> _delete(BuildContext context, Entity entity) async {
    final bool confirmed = await confirmEntityDeletion(context, entity);
    if (!confirmed || !context.mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogUndo? undo = await store.removeEntity(entity.id);
    if (!context.mounted) {
      return;
    }
    if (controller.scope.anchorId == entity.id ||
        controller.scope.boxId == entity.id) {
      controller.showAll();
    }
    if (undo != null) {
      showUndoSnackBar(context, message: l10n.entityDeleted, onUndo: undo.undo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (depth == EntityKind.anchor) {
      return ListView.builder(
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: tree.anchors.length,
        itemBuilder: (BuildContext context, int index) {
          final Anchor? anchor = tree.anchors[index].anchor;
          if (anchor == null) {
            return const SizedBox.shrink();
          }
          return ListTile(
            title: _entityHeader(
              context,
              entity: anchor,
              title: _anchorLabel(anchor),
              subtitle: _anchorSubtitle(anchor),
            ),
          );
        },
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: tree.anchors.length,
      itemBuilder: (BuildContext context, int index) {
        final AnchorNode anchor = tree.anchors[index];
        final Anchor? anchorEntity = anchor.anchor;
        final Widget title = anchorEntity == null
            ? SectionHeader(title: l10n.catalogWithoutAnchor)
            : _entityHeader(
                context,
                entity: anchorEntity,
                title: _anchorLabel(anchorEntity),
                subtitle: _anchorSubtitle(anchorEntity),
              );
        if (anchor.boxes.isEmpty) {
          return ListTile(title: title);
        }
        return ExpansionTile(
          key: PageStorageKey<String>(
            'anchor-${anchorEntity?.id ?? 'none'}-${expandAll ? 'search' : ''}',
          ),
          initiallyExpanded: expandAll || index == 0,
          title: title,
          children: <Widget>[
            for (final BoxNode box in anchor.boxes)
              if (depth == EntityKind.box)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32),
                  title: _boxTitle(context, box, l10n),
                )
              else if (box.items.isEmpty)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32),
                  title: _boxTitle(context, box, l10n),
                )
              else
                ExpansionTile(
                  key: PageStorageKey<String>('box-${box.box?.id ?? 'none'}'),
                  initiallyExpanded: true,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 32),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: _boxTitle(context, box, l10n),
                  children: <Widget>[
                    for (final Item item in box.items)
                      _ItemTile(
                        item: item,
                        store: store,
                        onTap: onItemTap,
                        onLongPress: () => _entityMenu(context, item),
                      ),
                  ],
                ),
          ],
        );
      },
    );
  }
}

enum _EntityAction { openCard, openCatalog, delete }

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.store,
    this.onTap,
    this.onLongPress,
  });

  final Item item;
  final CatalogStore store;
  final ValueChanged<Item>? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final List<Tag> tags = store.tagsOfItem(item.id);
    final ThemeData theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 56, right: 16),
      leading: ItemPictogram(item: item),
      minLeadingWidth: 24,
      horizontalTitleGap: 8,
      title: Text(item.name, style: theme.textTheme.bodyLarge),
      subtitle: tags.isEmpty
          ? null
          : Text(
              tags.map((Tag tag) => tag.name).join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      onTap: onTap == null ? null : () => onTap!(item),
      onLongPress: onLongPress,
    );
  }
}

/// Заглушка пустого каталога или пустого результата поиска.
class CatalogEmptyState extends StatelessWidget {
  const CatalogEmptyState({
    super.key,
    required this.store,
    required this.depth,
  });

  final CatalogStore store;
  final EntityKind depth;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool catalogIsEmpty = switch (depth) {
      EntityKind.item => store.items.isEmpty,
      EntityKind.box => store.anchors.isEmpty && store.boxes.isEmpty,
      EntityKind.anchor => store.anchors.isEmpty,
    };
    final String hint = switch (depth) {
      EntityKind.item => l10n.catalogEmptyHint,
      EntityKind.box => l10n.catalogEmptyHintBox,
      EntityKind.anchor => l10n.catalogEmptyHintAnchor,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              catalogIsEmpty ? l10n.catalogEmpty : l10n.catalogNoResults,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (catalogIsEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Заголовок уровня: наименование, описание, а если их нет — NFC-код.
String _anchorLabel(Anchor anchor) =>
    anchorTitle(anchor) ?? anchor.nfcUid ?? anchor.id;

String _boxLabel(Box box) => boxTitle(box) ?? box.nfcUid ?? box.id;

/// Описание показывается второй строкой, только если есть наименование.
String? _anchorSubtitle(Anchor anchor) =>
    _subtitleOf(anchor.name, anchor.description);

String? _boxSubtitle(Box box) => _subtitleOf(box.name, box.description);

String? _subtitleOf(String name, String description) {
  final String text = description.trim();
  return name.trim().isNotEmpty && text.isNotEmpty ? text : null;
}
