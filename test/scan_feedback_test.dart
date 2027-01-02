import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/application/scan/scan_signal_mapping.dart';
import 'package:katalogizator/core/scan_feedback.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/application/scan/scan_mode.dart';
import 'package:katalogizator/application/scan/scan_outcome.dart';

class _FakeDriver implements HapticDriver {
  final List<HapticWaveform> waveforms = <HapticWaveform>[];

  @override
  Future<void> play(HapticWaveform waveform) async {
    waveforms.add(waveform);
  }
}

void main() {
  group('рисунки сигналов', () {
    test('холодно, тепло/горячо и бинго различаются рисунком', () {
      expect(kScanHeatGapMs, 300);
      expect(kScanSearchPulseMs, 200);
      expect(kScanBingoDurationMs, 800);
      expect(ScanSignal.tick.waveform.timings, <int>[0, 30]);
      expect(ScanSignal.cold.waveform.timings, <int>[0, 200]);
      expect(ScanSignal.warm.waveform.timings, <int>[0, 200, 300, 200]);
      expect(ScanSignal.hot.waveform.timings, ScanSignal.warm.waveform.timings);
      expect(ScanSignal.bingo.waveform.timings, <int>[0, 800]);
      expect(ScanSignal.tick.waveform.amplitudes, <int>[
        0,
        kScanDefaultAmplitude,
      ]);
    });

    test('длительность рисунка учитывает паузы', () {
      expect(ScanSignal.tick.waveform.durationMs, 30);
      expect(ScanSignal.cold.waveform.durationMs, 200);
      expect(ScanSignal.warm.waveform.durationMs, 700);
      expect(ScanSignal.hot.waveform.durationMs, 700);
      expect(ScanSignal.bingo.waveform.durationMs, 800);
      expect(ScanSignal.success.waveform.durationMs, 270);
    });

    test('успех — два равных импульса', () {
      final HapticWaveform waveform = ScanSignal.success.waveform;
      expect(waveform.timings, <int>[0, 80, kScanPulseGapMs, 80]);
      expect(waveform.amplitudes, <int>[
        0,
        kScanDefaultAmplitude,
        0,
        kScanDefaultAmplitude,
      ]);
    });

    test('ошибка — длинный, затем короткий', () {
      expect(ScanSignal.error.waveform.timings, <int>[
        0,
        160,
        kScanPulseGapMs,
        30,
      ]);
    });

    test('активация — два коротких', () {
      expect(ScanSignal.activation.waveform.timings, <int>[
        0,
        30,
        kScanPulseGapMs,
        30,
      ]);
    });

    test('повтор — короткий тик с пониженной амплитудой', () {
      expect(ScanSignal.repeat.waveform.timings, <int>[0, 30]);
      expect(ScanSignal.repeat.waveform.amplitudes, <int>[
        0,
        kScanRepeatAmplitude,
      ]);
    });
  });

  group('сигнал по исходу скана', () {
    final DateTime time = DateTime(2026, 12, 18, 15);

    test('обычный режим и повтор', () {
      expect(signalForOutcome(NewTagOutcome('UNKNOWN')), ScanSignal.tick);
      expect(
        signalForOutcome(RepeatScanOutcome(uid: 'UNKNOWN', time: time)),
        ScanSignal.repeat,
      );
    });

    test('поиск', () {
      final Map<SearchHeat, ScanSignal> expected = <SearchHeat, ScanSignal>{
        SearchHeat.bingo: ScanSignal.bingo,
        SearchHeat.hot: ScanSignal.hot,
        SearchHeat.warm: ScanSignal.warm,
        SearchHeat.cold: ScanSignal.cold,
        SearchHeat.miss: ScanSignal.cold,
      };
      for (final MapEntry<SearchHeat, ScanSignal> pair in expected.entries) {
        final SearchScanOutcome outcome = SearchScanOutcome(
          uid: 'TAG',
          heat: pair.key,
          time: time,
        );
        expect(signalForOutcome(outcome), pair.value, reason: '${pair.key}');
      }
    });

    test('соседи', () {
      final Map<NeighborEventKind, ScanSignal> expected =
          <NeighborEventKind, ScanSignal>{
            NeighborEventKind.confirmed: ScanSignal.tick,
            NeighborEventKind.selfRead: ScanSignal.tick,
            NeighborEventKind.added: ScanSignal.success,
            NeighborEventKind.unknownTag: ScanSignal.error,
            NeighborEventKind.boxWithoutAnchor: ScanSignal.error,
          };
      for (final MapEntry<NeighborEventKind, ScanSignal> pair
          in expected.entries) {
        final NeighborsScanOutcome outcome = NeighborsScanOutcome(
          kind: pair.key,
          uid: 'TAG',
        );
        expect(signalForOutcome(outcome), pair.value, reason: '${pair.key}');
      }
    });

    test('быстрый выбор', () {
      const QuickScanMode mode = QuickScanMode(QuickScanTarget.itemBox, 'item');
      expect(
        signalForOutcome(const QuickScanSuccessOutcome(mode)),
        ScanSignal.success,
      );
      expect(
        signalForOutcome(const QuickScanMissOutcome(mode)),
        ScanSignal.error,
      );
    });

    test('установка метки', () {
      const SetTagScanMode mode = SetTagScanMode('anchor-1');
      expect(
        signalForOutcome(SetTagSuccessOutcome(mode, uid: 'TAG')),
        ScanSignal.success,
      );
      final DateTime now = DateTime(2026, 12, 21);
      final Anchor owner = Anchor(
        id: 'anchor-2',
        name: 'Owner',
        createdAt: now,
        updatedAt: now,
        nfcUid: 'TAG',
      );
      expect(
        signalForOutcome(SetTagConflictOutcome(mode, owner: owner, uid: 'TAG')),
        ScanSignal.error,
      );
    });
  });

  test('ScanFeedback учитывает настройку отклика', () async {
    final _FakeDriver driver = _FakeDriver();
    bool enabled = false;
    final ScanFeedback feedback = ScanFeedback(
      driver: driver,
      isEnabled: () => enabled,
    );

    await feedback.play(ScanSignal.success);
    expect(driver.waveforms, isEmpty);

    enabled = true;
    await feedback.play(ScanSignal.success);
    expect(driver.waveforms, hasLength(1));
    expect(driver.waveforms.single.timings, <int>[0, 80, 110, 80]);
  });

  test('повтор не прерывает основной сигнал', () async {
    final _FakeDriver driver = _FakeDriver();
    DateTime now = DateTime(2026, 12, 18, 15);
    final ScanFeedback feedback = ScanFeedback(
      driver: driver,
      isEnabled: () => true,
      now: () => now,
    );

    await feedback.play(ScanSignal.hot);
    now = now.add(const Duration(milliseconds: 50));
    await feedback.play(ScanSignal.repeat);
    expect(driver.waveforms, hasLength(1));
    expect(driver.waveforms.single.timings, <int>[0, 200, 300, 200]);

    now = now.add(const Duration(milliseconds: 750));
    await feedback.play(ScanSignal.repeat);
    expect(driver.waveforms, hasLength(2));
    expect(driver.waveforms.last.timings, <int>[0, 30]);
  });
}
