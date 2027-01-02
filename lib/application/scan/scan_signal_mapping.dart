import '../../core/scan_feedback.dart';
import 'scan_outcome.dart';

/// Какой тактильный сигнал соответствует исходу скана.
///
/// Связка прикладных исходов с общим словарём сигналов живёт в прикладном
/// слое: `core/scan_feedback.dart` не должен зависеть от `application`.
ScanSignal signalForOutcome(ScanOutcome outcome) {
  return switch (outcome) {
    OpenContentsOutcome() || NewTagOutcome() => ScanSignal.tick,
    RepeatScanOutcome() => ScanSignal.repeat,
    SearchScanOutcome(:final heat) => switch (heat) {
      SearchHeat.bingo => ScanSignal.bingo,
      SearchHeat.hot => ScanSignal.hot,
      SearchHeat.warm => ScanSignal.warm,
      SearchHeat.cold => ScanSignal.cold,
      SearchHeat.miss => ScanSignal.cold,
    },
    NeighborsScanOutcome(:final kind) => switch (kind) {
      NeighborEventKind.confirmed ||
      NeighborEventKind.selfRead => ScanSignal.tick,
      NeighborEventKind.added => ScanSignal.success,
      NeighborEventKind.boxWithoutAnchor ||
      NeighborEventKind.unknownTag => ScanSignal.error,
    },
    QuickScanSuccessOutcome() => ScanSignal.success,
    QuickScanMissOutcome() => ScanSignal.error,
    SetTagSuccessOutcome() => ScanSignal.success,
    SetTagConflictOutcome() => ScanSignal.error,
  };
}
