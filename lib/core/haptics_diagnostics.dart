import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Включён ли диагностический экран вибромотора.
const bool kHapticsDiagnostics = bool.fromEnvironment('HAPTICS_DIAGNOSTICS');

/// Параметры вибромотора, которые нужны для диагностики A50.
@immutable
class HapticsCapabilities {
  const HapticsCapabilities({
    required this.model,
    required this.androidRelease,
    required this.sdkInt,
    required this.hasVibrator,
    required this.hasAmplitudeControl,
    required this.systemHapticsEnabled,
  });

  final String model;
  final String androidRelease;
  final int sdkInt;
  final bool hasVibrator;
  final bool hasAmplitudeControl;
  final bool systemHapticsEnabled;

  factory HapticsCapabilities.fromMap(Map<String, Object?> map) {
    return HapticsCapabilities(
      model: (map['model'] as String?) ?? '',
      androidRelease: (map['androidRelease'] as String?) ?? '',
      sdkInt: (map['sdkInt'] as int?) ?? 0,
      hasVibrator: (map['hasVibrator'] as bool?) ?? false,
      hasAmplitudeControl: (map['hasAmplitudeControl'] as bool?) ?? false,
      systemHapticsEnabled: (map['systemHapticsEnabled'] as bool?) ?? false,
    );
  }
}

/// Низкоуровневый доступ к вибромотору для диагностического экрана.
class HapticsDiagnostics {
  static const MethodChannel _channel = MethodChannel('katalogizator/haptics');

  /// Возвращает параметры вибромотора и системных настроек.
  static Future<HapticsCapabilities> capabilities() async {
    final Map<String, Object?>? raw = await _channel
        .invokeMapMethod<String, Object?>('capabilities');
    return HapticsCapabilities.fromMap(raw ?? const <String, Object?>{});
  }

  /// Проигрывает сырой waveform без логики поиска и без проверки тумблера.
  static Future<void> playRaw({
    required List<int> timings,
    List<int>? amplitudes,
    String? usage,
    bool cancelBefore = false,
  }) async {
    await _channel.invokeMethod<void>('playRaw', <String, Object?>{
      'timings': timings,
      'amplitudes': ?amplitudes,
      'usage': ?usage,
      'cancel': cancelBefore,
      'diagnostics': kHapticsDiagnostics,
    });
  }

  /// Останавливает текущую вибрацию.
  static Future<void> cancel() async {
    await _channel.invokeMethod<void>('cancel');
  }
}
