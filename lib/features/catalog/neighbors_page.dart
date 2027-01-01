import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_store.dart';
import '../../core/base_screen.dart';
import '../../data/models/anchor.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../application/scan/scan_controller.dart';
import '../../application/scan/scan_mode.dart';
import '../../application/scan/scan_outcome.dart';
import '../../l10n/app_localizations.dart';
import 'new_entity_flow.dart';
import 'new_entity_sheet.dart';
import 'picker_page.dart';

/// Экран соседей якоря: список и режим определения соседей сканированием.
///
/// Статусы «?» живут только в этом сеансе: при каждом входе на экран все
/// соседи снова не пересканированы (FR-135…FR-142).
class NeighborsPage extends StatefulWidget {
  const NeighborsPage({super.key, required this.anchorId, this.onOpenAnchor});

  final String anchorId;

  /// Открыть карточку якоря из меню выборщика соседей; `null` — меню
  /// недоступно.
  final Future<void> Function(Anchor anchor)? onOpenAnchor;

  @override
  State<NeighborsPage> createState() => _NeighborsPageState();
}

class _NeighborsPageState extends State<NeighborsPage> {
  late final CatalogStore _store = context.read<CatalogStore>();
  late final ScanController _scan = context.read<ScanController>();
  StreamSubscription<ScanOutcome>? _outcomes;
  final Set<String> _confirmed = <String>{};
  final Set<String> _added = <String>{};
  final List<Object> _log = <Object>[];

  bool get _active {
    final ScanMode mode = _scan.mode;
    return mode is NeighborsScanMode && mode.anchorId == widget.anchorId;
  }

  @override
  void initState() {
    super.initState();
    _outcomes = _scan.outcomes.listen(_onOutcome);
  }

  @override
  void dispose() {
    _outcomes?.cancel();
    if (_active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan.stopMode());
    }
    super.dispose();
  }

  void _onOutcome(ScanOutcome outcome) {
    if (!_active || !mounted) {
      return;
    }
    if (outcome is RepeatScanOutcome) {
      setState(() {
        _log.insert(0, outcome);
      });
      return;
    }
    if (outcome is! NeighborsScanOutcome) {
      return;
    }
    if (outcome.kind == NeighborEventKind.unknownTag) {
      unawaited(_handleUnknownTag(outcome));
      return;
    }
    _applyOutcome(outcome);
  }

  /// Применяет исход скана к списку, статусам и логу.
  void _applyOutcome(NeighborsScanOutcome outcome) {
    if (!mounted) {
      return;
    }
    setState(() {
      final Anchor? anchor = outcome.anchor;
      if (anchor != null) {
        switch (outcome.kind) {
          case NeighborEventKind.confirmed:
            _confirmed.add(anchor.id);
            _added.remove(anchor.id);
          case NeighborEventKind.added:
            _added.add(anchor.id);
            _confirmed.remove(anchor.id);
          case NeighborEventKind.boxWithoutAnchor:
          case NeighborEventKind.unknownTag:
          case NeighborEventKind.selfRead:
            break;
        }
      }
      _log.insert(0, outcome);
    });
  }

  /// Незнакомая метка в режиме соседей: создать якорь и добавить соседом
  /// или пропустить (FR-180).
  Future<void> _handleUnknownTag(NeighborsScanOutcome outcome) async {
    _scan.pause();
    Anchor? created;
    try {
      final bool create = await showNeighborUnknownTagMenu(context);
      if (create && mounted) {
        final Entity? entity = await createEntityWithDialog(
          context,
          kind: EntityKind.anchor,
          nfcUid: outcome.uid,
        );
        if (entity is Anchor) {
          created = entity;
        }
      }
    } finally {
      _scan.resume();
    }
    if (!mounted) {
      return;
    }
    if (created == null) {
      _applyOutcome(outcome);
      return;
    }
    final Anchor? current = _store.anchorById(widget.anchorId);
    if (current == null) {
      _applyOutcome(outcome);
      return;
    }
    if (!current.neighborIds.contains(created.id)) {
      _store.setNeighbors(current.id, <String>[
        ...current.neighborIds,
        created.id,
      ]);
    }
    _applyOutcome(
      NeighborsScanOutcome(
        kind: NeighborEventKind.added,
        uid: outcome.uid,
        anchor: created,
      ),
    );
  }

  /// Ручное переключение отметки соседа (FR-179).
  void _toggleStatus(Anchor neighbor) {
    setState(() {
      if (_added.remove(neighbor.id)) {
        _confirmed.add(neighbor.id);
        return;
      }
      if (_confirmed.remove(neighbor.id)) {
        return;
      }
      _confirmed.add(neighbor.id);
    });
  }

  void _start() {
    if (!_scan.startNeighbors(widget.anchorId)) {
      return;
    }
    setState(() {
      _confirmed.clear();
      _added.clear();
      _log.clear();
    });
  }

  Future<void> _handleBack() async {
    if (!mounted) {
      return;
    }
    _scan.pause();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirmDialog(
      title: l10n.neighborsStopTitle,
      confirm: l10n.neighborsStopConfirm,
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

  Future<bool> _confirmDialog({
    required String title,
    String? message,
    required String confirm,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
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

  Future<void> _deleteNeighbor(Anchor neighbor) async {
    _scan.pause();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool confirmed = await _confirmDialog(
      title: l10n.neighborsDeleteTitle,
      message: l10n.neighborsDeleteMessage(neighbor.name),
      confirm: l10n.neighborsDeleteConfirm,
    );
    if (!mounted) {
      return;
    }
    _scan.resume();
    if (!confirmed) {
      return;
    }
    final Anchor? anchor = _store.anchorById(widget.anchorId);
    if (anchor == null) {
      return;
    }
    _store.setNeighbors(
      anchor.id,
      anchor.neighborIds
          .where((String id) => id != neighbor.id)
          .toList(growable: false),
    );
    setState(() {
      _confirmed.remove(neighbor.id);
      _added.remove(neighbor.id);
    });
  }

  /// Добавляет соседа выбором из списка якорей (FR-175).
  ///
  /// Так можно связать и якорь без NFC-метки. Соседство записывается сразу и
  /// симметрично; в лог сканов выбор не попадает.
  Future<void> _addNeighbor() async {
    final Anchor? anchor = _store.anchorById(widget.anchorId);
    if (anchor == null) {
      return;
    }
    _scan.pause();
    final PickerResult? result = await Navigator.of(context).push<PickerResult>(
      MaterialPageRoute<PickerResult>(
        builder: (_) => AnchorPickerPage(
          showClear: false,
          excludeIds: <String>{anchor.id, ...anchor.neighborIds},
          onOpenAnchor: widget.onOpenAnchor,
          forAnchorName: anchor.name,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    _scan.resume();
    final String? selectedId = result?.id;
    if (selectedId == null) {
      return;
    }
    final Anchor? current = _store.anchorById(widget.anchorId);
    if (current == null ||
        current.neighborIds.contains(selectedId) ||
        _store.anchorById(selectedId) == null) {
      return;
    }
    _store.setNeighbors(current.id, <String>[
      ...current.neighborIds,
      selectedId,
    ]);
    setState(() {
      _added.add(selectedId);
      _confirmed.remove(selectedId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CatalogStore store = context.watch<CatalogStore>();
    final ScanController scan = context.watch<ScanController>();
    final Anchor? anchor = store.anchorById(widget.anchorId);
    final List<Anchor> neighbors = anchor == null
        ? const <Anchor>[]
        : store.neighborsOf(widget.anchorId);
    final ScanMode mode = scan.mode;
    final bool active =
        mode is NeighborsScanMode && mode.anchorId == widget.anchorId;

    return PopScope(
      canPop: !active,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        unawaited(_handleBack());
      },
      child: BaseScreen(
        nfcActive: active,
        title: Text(l10n.entityNeighbors),
        body: Column(
          children: <Widget>[
            Expanded(
              child: neighbors.isEmpty
                  ? Center(child: Text(l10n.neighborsEmpty))
                  : ListView.builder(
                      itemCount: neighbors.length,
                      itemBuilder: (BuildContext context, int index) {
                        final Anchor neighbor = neighbors[index];
                        final IconData status = _added.contains(neighbor.id)
                            ? Icons.add
                            : _confirmed.contains(neighbor.id)
                            ? Icons.check
                            : Icons.help_outline;
                        return ListTile(
                          leading: const Icon(Icons.hub_outlined),
                          title: Text(neighbor.name),
                          subtitle: neighbor.nfcUid == null
                              ? null
                              : Text(neighbor.nfcUid!),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: l10n.neighborsToggleStatus,
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _toggleStatus(neighbor),
                                icon: Icon(
                                  status,
                                  key: ValueKey<String>(
                                    'neighbor-status-${neighbor.id}',
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: l10n.delete,
                                onPressed: () =>
                                    unawaited(_deleteNeighbor(neighbor)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (_log.isNotEmpty) _NeighborsLog(entries: _log, l10n: l10n),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>('neighbors-add-button'),
                      onPressed: () => unawaited(_addNeighbor()),
                      icon: const Icon(Icons.group_add_outlined),
                      label: Text(l10n.neighborsAdd),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: active
                        ? FilledButton.icon(
                            key: const ValueKey<String>(
                              'neighbors-finish-button',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => scan.stopMode(),
                            icon: const Icon(Icons.stop_circle_outlined),
                            label: Text(l10n.neighborsFinish),
                          )
                        : FilledButton.icon(
                            key: const ValueKey<String>(
                              'neighbors-start-button',
                            ),
                            onPressed: scan.canScan ? _start : null,
                            icon: const Icon(Icons.nfc),
                            label: Text(l10n.neighborsStart),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Лог определения соседей (FR-140).
class _NeighborsLog extends StatelessWidget {
  const _NeighborsLog({required this.entries, required this.l10n});

  final List<Object> entries;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 180),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: entries.length,
        itemBuilder: (BuildContext context, int index) {
          final Object entry = entries[index];
          final IconData icon;
          final String text;
          if (entry is RepeatScanOutcome) {
            icon = Icons.replay;
            text =
                '${l10n.scanRepeat}: '
                '${entry.scanned?.displayNameOr(entry.uid) ?? entry.uid}';
          } else if (entry is NeighborsScanOutcome) {
            icon = entry.box != null
                ? Icons.inventory_2_outlined
                : (entry.anchor != null
                      ? Icons.anchor_outlined
                      : Icons.help_outline);
            text = _text(entry);
          } else {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: <Widget>[
                Icon(icon, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(text)),
              ],
            ),
          );
        },
      ),
    );
  }

  String _text(NeighborsScanOutcome entry) {
    final Anchor? anchor = entry.anchor;
    final Box? box = entry.box;
    switch (entry.kind) {
      case NeighborEventKind.confirmed:
        if (box != null && anchor != null) {
          return l10n.neighborsLogBoxConfirmed(box.name, anchor.name);
        }
        return l10n.neighborsLogAnchorConfirmed(anchor?.name ?? entry.uid);
      case NeighborEventKind.added:
        if (box != null && anchor != null) {
          return l10n.neighborsLogBoxAdded(box.name, anchor.name);
        }
        return l10n.neighborsLogAnchorAdded(anchor?.name ?? entry.uid);
      case NeighborEventKind.boxWithoutAnchor:
        return l10n.neighborsLogBoxWithoutAnchor(box?.name ?? entry.uid);
      case NeighborEventKind.unknownTag:
        return l10n.neighborsLogUnknown;
      case NeighborEventKind.selfRead:
        if (box != null && anchor != null) {
          return l10n.neighborsLogSelfBox(box.name, anchor.name);
        }
        return l10n.neighborsLogSelfAnchor(anchor?.name ?? entry.uid);
    }
  }
}
