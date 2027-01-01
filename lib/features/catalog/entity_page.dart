import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/base_screen.dart';
import '../../core/settings/settings_storage.dart';
import '../../core/undo_snack_bar.dart';
import '../../data/catalog_store.dart';
import '../../data/catalog_undo.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/item.dart';
import '../../data/models/nfc_entity.dart';
import '../../application/scan/scan_controller.dart';
import '../../application/scan/scan_mode.dart';
import '../../application/scan/scan_outcome.dart';
import '../../data/photo_service.dart';
import '../../l10n/app_localizations.dart';
import 'catalog_page.dart';
import 'catalog_view.dart';
import 'confirm.dart';
import 'entity_card.dart';
import 'item_tags.dart';
import 'neighbors_page.dart';
import 'nfc_tag_section.dart';
import 'picker_page.dart';
import 'entity_page_scan_controller.dart';
import 'entity_page_widgets.dart';
import 'search_heat_signal.dart';

/// Единый экран карточки существующей сущности: вещи, коробки или якоря.
///
/// Сверху — базовый виджет сущности, ниже — кнопки, все на виду:
/// «Каталог» (если доступен), «Сделать коробкой» (только у якоря), «Удалить».
/// Соседи якоря открываются тапом по строке в подвале карточки.
/// Меню в карточке нет. Новая сущность создаётся до открытия карточки — через
/// общий диалог названия.
class EntityPage extends StatefulWidget {
  const EntityPage({
    super.key,
    required this.entityId,
    this.photoService,
    this.storageMode = PhotoStorageMode.database,
  });

  /// Сущность для правки.
  final String entityId;

  /// Конвейер фото. `null` — добавление фото пока недоступно.
  final PhotoService? photoService;

  /// Куда сохранять новые фото.
  final PhotoStorageMode storageMode;

  @override
  State<EntityPage> createState() => _EntityPageState();
}

class _EntityPageState extends State<EntityPage>
    with SingleTickerProviderStateMixin {
  late final CatalogStore _store = context.read<CatalogStore>();
  late final ScanController _scan = context.read<ScanController>();
  late final EntityPageScanController _entityScan;
  late final AnimationController _heatController;
  late final Animation<double> _heatOpacity;
  SearchHeat? _heat;
  String get _id => widget.entityId;

  @override
  void initState() {
    super.initState();
    _heatController = AnimationController(
      vsync: this,
      duration: kSearchHeatOverlayDuration,
    )..addStatusListener(_onHeatAnimationStatus);
    _heatOpacity = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 0,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 12,
      ),
      TweenSequenceItem<double>(tween: ConstantTween<double>(1), weight: 73),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1,
          end: 0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 15,
      ),
    ]).animate(_heatController);
    _entityScan = EntityPageScanController(
      scan: _scan,
      entityId: _id,
      onChanged: () {
        if (mounted) {
          setState(() {});
        }
      },
      onSearchHeat: _showSearchHeat,
      onQuickScanSuccess: (CatalogUndo? undo) {
        if (!mounted || undo == null) {
          return;
        }
        final AppLocalizations l10n = AppLocalizations.of(context);
        showUndoSnackBar(
          context,
          message: l10n.quickScanBound,
          onUndo: undo.undo,
        );
      },
      onQuickScanMiss: (QuickScanMode mode) {
        if (!mounted) {
          return;
        }
        final AppLocalizations l10n = AppLocalizations.of(context);
        _showSnack(
          mode.target == QuickScanTarget.itemBox
              ? l10n.quickScanNeedBox
              : l10n.quickScanNeedAnchor,
        );
      },
    );
  }

  @override
  void dispose() {
    _entityScan.dispose();
    _heatController.dispose();
    final ScanMode mode = _scan.mode;
    if ((mode is SearchScanMode && mode.itemId == _id) ||
        (mode is QuickScanMode && mode.targetId == _id) ||
        (mode is SetTagScanMode && mode.entityId == _id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan.stopMode());
    }
    super.dispose();
  }

  void _onHeatAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _heat = null);
    }
  }

  void _showSearchHeat(SearchHeat heat) {
    setState(() => _heat = heat);
    _heatController.forward(from: 0);
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Якорь вещи: ручной или взятый из её коробки.
  String? _effectiveAnchorId(Item item) {
    if (item.boxId != null) {
      return _store.boxById(item.boxId!)?.anchorId;
    }
    return item.anchorId;
  }

  /// Открывает карточку связанной сущности: коробки или якоря.
  Future<void> _openEntityCard(String entityId) async {
    if (!mounted || _store.entityById(entityId) == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntityPage(
          entityId: entityId,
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
          selectedId: item.boxId,
          showSelection: true,
          onOpenBox: (Box box) => _openEntityCard(box.id),
        ),
      ),
    );
    if (!mounted || result == null || _store.itemById(item.id) == null) {
      return;
    }
    _store.setItemBox(item.id, result.cleared ? null : result.id);
    if (result.created && result.id != null) {
      await _openEntityCard(result.id!);
    }
  }

  Future<void> _pickItemAnchor(Item item) async {
    _scan.stopMode();
    final PickerResult? result = await Navigator.of(context).push<PickerResult>(
      MaterialPageRoute<PickerResult>(
        builder: (_) => AnchorPickerPage(
          disableClear: item.boxId != null,
          selectedId: _effectiveAnchorId(item),
          showSelection: true,
          onOpenAnchor: (Anchor anchor) => _openEntityCard(anchor.id),
        ),
      ),
    );
    if (!mounted || result == null || _store.itemById(item.id) == null) {
      return;
    }
    _store.setItemAnchor(item.id, result.cleared ? null : result.id);
    if (result.created && result.id != null) {
      await _openEntityCard(result.id!);
    }
  }

  Future<void> _pickBoxAnchor(Box box) async {
    _scan.stopMode();
    final PickerResult? result = await Navigator.of(context).push<PickerResult>(
      MaterialPageRoute<PickerResult>(
        builder: (_) => AnchorPickerPage(
          selectedId: box.anchorId,
          showSelection: true,
          onOpenAnchor: (Anchor anchor) => _openEntityCard(anchor.id),
        ),
      ),
    );
    if (!mounted || result == null || _store.boxById(box.id) == null) {
      return;
    }
    _store.setBoxAnchor(box.id, result.cleared ? null : result.id);
    if (result.created && result.id != null) {
      await _openEntityCard(result.id!);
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

  Future<void> _delete(Entity entity) async {
    final bool confirmed = await confirmEntityDeletion(context, entity);
    if (!confirmed || !mounted) {
      return;
    }
    final CatalogUndo? undo = await _store.removeEntity(entity.id);
    if (!mounted) {
      return;
    }
    if (undo != null) {
      final AppLocalizations l10n = AppLocalizations.of(context);
      showUndoSnackBar(context, message: l10n.entityDeleted, onUndo: undo.undo);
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
        builder: (_) => NeighborsPage(
          anchorId: entity.id,
          onOpenAnchor: (Anchor anchor) => _openEntityCard(anchor.id),
        ),
      ),
    );
  }

  void _openCatalog(Entity entity) {
    final CatalogScope scope = entity is Anchor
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
    final Entity? found = store.entityById(_id);
    if (found == null) {
      // Сущность удалили, пока карточка была открыта: уходим из неё.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).maybePop();
        }
      });
      return const Scaffold(body: SizedBox.shrink());
    }
    final Entity entity = found;

    final ScanMode mode = scan.mode;
    final bool searching = mode is SearchScanMode && mode.itemId == entity.id;

    return PopScope(
      canPop: !searching,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        unawaited(_handleBackDuringSearch());
      },
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          BaseScreen(
            nfcActive: true,
            // В шапке — вид сущности; пиктограмма вида и редактируемое
            // наименование стоят в начале самой карточки, имя не дублируется.
            title: Text(_kindLabel(l10n, entity.kind)),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                EntityCard(
                  entityId: entity.id,
                  photoService: widget.photoService,
                  storageMode: widget.storageMode,
                  tagStatus: entity is NfcEntity
                      ? NfcTagSection(entityId: entity.id)
                      : null,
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
                  label: Text(_deleteLabel(l10n, entity.kind)),
                ),
              ],
            ),
          ),
          if (_heat != null)
            Positioned.fill(
              child: IgnorePointer(
                child: FadeTransition(
                  key: const ValueKey<String>('search-heat-fade'),
                  opacity: _heatOpacity,
                  child: SearchHeatOverlay(heat: _heat!),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Подпись вида сущности для заголовка карточки.
  static String _kindLabel(AppLocalizations l10n, EntityKind kind) {
    return switch (kind) {
      EntityKind.item => l10n.entityKindItem,
      EntityKind.box => l10n.entityKindBox,
      EntityKind.anchor => l10n.entityKindAnchor,
    };
  }

  /// Подпись кнопки удаления: уточняет, что именно удаляется.
  static String _deleteLabel(AppLocalizations l10n, EntityKind kind) {
    return switch (kind) {
      EntityKind.item => l10n.entityDeleteItem,
      EntityKind.box => l10n.entityDeleteBox,
      EntityKind.anchor => l10n.entityDeleteAnchor,
    };
  }

  Widget _footer(
    Entity entity,
    CatalogStore store,
    ScanController scan,
    AppLocalizations l10n,
  ) {
    if (entity is Item) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _itemFields(entity, store, scan, l10n),
          const SizedBox(height: 12),
          _nfcControls(entity, scan, l10n),
          const SizedBox(height: 8),
          ItemTags(item: entity),
        ],
      );
    }
    if (entity is Box) {
      return _boxAnchorField(entity, store, scan, l10n);
    }
    if (entity is Anchor) {
      return EntityAnchorNeighbors(
        anchor: entity,
        store: store,
        onTap: () => _openNeighbors(entity),
      );
    }
    throw StateError('Неизвестный вид сущности ${entity.runtimeType}');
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
        EntityQuickField(
          key: const ValueKey<String>('item-box-field'),
          icon: Icons.inventory_2_outlined,
          label: l10n.itemBoxField,
          value: box == null
              ? l10n.itemNoBox
              : box.displayNameOr(box.nfcUid ?? box.id),
          nfcKey: const ValueKey<String>('item-box-scan'),
          pickKey: const ValueKey<String>('item-box-pick'),
          nfcTooltip: l10n.quickScanBoxTooltip,
          pickTooltip: l10n.pickBoxTitle,
          onNfc: nfcAvailable && !searching
              ? () => _entityScan.toggleQuickScan(boxMode)
              : null,
          onPick: searching ? null : () => _pickItemBox(item),
          nfcActive: mode == boxMode,
          onOpen: box == null || searching
              ? null
              : () => _openEntityCard(box.id),
        ),
        EntityQuickField(
          key: const ValueKey<String>('item-anchor-field'),
          icon: Icons.anchor_outlined,
          label: l10n.itemAnchorField,
          value: anchor == null
              ? l10n.entityNoAnchor
              : anchor.displayNameOr(anchor.nfcUid ?? anchor.id),
          nfcKey: const ValueKey<String>('item-anchor-scan'),
          pickKey: const ValueKey<String>('item-anchor-pick'),
          nfcTooltip: l10n.quickScanAnchorTooltip,
          pickTooltip: l10n.pickAnchorTitle,
          onNfc: nfcAvailable && !searching
              ? () => _entityScan.toggleQuickScan(anchorMode)
              : null,
          onPick: searching ? null : () => _pickItemAnchor(item),
          nfcActive: mode == anchorMode,
          onOpen: anchor == null || searching
              ? null
              : () => _openEntityCard(anchor!.id),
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
    return EntityQuickField(
      key: const ValueKey<String>('box-anchor-field'),
      icon: Icons.anchor_outlined,
      label: l10n.itemAnchorField,
      value: anchor == null
          ? l10n.entityNoAnchor
          : anchor.displayNameOr(anchor.nfcUid ?? anchor.id),
      nfcKey: const ValueKey<String>('box-anchor-scan'),
      pickKey: const ValueKey<String>('box-anchor-pick'),
      nfcTooltip: l10n.quickScanAnchorTooltip,
      pickTooltip: l10n.pickAnchorTitle,
      onNfc: scan.canScan ? () => _entityScan.toggleQuickScan(mode) : null,
      onPick: () => _pickBoxAnchor(box),
      nfcActive: scan.mode == mode,
      onOpen: anchor == null ? null : () => _openEntityCard(anchor.id),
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
            ? () => _entityScan.startSearch(item)
            : null,
        icon: const Icon(Icons.search),
        label: Text(l10n.itemFind),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        buttons,
        if (_entityScan.journal.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          for (final Object entry in _entityScan.journal)
            if (entry is SearchScanOutcome)
              EntitySearchJournalRow(entry: entry, l10n: l10n)
            else if (entry is RepeatScanOutcome)
              EntityRepeatJournalRow(entry: entry, l10n: l10n),
        ],
      ],
    );
  }
}
