import '../../../data/catalog_store.dart';
import '../../../data/models/anchor.dart';
import '../../../data/models/box.dart';
import '../scan_mode.dart';
import '../scan_mode_handler.dart';
import '../scan_outcome.dart';

/// Обычный режим: известная метка открывает содержимое, незнакомая — меню.
class NormalScanModeHandler implements ScanModeHandler<NormalScanMode> {
  NormalScanModeHandler({required this.store});

  final CatalogStore store;

  @override
  ScanModeResult handle(NormalScanMode mode, String uid, DateTime now) {
    final Box? box = store.boxByNfcUid(uid);
    if (box != null) {
      return ScanModeResult(outcome: OpenContentsOutcome(box));
    }
    final Anchor? anchor = store.anchorByNfcUid(uid);
    if (anchor != null) {
      return ScanModeResult(outcome: OpenContentsOutcome(anchor));
    }
    return ScanModeResult(outcome: NewTagOutcome(uid));
  }
}
