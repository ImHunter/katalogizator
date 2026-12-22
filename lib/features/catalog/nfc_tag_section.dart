import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/undo_snack_bar.dart';
import '../../data/catalog_store.dart';
import '../../data/catalog_undo.dart';
import '../../data/models/box.dart';
import '../../data/models/entity.dart';
import '../../data/models/nfc_entity.dart';
import '../../data/nfc/nfc_tag_assignment.dart';
import '../../application/scan/scan_controller.dart';
import '../../application/scan/scan_outcome.dart';
import '../../l10n/app_localizations.dart';
import 'nfc_tag_controller.dart';
import 'nfc_tag_picker_page.dart';
import 'nfc_tag_status.dart';

/// Блок NFC-метки в карточке якоря или коробки.
///
/// Показывает состояние метки, запускает установку сканированием, открывает
/// выбор сохранённой метки и обрабатывает перенос/отказ.
class NfcTagSection extends StatefulWidget {
  const NfcTagSection({super.key, required this.entityId});

  final String entityId;

  @override
  State<NfcTagSection> createState() => _NfcTagSectionState();
}

class _NfcTagSectionState extends State<NfcTagSection> {
  late final CatalogStore _store = context.read<CatalogStore>();
  late final ScanController _scan = context.read<ScanController>();
  late final NfcTagController _controller = NfcTagController(
    store: _store,
    scan: _scan,
  );
  StreamSubscription<ScanOutcome>? _outcomes;

  @override
  void initState() {
    super.initState();
    _outcomes = _scan.outcomes.listen(_onOutcome);
  }

  @override
  void dispose() {
    _outcomes?.cancel();
    super.dispose();
  }

  void _onOutcome(ScanOutcome outcome) {
    if (!mounted) {
      return;
    }
    if (outcome is SetTagSuccessOutcome) {
      if (outcome.mode.entityId != widget.entityId) {
        return;
      }
      _showTagInstalled(outcome.undo);
      return;
    }
    if (outcome is SetTagConflictOutcome) {
      if (outcome.mode.entityId != widget.entityId) {
        return;
      }
      unawaited(_resolveTagConflict(outcome.uid));
    }
  }

  /// Открывает выбор сохранённой метки того же вида или «Без метки».
  Future<void> _openTagPicker(NfcEntity entity) async {
    _controller.cancelScan();
    final NfcTagPickResult? picked = await Navigator.of(context)
        .push<NfcTagPickResult>(
          MaterialPageRoute<NfcTagPickResult>(
            builder: (_) => NfcTagPickerPage(target: entity),
          ),
        );
    if (!mounted || picked == null) {
      return;
    }
    final NfcEntity? target = _controller.entityById(widget.entityId);
    if (target == null) {
      return;
    }
    if (picked.cleared) {
      final CatalogUndo? undo = _controller.remove(target);
      if (!mounted) {
        return;
      }
      if (undo != null) {
        showUndoSnackBar(
          context,
          message: AppLocalizations.of(context).nfcTagRemoved,
          onUndo: undo.undo,
        );
      }
      return;
    }
    _scan.pause();
    try {
      await _tryAssignTag(picked.uid!);
    } finally {
      _scan.resume();
    }
  }

  /// Разбирает конфликт после скана: перенос с того же вида или отказ.
  Future<void> _resolveTagConflict(String uid) async {
    if (_controller.entityById(widget.entityId) == null) {
      _controller.cancelScan();
      return;
    }
    _scan.pause();
    try {
      final bool done = await _tryAssignTag(uid);
      if (done) {
        _controller.cancelScan();
      }
    } finally {
      _scan.resume();
    }
  }

  /// Применяет правило установки метки [uid] к текущей сущности.
  ///
  /// Свободная метка ставится сразу, метка того же вида у другой сущности
  /// требует подтверждения переноса, метка другого вида отклоняется.
  Future<bool> _tryAssignTag(String uid) async {
    NfcEntity? target = _controller.entityById(widget.entityId);
    if (target == null || !mounted) {
      return false;
    }
    final NfcTagDecision decision = _controller.decide(target, uid);
    switch (decision) {
      case NfcTagFree():
        final CatalogUndo? undo = _controller.assignFree(target, uid);
        if (!mounted) {
          return false;
        }
        _showTagInstalled(undo);
        return true;
      case NfcTagOwn():
        _showSnack(AppLocalizations.of(context).nfcTagAlreadyInstalled);
        return true;
      case NfcTagWrongKind():
        _showSnack(_wrongTypeMessage(target));
        return false;
      case NfcTagTransferRequired(:final NfcEntity owner):
        final bool confirmed = await _confirmTagTransfer(target, owner, uid);
        if (!mounted || !confirmed) {
          return false;
        }
        target = _controller.entityById(widget.entityId);
        if (target == null) {
          return false;
        }
        final NfcTagDecision fresh = _controller.decide(target, uid);
        switch (fresh) {
          case NfcTagFree():
            final CatalogUndo? undo = _controller.assignFree(target, uid);
            if (!mounted) {
              return false;
            }
            _showTagInstalled(undo);
            return true;
          case NfcTagOwn():
            _showSnack(AppLocalizations.of(context).nfcTagAlreadyInstalled);
            return true;
          case NfcTagWrongKind():
            _showSnack(_wrongTypeMessage(target));
            return false;
          case NfcTagTransferRequired():
            final CatalogUndo? undo = _controller.transfer(target, uid);
            if (!mounted) {
              return false;
            }
            _showTagInstalled(undo);
            return true;
        }
    }
  }

  Future<bool> _confirmTagTransfer(
    NfcEntity target,
    NfcEntity owner,
    String uid,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String message;
    if (owner is Box) {
      message = l10n.nfcTagMoveFromBox(
        owner.displayNameOr(uid),
        target.displayNameOr(uid),
      );
    } else {
      message = l10n.nfcTagMoveFromAnchor(
        owner.displayNameOr(uid),
        target.displayNameOr(uid),
      );
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.nfcTagMoveTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(message),
            if (target.nfcUid != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(l10n.nfcTagMoveRemovesCurrent(target.nfcUid!)),
            ],
          ],
        ),
        actions: <Widget>[
          TextButton(
            key: const ValueKey<String>('nfc-tag-move-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey<String>('nfc-tag-move-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.nfcTagMoveConfirm),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  void _showTagInstalled(CatalogUndo? undo) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (undo != null) {
      showUndoSnackBar(
        context,
        message: l10n.nfcTagInstalled,
        onUndo: undo.undo,
      );
    } else {
      _showSnack(l10n.nfcTagAlreadyInstalled);
    }
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _wrongTypeMessage(NfcEntity target) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return target is Box ? l10n.nfcTagWrongTypeBox : l10n.nfcTagWrongTypeAnchor;
  }

  @override
  Widget build(BuildContext context) {
    final CatalogStore store = context.watch<CatalogStore>();
    final ScanController scan = context.watch<ScanController>();
    final Entity? found = store.entityById(widget.entityId);
    if (found is! NfcEntity) {
      return const SizedBox.shrink();
    }
    final bool scanning = _controller.isScanning(widget.entityId);
    return NfcTagStatus(
      nfcUid: found.nfcUid,
      canSet: scan.canScan,
      scanning: scanning,
      onSet: scan.canScan
          ? () {
              _controller.startScan(widget.entityId);
            }
          : null,
      onCancel: _controller.cancelScan,
      onTap: () => _openTagPicker(found),
    );
  }
}
