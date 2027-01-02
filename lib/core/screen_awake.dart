import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Управляет защитой от выключения экрана на Android.
class ScreenAwake {
  static const MethodChannel _channel = MethodChannel('katalogizator/screen');

  /// Включает или выключает удержание экрана включённым.
  static Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setKeepScreenOn', <String, Object>{
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Канал есть только на Android. В тестах и на других платформах
      // удержание экрана просто не требуется.
    } on PlatformException catch (error) {
      debugPrint('Keep screen on failed: ${error.message}');
    }
  }
}
