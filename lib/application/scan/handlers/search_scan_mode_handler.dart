import '../../../data/catalog_store.dart';
import '../../../data/models/anchor.dart';
import '../../../data/models/box.dart';
import '../../../data/models/entity.dart';
import '../../../data/models/item.dart';
import '../scan_mode.dart';
import '../scan_mode_handler.dart';
import '../scan_outcome.dart';

/// Поиск «Бинго»: оценивает близость отсканированной метки к цели.
class SearchScanModeHandler implements ScanModeHandler<SearchScanMode> {
  SearchScanModeHandler({required this.store});

  final CatalogStore store;

  @override
  ScanModeResult handle(SearchScanMode mode, String uid, DateTime now) {
    final Item? item = store.itemById(mode.itemId);
    if (item == null) {
      return const ScanModeResult(stopMode: true);
    }
    final String? targetBoxId = item.boxId;
    final String? targetAnchorId = targetBoxId != null
        ? store.boxById(targetBoxId)?.anchorId
        : item.anchorId;
    final Anchor? targetAnchor = targetAnchorId == null
        ? null
        : store.anchorById(targetAnchorId);
    if (targetAnchor == null) {
      return const ScanModeResult(stopMode: true);
    }

    final Box? box = store.boxByNfcUid(uid);
    Entity? scanned;
    SearchHeat heat;
    if (box != null) {
      scanned = box;
      if (box.id == targetBoxId) {
        heat = SearchHeat.bingo;
      } else if (box.anchorId == null) {
        heat = SearchHeat.miss;
      } else {
        heat = _heatFor(targetAnchor, box.anchorId!);
      }
    } else {
      final Anchor? anchor = store.anchorByNfcUid(uid);
      if (anchor == null) {
        heat = SearchHeat.miss;
      } else {
        scanned = anchor;
        if (anchor.id == targetAnchor.id) {
          heat = targetBoxId == null ? SearchHeat.bingo : SearchHeat.hot;
        } else {
          heat = _heatFor(targetAnchor, anchor.id);
        }
      }
    }

    return ScanModeResult(
      outcome: SearchScanOutcome(
        uid: uid,
        heat: heat,
        time: now,
        scanned: scanned,
      ),
      stopMode: heat == SearchHeat.bingo,
    );
  }

  /// Оценка якоря относительно якоря цели.
  SearchHeat _heatFor(Anchor target, String anchorId) {
    if (anchorId == target.id) {
      return SearchHeat.hot;
    }
    if (target.neighborIds.contains(anchorId)) {
      return SearchHeat.warm;
    }
    return SearchHeat.cold;
  }
}
