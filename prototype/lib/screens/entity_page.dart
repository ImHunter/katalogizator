import 'package:material_ui/material_ui.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/features/catalog/confirm.dart';
import 'package:katalogizator/features/catalog/entity_card.dart';
import 'package:katalogizator/features/catalog/entity_icons.dart';
import 'package:katalogizator/features/catalog/item_tags.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../l10n/proto_localizations.dart';
import 'catalog_screen.dart';

/// Карточка сущности в прототипе.
///
/// Живые действия: каталог, фото, теги, удаление. Переходы, которых в прототипе
/// нет (NFC, соседи, превращения), показывают toast «Выполнили действие …».
class EntityPage extends StatefulWidget {
  const EntityPage({
    super.key,
    this.entityId,
    this.preset = const CatalogPreset(),
    this.photoService,
  });

  final String? entityId;
  final CatalogPreset preset;
  final PhotoService? photoService;

  @override
  State<EntityPage> createState() => _EntityPageState();
}

class _EntityPageState extends State<EntityPage> {
  late final CatalogStore _store = context.read<CatalogStore>();
  final TextEditingController _draftName = TextEditingController();
  String? _id;
  bool _justCreated = false;

  @override
  void initState() {
    super.initState();
    _id = widget.entityId;
  }

  @override
  void dispose() {
    _draftName.dispose();
    super.dispose();
  }

  void _createOnFirstLetter(String value) {
    if (_id != null) {
      return;
    }
    final String name = value.trim();
    if (name.isEmpty) {
      return;
    }
    final Item item = _store.addItem(
      name: name,
      boxId: _liveBoxId(),
      anchorId: _liveAnchorId(),
    );
    setState(() {
      _id = item.id;
      _justCreated = true;
    });
  }

  String? _liveBoxId() {
    final String? boxId = widget.preset.boxId;
    return boxId != null && _store.boxById(boxId) != null ? boxId : null;
  }

  String? _liveAnchorId() {
    final String? anchorId = widget.preset.anchorId;
    return anchorId != null && _store.anchorById(anchorId) != null
        ? anchorId
        : null;
  }

  void _onNameEmptied() {
    final String? id = _id;
    if (!_justCreated || id == null) {
      return;
    }
    _store.removeEntity(id);
    setState(() {
      _id = null;
      _justCreated = false;
      _draftName.clear();
    });
  }

  Future<void> _delete(Entity entity) async {
    final bool confirmed = await confirmEntityDeletion(context, entity);
    if (!confirmed || !mounted) {
      return;
    }
    _store.removeEntity(entity.id);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
  }

  void _stub(String action) {
    final ProtoLocalizations proto = ProtoLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(proto.stubDone(action))),
    );
  }

  void _openCatalog(Entity entity) {
    final CatalogScope scope = entity.kind == EntityKind.anchor
        ? CatalogScope.anchor(entity.id)
        : CatalogScope.box(entity.id);
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(
          photoService: widget.photoService!,
          initialScope: scope,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ProtoLocalizations proto = ProtoLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final Entity? entity = _id == null ? null : store.entityById(_id!);
    if (_id != null && entity == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).maybePop();
        }
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(
              entityKindIcon(entity?.kind ?? EntityKind.item),
              key: const ValueKey<String>('entity-kind-icon'),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(entity?.name ?? l10n.itemNewTitle)),
          ],
        ),
      ),
      body: entity == null
          ? _draft(context, l10n)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                EntityCard(
                  entityId: entity.id,
                  autoEditName: _justCreated,
                  onEmptyName: _onNameEmptied,
                  photoService: widget.photoService,
                  storageMode: PhotoStorageMode.database,
                  footer: _footer(entity, store),
                ),
                const SizedBox(height: 24),
                if (entity.hasCatalog) ...<Widget>[
                  FilledButton.tonalIcon(
                    onPressed: () => _openCatalog(entity),
                    icon: const Icon(Icons.account_tree_outlined),
                    label: Text(l10n.entityOpenCatalog),
                  ),
                  const SizedBox(height: 8),
                ],
                if (entity.kind == EntityKind.item) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _stub(proto.stubFind),
                    icon: const Icon(Icons.search),
                    label: Text(proto.stubFind),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _stub(proto.stubBind),
                    icon: const Icon(Icons.nfc),
                    label: Text(proto.stubBind),
                  ),
                  const SizedBox(height: 8),
                ],
                if (entity.canHaveNeighbors) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _stub(proto.stubNeighbors),
                    icon: const Icon(Icons.hub_outlined),
                    label: Text(proto.stubNeighbors),
                  ),
                  const SizedBox(height: 8),
                ],
                if (entity.canBecomeBox) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _stub(proto.stubToBox),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: Text(proto.stubToBox),
                  ),
                  const SizedBox(height: 8),
                ],
                if (entity.canBecomeAnchor) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _stub(proto.stubToAnchor),
                    icon: const Icon(Icons.anchor_outlined),
                    label: Text(proto.stubToAnchor),
                  ),
                  const SizedBox(height: 8),
                ],
                FilledButton.icon(
                  onPressed: () => _delete(entity),
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.delete),
                ),
              ],
            ),
    );
  }

  Widget _draft(BuildContext context, AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        TextField(
          controller: _draftName,
          autofocus: true,
          onChanged: _createOnFirstLetter,
          decoration: InputDecoration(
            labelText: l10n.nameLabel,
            border: const OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _footer(Entity entity, CatalogStore store) {
    switch (entity.kind) {
      case EntityKind.item:
        final Item item = entity as Item;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _BindingTile(item: item, store: store),
            const SizedBox(height: 8),
            ItemTags(item: item),
          ],
        );
      case EntityKind.box:
        return _BoxAnchor(box: entity as Box, store: store);
      case EntityKind.anchor:
        return _AnchorNeighbors(anchor: entity as Anchor, store: store);
    }
  }
}

class _BindingTile extends StatelessWidget {
  const _BindingTile({required this.item, required this.store});

  final Item item;
  final CatalogStore store;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Box? box = item.boxId == null ? null : store.boxById(item.boxId!);
    final Anchor? anchor =
        item.anchorId == null ? null : store.anchorById(item.anchorId!);

    final String title;
    final String? subtitle;
    final IconData icon;
    if (box != null) {
      title = box.name;
      subtitle = box.nfcUid;
      icon = Icons.inventory_2_outlined;
    } else if (anchor != null) {
      title = anchor.name;
      subtitle = anchor.nfcUid;
      icon = Icons.anchor_outlined;
    } else {
      title = l10n.itemNoBox;
      subtitle = null;
      icon = Icons.link_off;
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
    );
  }
}

class _BoxAnchor extends StatelessWidget {
  const _BoxAnchor({required this.box, required this.store});

  final Box box;
  final CatalogStore store;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Anchor? anchor =
        box.anchorId == null ? null : store.anchorById(box.anchorId!);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.anchor_outlined),
      title: Text(anchor?.name ?? l10n.entityNoAnchor),
      subtitle: anchor == null ? null : Text(anchor.nfcUid),
    );
  }
}

class _AnchorNeighbors extends StatelessWidget {
  const _AnchorNeighbors({required this.anchor, required this.store});

  final Anchor anchor;
  final CatalogStore store;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<Anchor> neighbors = store.neighborsOf(anchor.id);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.hub_outlined),
      title: Text(l10n.anchorNeighbors(neighbors.length)),
      subtitle: neighbors.isEmpty
          ? null
          : Text(neighbors.map((Anchor a) => a.name).join(' · ')),
    );
  }
}
