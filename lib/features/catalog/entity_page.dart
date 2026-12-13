import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/settings/settings_storage.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/photo_service.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_page.dart';
import 'catalog_view.dart';
import 'confirm.dart';
import 'entity_card.dart';
import 'entity_icons.dart';
import 'item_tags.dart';
import 'neighbors_page.dart';

/// Единый экран карточки сущности: вещи, коробки или якоря.
///
/// Сверху — базовый виджет сущности, ниже — кнопки, все на виду:
/// «Каталог» (если доступен), «Сделать коробкой» (только у якоря), «Удалить».
/// Меню в карточке нет.
class EntityPage extends StatefulWidget {
  const EntityPage({
    super.key,
    this.entityId,
    this.preset = const CatalogPreset(),
    this.newKind = EntityKind.item,
    this.nfcUid,
    this.photoService,
    this.storageMode = PhotoStorageMode.database,
  });

  /// Сущность для правки. `null` — заводим новую.
  final String? entityId;

  /// Что подставить новой вещи: якорь и коробку из режима виджета.
  final CatalogPreset preset;

  /// Вид новой сущности. Якорь и коробка заводятся только сканом метки,
  /// поэтому для них обязателен [nfcUid].
  final EntityKind newKind;

  /// NFC-код незнакомой метки, с которой начали новую сущность.
  final String? nfcUid;

  /// Конвейер фото. `null` — добавление фото пока недоступно.
  final PhotoService? photoService;

  /// Куда сохранять новые фото.
  final PhotoStorageMode storageMode;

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
    final String? id = switch (widget.newKind) {
      EntityKind.item => _store
          .addItem(
            name: name,
            boxId: _liveBoxId(),
            anchorId: _liveAnchorId(),
          )
          .id,
      EntityKind.box => _newWithTag(
          (String uid) => _store.addBox(
            name: name,
            nfcUid: uid,
            anchorId: _liveAnchorId(),
          ).id,
        ),
      EntityKind.anchor => _newWithTag(
          (String uid) => _store.addAnchor(name: name, nfcUid: uid).id,
        ),
    };
    if (id == null) {
      return;
    }
    setState(() {
      _id = id;
      _justCreated = true;
    });
  }

  /// Предустановка могла устареть: коробку или якорь успели удалить.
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

  /// Пользователь стёр название только что созданной вещи — вещи не должно быть.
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

  /// Якорь и коробка без NFC-кода не создаются: код приходит со скана.
  String? _newWithTag(String Function(String uid) create) {
    final String? uid = widget.nfcUid?.trim();
    if (uid == null || uid.isEmpty) {
      return null;
    }
    return create(uid);
  }

  String _newTitle(AppLocalizations l10n) {
    return switch (widget.newKind) {
      EntityKind.item => l10n.itemNewTitle,
      EntityKind.box => l10n.newBoxTitle,
      EntityKind.anchor => l10n.newAnchorTitle,
    };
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

  Future<void> _makeBox(Entity entity) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirm(
      title: l10n.entityToBoxTitle,
      message: l10n.entityToBoxMessage,
      confirm: l10n.entityToBox,
    );
    if (!confirmed || !mounted) {
      return;
    }
    _store.convertAnchorToBox(entity.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.entityToBoxDone)));
  }

  Future<void> _makeAnchor(Entity entity) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirm(
      title: l10n.entityToAnchorTitle,
      message: l10n.entityToAnchorMessage,
      confirm: l10n.entityToAnchor,
    );
    if (!confirmed || !mounted) {
      return;
    }
    _store.convertBoxToAnchor(entity.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.entityToAnchorDone)));
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirm,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _openNeighbors(Entity entity) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NeighborsPage(anchorId: entity.id),
      ),
    );
  }

  void _openCatalog(Entity entity) {
    final CatalogScope scope = entity.kind == EntityKind.anchor
        ? CatalogScope.anchor(entity.id)
        : CatalogScope.box(entity.id);
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => CatalogPage(initialScope: scope)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final Entity? entity = _id == null ? null : store.entityById(_id!);
    if (_id != null && entity == null) {
      // Сущность удалили, пока карточка была открыта: уходим из неё.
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
              entityKindIcon(entity?.kind ?? widget.newKind),
              key: const ValueKey<String>('entity-kind-icon'),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(entity?.name ?? _newTitle(l10n))),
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
                  storageMode: widget.storageMode,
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
                if (entity.canHaveNeighbors) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _openNeighbors(entity),
                    icon: const Icon(Icons.hub_outlined),
                    label: Text(l10n.entityNeighbors),
                  ),
                  const SizedBox(height: 8),
                ],
                if (entity.canBecomeBox) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _makeBox(entity),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: Text(l10n.entityToBox),
                  ),
                  const SizedBox(height: 8),
                ],
                if (entity.canBecomeAnchor) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _makeAnchor(entity),
                    icon: const Icon(Icons.anchor_outlined),
                    label: Text(l10n.entityToAnchor),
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

  /// Подвал карточки зависит от вида сущности: полноту проверяет компилятор.
  Widget _footer(Entity entity, CatalogStore store) {
    switch (entity.kind) {
      case EntityKind.item:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _ItemBinding(item: entity as Item, store: store),
            const SizedBox(height: 8),
            ItemTags(item: entity),
          ],
        );
      case EntityKind.box:
        return _BoxAnchor(box: entity as Box, store: store);
      case EntityKind.anchor:
        return _AnchorNeighbors(anchor: entity as Anchor, store: store);
    }
  }
}

/// Вещь: коробка, якорь или «Без коробки».
class _ItemBinding extends StatelessWidget {
  const _ItemBinding({required this.item, required this.store});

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

/// Коробка: её якорь или «Без якоря».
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

/// Якорь: сколько у него соседей и какие.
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
