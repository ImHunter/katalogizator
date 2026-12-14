import 'dart:async';

import 'package:flutter/services.dart';

import '../data/nfc/scan_outcome.dart';

/// Отклик сканов в режиме поиска (FR-34).
///
/// «Тепло» — короткая вибрация, «Горячо» — две короткие, «Бинго» — звук и
/// длинная вибрация. «Холодно» и «Промах» намеренно молчат.
class ScanFeedback {
  const ScanFeedback();

  Future<void> play(SearchHeat heat) async {
    switch (heat) {
      case SearchHeat.warm:
        await HapticFeedback.lightImpact();
      case SearchHeat.hot:
        await HapticFeedback.lightImpact();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await HapticFeedback.lightImpact();
      case SearchHeat.bingo:
        await SystemSound.play(SystemSoundType.alert);
        await HapticFeedback.vibrate();
      case SearchHeat.cold:
      case SearchHeat.miss:
        break;
    }
  }
}
