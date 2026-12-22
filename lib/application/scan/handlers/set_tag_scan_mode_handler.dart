import '../../../data/catalog_store.dart';
import '../../../data/catalog_undo.dart';
import '../../../data/models/entity.dart';
import '../../../data/models/nfc_entity.dart';
import '../../../data/nfc/nfc_tag_assignment.dart';
import '../scan_mode.dart';
import '../scan_mode_handler.dart';
import '../scan_outcome.dart';

/// Установка NFC-метки на якорь или коробку из карточки.
class SetTagScanModeHandler implements ScanModeHandler<SetTagScanMode> {
  SetTagScanModeHandler({required this.store});

  final CatalogStore store;

  @override
  ScanModeResult handle(SetTagScanMode mode, String uid, DateTime now) {
    final Entity? target = store.entityById(mode.entityId);
    if (target is! NfcEntity) {
      return const ScanModeResult(stopMode: true);
    }
    final NfcTagAssignmentService assignments = NfcTagAssignmentService(store);
    final NfcTagDecision decision = assignments.decide(target, uid);
    switch (decision) {
      case NfcTagFree():
        final CatalogUndo? undo = assignments.assignFree(target, uid);
        return ScanModeResult(
          outcome: SetTagSuccessOutcome(mode, uid: uid, undo: undo),
          stopMode: true,
        );
      case NfcTagOwn():
        return ScanModeResult(
          outcome: SetTagSuccessOutcome(mode, uid: uid),
          stopMode: true,
        );
      case NfcTagTransferRequired(:final NfcEntity owner):
        return ScanModeResult(
          outcome: SetTagConflictOutcome(mode, owner: owner, uid: uid),
        );
      case NfcTagWrongKind(:final NfcEntity owner):
        return ScanModeResult(
          outcome: SetTagConflictOutcome(mode, owner: owner, uid: uid),
        );
    }
  }
}
