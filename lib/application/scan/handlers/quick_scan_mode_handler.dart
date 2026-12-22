import '../../../data/catalog_store.dart';
import '../../../data/catalog_undo.dart';
import '../../../data/models/anchor.dart';
import '../../../data/models/box.dart';
import '../../../data/models/item.dart';
import '../scan_mode.dart';
import '../scan_mode_handler.dart';
import '../scan_outcome.dart';

/// Быстрый выбор одного поля карточки отсканированной меткой.
class QuickScanModeHandler implements ScanModeHandler<QuickScanMode> {
  QuickScanModeHandler({required this.store});

  final CatalogStore store;

  @override
  ScanModeResult handle(QuickScanMode mode, String uid, DateTime now) {
    final Item? item = switch (mode.target) {
      QuickScanTarget.itemBox ||
      QuickScanTarget.itemAnchor => store.itemById(mode.targetId),
      QuickScanTarget.boxAnchor => null,
    };
    if ((mode.target == QuickScanTarget.itemBox ||
            mode.target == QuickScanTarget.itemAnchor) &&
        item == null) {
      return const ScanModeResult(stopMode: true);
    }
    if (mode.target == QuickScanTarget.boxAnchor &&
        store.boxById(mode.targetId) == null) {
      return const ScanModeResult(stopMode: true);
    }

    if (mode.target == QuickScanTarget.itemBox) {
      final Box? box = store.boxByNfcUid(uid);
      if (box == null) {
        return ScanModeResult(outcome: QuickScanMissOutcome(mode));
      }
      final CatalogUndo? undo = store.setItemBox(item!.id, box.id);
      return ScanModeResult(
        outcome: QuickScanSuccessOutcome(mode, undo: undo),
        stopMode: true,
      );
    }

    final Anchor? anchor = store.anchorByNfcUid(uid);
    if (anchor == null) {
      return ScanModeResult(outcome: QuickScanMissOutcome(mode));
    }
    final CatalogUndo? undo = mode.target == QuickScanTarget.itemAnchor
        ? store.setItemAnchor(item!.id, anchor.id)
        : store.setBoxAnchor(mode.targetId, anchor.id);
    return ScanModeResult(
      outcome: QuickScanSuccessOutcome(mode, undo: undo),
      stopMode: true,
    );
  }
}
