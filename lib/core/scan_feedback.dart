import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../application/scan/scan_outcome.dart';

/// Смысловой тактильный сигнал, не зависящий от конкретного режима.
enum ScanSignal {
  tick,
  cold,
  warm,
  hot,
  bingo,
  success,
  error,
  activation,
  repeat,
}

/// Пауза между импульсами в составных сигналах.
const int kScanPulseGapMs = 110;

/// Пауза между импульсами «Тепло» / «Горячо».
const int kScanHeatGapMs = 300;

/// Импульс поискового вердикта «Холодно»/«Промах» и каждый импульс теплоты.
const int kScanSearchPulseMs = 200;

/// Амплитуда по умолчанию: система выбирает её сама.
const int kScanDefaultAmplitude = -1;

/// «Бинго» — один длинный импульс.
const int kScanBingoDurationMs = 800;

/// Короткое подтверждение повтора — 60% от максимума.
const int kScanRepeatAmplitude = 153;

/// Один импульс вибрации.
@immutable
class HapticPulse {
  const HapticPulse(this.durationMs, {this.gapAfterMs = 0, this.amplitude});

  /// Длительность импульса в миллисекундах.
  final int durationMs;

  /// Пауза после импульса до следующего; у последнего не используется.
  final int gapAfterMs;

  /// Амплитуда 0–255; `null` — амплитуда по умолчанию.
  final int? amplitude;
}

/// Рисунок вибрации в виде интервалов для Android.
@immutable
class HapticWaveform {
  const HapticWaveform({required this.timings, required this.amplitudes});

  /// Интервалы [пауза, вибрация, пауза, вибрация, ...] в миллисекундах.
  final List<int> timings;

  /// Амплитуды для каждого интервала: 0 — выключено, `-1` — по умолчанию.
  final List<int> amplitudes;

  /// Полная длительность рисунка в миллисекундах.
  int get durationMs =>
      timings.fold<int>(0, (int sum, int value) => sum + value);

  /// Собирает рисунок из смысловых импульсов.
  factory HapticWaveform.fromPulses(List<HapticPulse> pulses) {
    final List<int> timings = <int>[0];
    final List<int> amplitudes = <int>[0];
    for (int i = 0; i < pulses.length; i++) {
      final HapticPulse pulse = pulses[i];
      timings.add(pulse.durationMs);
      amplitudes.add(pulse.amplitude ?? kScanDefaultAmplitude);
      if (i < pulses.length - 1) {
        timings.add(pulse.gapAfterMs);
        amplitudes.add(0);
      }
    }
    return HapticWaveform(timings: timings, amplitudes: amplitudes);
  }
}

/// Словарь длительностей. Это стартовые ориентиры: их проверяют на целевом
/// телефоне.
extension ScanSignalWaveform on ScanSignal {
  HapticWaveform get waveform {
    return switch (this) {
      ScanSignal.tick => _single(30),
      ScanSignal.cold => _single(kScanSearchPulseMs),
      ScanSignal.warm => _double(
        kScanSearchPulseMs,
        kScanSearchPulseMs,
        gapMs: kScanHeatGapMs,
      ),
      ScanSignal.hot => _double(
        kScanSearchPulseMs,
        kScanSearchPulseMs,
        gapMs: kScanHeatGapMs,
      ),
      ScanSignal.bingo => _single(kScanBingoDurationMs),
      ScanSignal.success => _double(80, 80),
      ScanSignal.error => HapticWaveform.fromPulses(const <HapticPulse>[
        HapticPulse(160, gapAfterMs: kScanPulseGapMs),
        HapticPulse(30),
      ]),
      ScanSignal.activation => _double(30, 30),
      ScanSignal.repeat => _single(30, amplitude: kScanRepeatAmplitude),
    };
  }
}

HapticWaveform _single(int durationMs, {int? amplitude}) {
  return HapticWaveform.fromPulses(<HapticPulse>[
    HapticPulse(durationMs, amplitude: amplitude),
  ]);
}

HapticWaveform _double(
  int firstMs,
  int secondMs, {
  int gapMs = kScanPulseGapMs,
}) {
  return HapticWaveform.fromPulses(<HapticPulse>[
    HapticPulse(firstMs, gapAfterMs: gapMs),
    HapticPulse(secondMs),
  ]);
}

/// Низкоуровневый проигрыватель вибрации.
abstract interface class HapticDriver {
  Future<void> play(HapticWaveform waveform);
}

/// Нативный проигрыватель Android.
///
/// Длительности и паузы задаёт waveform, поэтому сигналы не зависят от
/// пресетов `HapticFeedback`.
class PlatformHapticDriver implements HapticDriver {
  const PlatformHapticDriver();

  static const MethodChannel _channel = MethodChannel('katalogizator/haptics');

  @override
  Future<void> play(HapticWaveform waveform) async {
    try {
      await _channel.invokeMethod<void>('play', <String, Object>{
        'timings': waveform.timings,
        'amplitudes': waveform.amplitudes,
      });
    } on MissingPluginException {
      // Нативный канал есть только на Android. В тестах и на других
      // платформах сигнал просто не воспроизводится.
    } on PlatformException catch (error) {
      debugPrint('Haptic feedback failed: ${error.message}');
    }
  }
}

/// Общий воспроизводитель тактильных сигналов сканирования.
class ScanFeedback {
  ScanFeedback({
    HapticDriver? driver,
    bool Function()? isEnabled,
    DateTime Function()? now,
  }) : _driver = driver ?? const PlatformHapticDriver(),
       _isEnabled = isEnabled ?? _alwaysEnabled,
       _now = now ?? DateTime.now;

  final HapticDriver _driver;
  final bool Function() _isEnabled;
  final DateTime Function() _now;
  DateTime? _primaryUntil;

  static bool _alwaysEnabled() => true;

  /// Воспроизводит сигнал, если отклик включён в настройках.
  ///
  /// Короткий «повтор» не прерывает основной сигнал: если он пришёл, пока
  /// ещё звучит «Тепло», «Горячо» или «Бинго», его пропускаем. Иначе
  /// повторный тик обрезал бы вердикт, и уровни ощущались бы одинаково.
  Future<void> play(ScanSignal signal) async {
    if (!_isEnabled()) {
      return;
    }
    final DateTime now = _now();
    final DateTime? primaryUntil = _primaryUntil;
    if (signal == ScanSignal.repeat &&
        primaryUntil != null &&
        now.isBefore(primaryUntil)) {
      return;
    }
    final HapticWaveform waveform = signal.waveform;
    if (signal != ScanSignal.repeat) {
      _primaryUntil = now.add(Duration(milliseconds: waveform.durationMs));
    }
    await _driver.play(waveform);
  }
}

/// Какой тактильный сигнал соответствует исходу скана.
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
