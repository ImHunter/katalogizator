import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/scan_feedback.dart';
import '../../core/base_screen.dart';
import '../../core/settings/settings_storage.dart';
import '../../data/catalog_store.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/nfc/scan_controller.dart';
import '../../data/nfc/scan_mode.dart';
import '../../data/nfc/scan_outcome.dart';
import '../../data/photo_service.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_page.dart';
import 'catalog_view.dart';
import 'confirm.dart';
import 'entity_card.dart';
import 'entity_icons.dart';
import 'item_tags.dart';
import 'neighbors_page.dart';
import 'new_entity_sheet.dart';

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
    this.onCreated,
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

  /// Вызывается, когда черновик впервые получил имя и сущность создана.
  ///
  /// Нужен режиму привязки: новая сущность сразу привязывается к вещи.
  final ValueChanged<Entity>? onCreated;

  @override
  State<EntityPage> createState() => _EntityPageState();
}

class _EntityPageState extends State<EntityPage> {
  late final CatalogStore _store = context.read<CatalogStore>();
  late final ScanController _scan = context.read<ScanController>();
  final TextEditingController _draftName = TextEditingController();
  final List<SearchScanOutcome> _journal = <SearchScanOutcome>[];
  final ScanFeedback _feedback = const ScanFeedback();
  StreamSubscription<ScanOutcome>? _outcomes;
  String? _id;
  bool _justCreated = false;
  bool _journalOpen = false;
  bool _bindingStarted = false;

  @override
  void initState() {
    super.initState();
    _id = widget.entityId;
    _outcomes = _scan.outcomes.listen(_onOutcome);
  }

  @override
  void dispose() {
    _outcomes?.cancel();
    final ScanMode mode = _scan.mode;
    final String? id = _id;
    if (id != null &&
        ((mode is SearchScanMode && mode.itemId == id) ||
            (mode is BindingScanMode && mode.itemId == id))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan.stopMode());
    }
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
      EntityKind.item =>
        _store
            .addItem(name: name, boxId: _liveBoxId(), anchorId: _liveAnchorId())
            .id,
      EntityKind.box => _newWithTag(
        (String uid) => _store
            .addBox(name: name, nfcUid: uid, anchorId: _liveAnchorId())
            .id,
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
    final Entity? created = _store.entityById(id);
    if (created != null) {
      widget.onCreated?.call(created);
    }
  }

  void _onOutcome(ScanOutcome outcome) {
    if (!mounted) {
      return;
    }
    if (outcome is SearchScanOutcome) {
      if (!_journalOpen) {
        return;
      }
      setState(() {
        _journal.insert(0, outcome);
        if (_journal.length > 20) {
          _journal.removeRange(20, _journal.length);
        }
      });
      unawaited(_feedback.play(outcome.heat));
      return;
    }
    if (!_bindingStarted) {
      return;
    }
    if (outcome is BindingBoxOutcome) {
      _bindingStarted = false;
      _showSnack(AppLocalizations.of(context).itemBoundToBox(outcome.box.name));
    } else if (outcome is BindingAnchorAskOutcome) {
      unawaited(_askAnchorBinding(outcome.anchor));
    } else if (outcome is BindingUnknownTagOutcome) {
      unawaited(_createForBinding(outcome.uid));
    }
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _startSearch(Item item) {
    if (!_scan.startSearch(item.id)) {
      return;
    }
    setState(() {
      _journal.clear();
      _journalOpen = true;
    });
  }

  void _startBinding(Item item) {
    if (!_scan.startBinding(item.id)) {
      return;
    }
    _bindingStarted = true;
  }

  Future<void> _askAnchorBinding(Anchor anchor) async {
    if (!mounted) {
      return;
    }
    _scan.pause();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirm(
      title: l10n.bindToAnchorTitle,
      message: l10n.bindToAnchorMessage(anchor.name),
      confirm: l10n.bindToAnchorConfirm,
    );
    if (!mounted) {
      return;
    }
    if (confirmed) {
      _bindingStarted = false;
      _scan.completeBinding(anchor);
      _showSnack(AppLocalizations.of(context).itemBoundToAnchor(anchor.name));
    } else {
      _scan.resume();
    }
  }

  Future<void> _createForBinding(String uid) async {
    if (!mounted) {
      return;
    }
    // Пока открыто меню и карточка новой сущности, сканы не обрабатываем.
    _scan.pause();
    final EntityKind? kind = await showNewTagMenu(context);
    if (!mounted) {
      return;
    }
    if (kind == null) {
      _scan.resume();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          newKind: kind,
          nfcUid: uid,
          photoService: widget.photoService,
          storageMode: widget.storageMode,
          onCreated: (Entity entity) {
            _bindingStarted = false;
            _scan.completeBinding(entity);
          },
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    // Вернулись, не создав сущность, — режим привязки продолжается (FR-146).
    final ScanMode mode = _scan.mode;
    if (mode is BindingScanMode && mode.itemId == _id) {
      _scan.resume();
    }
  }

  Future<void> _handleBackDuringSearch() async {
    if (!mounted) {
      return;
    }
    final ScanMode mode = _scan.mode;
    if (mode is! SearchScanMode || mode.itemId != _id) {
      Navigator.of(context).maybePop();
      return;
    }
    _scan.pause();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirm(
      title: l10n.searchExitTitle,
      message: l10n.searchExitMessage,
      confirm: l10n.searchExitConfirm,
    );
    if (!mounted) {
      return;
    }
    if (confirmed) {
      _scan.stopMode();
      Navigator.of(context).pop();
    } else {
      _scan.resume();
    }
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
    final ScanController scan = context.watch<ScanController>();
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

    final ScanMode mode = scan.mode;
    final bool searching =
        entity != null && mode is SearchScanMode && mode.itemId == entity.id;

    return PopScope(
      canPop: !searching,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        unawaited(_handleBackDuringSearch());
      },
      child: BaseScreen(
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
                    footer: _footer(entity, store, scan, l10n),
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
  Widget _footer(
    Entity entity,
    CatalogStore store,
    ScanController scan,
    AppLocalizations l10n,
  ) {
    switch (entity.kind) {
      case EntityKind.item:
        final Item item = entity as Item;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _ItemBinding(item: item, store: store),
            const SizedBox(height: 12),
            _nfcControls(item, scan, l10n),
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

  /// Кнопки NFC-режимов карточки вещи и журнал поиска (FR-132…FR-150).
  Widget _nfcControls(Item item, ScanController scan, AppLocalizations l10n) {
    final ScanMode mode = scan.mode;
    final bool search = mode is SearchScanMode && mode.itemId == item.id;
    final bool binding = mode is BindingScanMode && mode.itemId == item.id;
    final bool ready = scan.canScan && item.name.trim().isNotEmpty;
    final Widget buttons;
    if (search) {
      buttons = FilledButton.icon(
        key: const ValueKey<String>('finish-search-button'),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
        onPressed: () => scan.stopMode(),
        icon: const Icon(Icons.stop_circle_outlined),
        label: Text(l10n.searchFinish),
      );
    } else {
      buttons = Row(
        children: <Widget>[
          Expanded(
            child: FilledButton.tonalIcon(
              key: const ValueKey<String>('item-find-button'),
              onPressed: ready && !binding && scan.canSearch(item.id)
                  ? () => _startSearch(item)
                  : null,
              icon: const Icon(Icons.search),
              label: Text(l10n.itemFind),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              key: const ValueKey<String>('item-bind-button'),
              onPressed: ready && !binding ? () => _startBinding(item) : null,
              icon: const Icon(Icons.link),
              label: Text(l10n.itemBind),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        buttons,
        if (_journal.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          for (final SearchScanOutcome entry in _journal)
            _SearchJournalRow(entry: entry, l10n: l10n),
        ],
      ],
    );
  }
}

/// Строка журнала поиска: пиктограмма, название или UID, вердикт и время.
class _SearchJournalRow extends StatelessWidget {
  const _SearchJournalRow({required this.entry, required this.l10n});

  final SearchScanOutcome entry;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final Entity? scanned = entry.scanned;
    final String name = scanned == null
        ? l10n.searchUnknownTag
        : (scanned.name.trim().isEmpty ? entry.uid : scanned.name);
    final IconData icon = scanned == null
        ? Icons.help_outline
        : entityKindIcon(scanned.kind);
    final String verdict;
    final Color color;
    switch (entry.heat) {
      case SearchHeat.bingo:
        verdict = l10n.searchBingo;
        color = Colors.green;
      case SearchHeat.hot:
        verdict = l10n.searchHot;
        color = Colors.orange;
      case SearchHeat.warm:
        verdict = l10n.searchWarm;
        color = Colors.amber;
      case SearchHeat.cold:
        verdict = l10n.searchCold;
        color = Colors.blue;
      case SearchHeat.miss:
        verdict = l10n.searchMiss;
        color = Colors.grey;
    }
    final DateTime time = entry.time;
    final String clock =
        '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:'
        '${time.second.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Text(
            verdict,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Text(clock, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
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
    final Anchor? anchor = item.anchorId == null
        ? null
        : store.anchorById(item.anchorId!);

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
    final Anchor? anchor = box.anchorId == null
        ? null
        : store.anchorById(box.anchorId!);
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
