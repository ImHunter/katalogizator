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
import 'picker_page.dart';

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

  /// Вид новой сущности. У якоря и коробки [nfcUid] необязателен: он приходит
  /// со скана, когда сущность заводят по метке, а по «+» её создают без метки.
  final EntityKind newKind;

  /// NFC-код незнакомой метки; `null` — новая сущность без метки.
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
  late final ScanController _scan = context.read<ScanController>();
  final TextEditingController _draftName = TextEditingController();
  final List<SearchScanOutcome> _journal = <SearchScanOutcome>[];
  final ScanFeedback _feedback = const ScanFeedback();
  StreamSubscription<ScanOutcome>? _outcomes;
  String? _id;
  bool _justCreated = false;
  bool _journalOpen = false;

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
            (mode is QuickScanMode && mode.targetId == id))) {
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
    final String id = switch (widget.newKind) {
      EntityKind.item =>
        _store
            .addItem(name: name, boxId: _liveBoxId(), anchorId: _liveAnchorId())
            .id,
      EntityKind.box =>
        _store
            .addBox(
              name: name,
              nfcUid: widget.nfcUid,
              anchorId: _liveAnchorId(),
            )
            .id,
      EntityKind.anchor =>
        _store.addAnchor(name: name, nfcUid: widget.nfcUid).id,
    };
    setState(() {
      _id = id;
      _justCreated = true;
    });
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
    if (outcome is QuickScanMissOutcome) {
      final ScanMode mode = _scan.mode;
      if (mode is QuickScanMode && mode == outcome.mode) {
        final AppLocalizations l10n = AppLocalizations.of(context);
        _showSnack(
          outcome.mode.target == QuickScanTarget.itemBox
              ? l10n.quickScanNeedBox
              : l10n.quickScanNeedAnchor,
        );
      }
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

  void _toggleQuickScan(QuickScanMode mode) {
    if (_scan.mode == mode) {
      _scan.stopMode();
      return;
    }
    _scan.startQuickScan(mode);
  }

  /// Якорь вещи: ручной или взятый из её коробки.
  String? _effectiveAnchorId(Item item) {
    if (item.boxId != null) {
      return _store.boxById(item.boxId!)?.anchorId;
    }
    return item.anchorId;
  }

  /// Открывает карточку коробки из меню выборщика коробки.
  Future<void> _openBoxCard(Box box) async {
    if (!mounted || _store.boxById(box.id) == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: box.id,
          photoService: widget.photoService,
          storageMode: widget.storageMode,
        ),
      ),
    );
  }

  /// Открывает карточку якоря из меню выборщика якоря.
  Future<void> _openAnchorCard(Anchor anchor) async {
    if (!mounted || _store.anchorById(anchor.id) == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: anchor.id,
          photoService: widget.photoService,
          storageMode: widget.storageMode,
        ),
      ),
    );
  }

  Future<void> _pickItemBox(Item item) async {
    _scan.stopMode();
    final PickerResult? result = await Navigator.of(context).push<PickerResult>(
      MaterialPageRoute<PickerResult>(
        builder: (_) => BoxPickerPage(
          anchorId: _effectiveAnchorId(item),
          onOpenBox: _openBoxCard,
        ),
      ),
    );
    if (!mounted || result == null || _store.itemById(item.id) == null) {
      return;
    }
    _store.setItemBox(item.id, result.cleared ? null : result.id);
  }

  Future<void> _pickItemAnchor(Item item) async {
    _scan.stopMode();
    final PickerResult? result = await Navigator.of(context).push<PickerResult>(
      MaterialPageRoute<PickerResult>(
        builder: (_) => AnchorPickerPage(
          disableClear: item.boxId != null,
          onOpenAnchor: _openAnchorCard,
        ),
      ),
    );
    if (!mounted || result == null || _store.itemById(item.id) == null) {
      return;
    }
    _store.setItemAnchor(item.id, result.cleared ? null : result.id);
  }

  Future<void> _pickBoxAnchor(Box box) async {
    _scan.stopMode();
    final PickerResult? result = await Navigator.of(context).push<PickerResult>(
      MaterialPageRoute<PickerResult>(
        builder: (_) => AnchorPickerPage(onOpenAnchor: _openAnchorCard),
      ),
    );
    if (!mounted || result == null || _store.boxById(box.id) == null) {
      return;
    }
    _store.setBoxAnchor(box.id, result.cleared ? null : result.id);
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
        nfcActive: entity != null,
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
          textCapitalization: TextCapitalization.sentences,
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
            _itemFields(item, store, scan, l10n),
            const SizedBox(height: 12),
            _nfcControls(item, scan, l10n),
            const SizedBox(height: 8),
            ItemTags(item: entity),
          ],
        );
      case EntityKind.box:
        return _boxAnchorField(entity as Box, store, scan, l10n);
      case EntityKind.anchor:
        return _AnchorNeighbors(anchor: entity as Anchor, store: store);
    }
  }

  /// Строки «Коробка» и «Якорь» с быстрыми действиями (FR-143…FR-145).
  Widget _itemFields(
    Item item,
    CatalogStore store,
    ScanController scan,
    AppLocalizations l10n,
  ) {
    final Box? box = item.boxId == null ? null : store.boxById(item.boxId!);
    final Anchor? anchor;
    if (item.anchorId != null) {
      anchor = store.anchorById(item.anchorId!);
    } else if (box?.anchorId != null) {
      anchor = store.anchorById(box!.anchorId!);
    } else {
      anchor = null;
    }
    final ScanMode mode = scan.mode;
    final bool searching = mode is SearchScanMode && mode.itemId == item.id;
    final bool nfcAvailable = scan.canScan;
    final QuickScanMode boxMode = QuickScanMode(
      QuickScanTarget.itemBox,
      item.id,
    );
    final QuickScanMode anchorMode = QuickScanMode(
      QuickScanTarget.itemAnchor,
      item.id,
    );

    return Column(
      children: <Widget>[
        _QuickField(
          icon: Icons.inventory_2_outlined,
          label: l10n.itemBoxField,
          value: box == null
              ? l10n.itemNoBox
              : _entityLabel(box.name, box.nfcUid, box.id),
          nfcKey: const ValueKey<String>('item-box-scan'),
          pickKey: const ValueKey<String>('item-box-pick'),
          nfcTooltip: l10n.quickScanBoxTooltip,
          pickTooltip: l10n.pickBoxTitle,
          onNfc: nfcAvailable && !searching
              ? () => _toggleQuickScan(boxMode)
              : null,
          onPick: searching ? null : () => _pickItemBox(item),
          nfcActive: mode == boxMode,
        ),
        _QuickField(
          icon: Icons.anchor_outlined,
          label: l10n.itemAnchorField,
          value: anchor == null
              ? l10n.entityNoAnchor
              : _entityLabel(anchor.name, anchor.nfcUid, anchor.id),
          nfcKey: const ValueKey<String>('item-anchor-scan'),
          pickKey: const ValueKey<String>('item-anchor-pick'),
          nfcTooltip: l10n.quickScanAnchorTooltip,
          pickTooltip: l10n.pickAnchorTitle,
          onNfc: nfcAvailable && !searching
              ? () => _toggleQuickScan(anchorMode)
              : null,
          onPick: searching ? null : () => _pickItemAnchor(item),
          nfcActive: mode == anchorMode,
        ),
      ],
    );
  }

  /// Строка «Якорь» карточки коробки с быстрыми действиями (FR-143, FR-145).
  Widget _boxAnchorField(
    Box box,
    CatalogStore store,
    ScanController scan,
    AppLocalizations l10n,
  ) {
    final Anchor? anchor = box.anchorId == null
        ? null
        : store.anchorById(box.anchorId!);
    final QuickScanMode mode = QuickScanMode(QuickScanTarget.boxAnchor, box.id);
    return _QuickField(
      icon: Icons.anchor_outlined,
      label: l10n.itemAnchorField,
      value: anchor == null
          ? l10n.entityNoAnchor
          : _entityLabel(anchor.name, anchor.nfcUid, anchor.id),
      nfcKey: const ValueKey<String>('box-anchor-scan'),
      pickKey: const ValueKey<String>('box-anchor-pick'),
      nfcTooltip: l10n.quickScanAnchorTooltip,
      pickTooltip: l10n.pickAnchorTitle,
      onNfc: scan.canScan ? () => _toggleQuickScan(mode) : null,
      onPick: () => _pickBoxAnchor(box),
      nfcActive: scan.mode == mode,
    );
  }

  /// Кнопки NFC-режимов карточки вещи и журнал поиска (FR-132…FR-150).
  Widget _nfcControls(Item item, ScanController scan, AppLocalizations l10n) {
    final ScanMode mode = scan.mode;
    final bool search = mode is SearchScanMode && mode.itemId == item.id;
    final bool quickScan = mode is QuickScanMode && mode.targetId == item.id;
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
      buttons = FilledButton.tonalIcon(
        key: const ValueKey<String>('item-find-button'),
        onPressed: ready && !quickScan && scan.canSearch(item.id)
            ? () => _startSearch(item)
            : null,
        icon: const Icon(Icons.search),
        label: Text(l10n.itemFind),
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

/// Строка поля карточки: подпись, значение и быстрые действия NFC и выбора.
class _QuickField extends StatelessWidget {
  const _QuickField({
    required this.icon,
    required this.label,
    required this.value,
    required this.nfcKey,
    required this.pickKey,
    required this.nfcTooltip,
    required this.pickTooltip,
    required this.onNfc,
    required this.onPick,
    this.nfcActive = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Key nfcKey;
  final Key pickKey;
  final String nfcTooltip;
  final String pickTooltip;
  final VoidCallback? onNfc;
  final VoidCallback? onPick;
  final bool nfcActive;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(value),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            key: nfcKey,
            tooltip: nfcTooltip,
            onPressed: onNfc,
            icon: Icon(Icons.nfc, color: nfcActive ? colors.primary : null),
          ),
          IconButton(
            key: pickKey,
            tooltip: pickTooltip,
            onPressed: onPick,
            icon: const Icon(Icons.search),
          ),
        ],
      ),
    );
  }
}

String _entityLabel(String name, String? nfcUid, String id) {
  final String trimmed = name.trim();
  if (trimmed.isNotEmpty) {
    return trimmed;
  }
  return nfcUid ?? id;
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
