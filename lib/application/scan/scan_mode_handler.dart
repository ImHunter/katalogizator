import 'scan_mode.dart';
import 'scan_outcome.dart';

/// Результат обработки скана в конкретном режиме.
class ScanModeResult {
  const ScanModeResult({this.outcome, this.stopMode = false});

  /// Что показать интерфейсу; `null` — скан обработан без результата.
  final ScanOutcome? outcome;

  /// После этого скана нужно вернуться в обычный режим.
  final bool stopMode;
}

/// Стратегия обработки одного режима сканирования.
abstract interface class ScanModeHandler<T extends ScanMode> {
  ScanModeResult handle(T mode, String uid, DateTime now);
}
