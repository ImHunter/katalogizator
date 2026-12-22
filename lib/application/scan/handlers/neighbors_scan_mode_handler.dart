import '../../../data/catalog_store.dart';
import '../../../data/models/anchor.dart';
import '../../../data/models/box.dart';
import '../scan_mode.dart';
import '../scan_mode_handler.dart';
import '../scan_outcome.dart';

/// Определение соседей: отсканированный якорь добавляется к текущему.
class NeighborsScanModeHandler implements ScanModeHandler<NeighborsScanMode> {
  NeighborsScanModeHandler({required this.store});

  final CatalogStore store;

  @override
  ScanModeResult handle(NeighborsScanMode mode, String uid, DateTime now) {
    final Anchor? current = store.anchorById(mode.anchorId);
    if (current == null) {
      return const ScanModeResult(stopMode: true);
    }
    final Box? box = store.boxByNfcUid(uid);
    if (box != null) {
      final String? anchorOfBox = box.anchorId;
      final Anchor? target = anchorOfBox == null
          ? null
          : store.anchorById(anchorOfBox);
      if (target == null) {
        return ScanModeResult(
          outcome: NeighborsScanOutcome(
            kind: NeighborEventKind.boxWithoutAnchor,
            uid: uid,
            box: box,
          ),
        );
      }
      return ScanModeResult(
        outcome: _neighborForAnchor(current, target, uid, box),
      );
    }
    final Anchor? anchor = store.anchorByNfcUid(uid);
    if (anchor == null) {
      return ScanModeResult(
        outcome: NeighborsScanOutcome(
          kind: NeighborEventKind.unknownTag,
          uid: uid,
        ),
      );
    }
    return ScanModeResult(
      outcome: _neighborForAnchor(current, anchor, uid, null),
    );
  }

  NeighborsScanOutcome _neighborForAnchor(
    Anchor current,
    Anchor target,
    String uid,
    Box? box,
  ) {
    if (target.id == current.id) {
      return NeighborsScanOutcome(
        kind: NeighborEventKind.selfRead,
        uid: uid,
        anchor: target,
        box: box,
      );
    }
    if (current.neighborIds.contains(target.id)) {
      return NeighborsScanOutcome(
        kind: NeighborEventKind.confirmed,
        uid: uid,
        anchor: target,
        box: box,
      );
    }
    store.setNeighbors(current.id, <String>[...current.neighborIds, target.id]);
    return NeighborsScanOutcome(
      kind: NeighborEventKind.added,
      uid: uid,
      anchor: target,
      box: box,
    );
  }
}
