import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';

import 'nfc_scanner.dart';
import 'nfc_uid.dart';

/// Сканер на плагине `flutter_nfc_kit` (FR-153).
///
/// Слушает `tagStream` — поток обнаружения меток, пока приложение на экране
/// (FR-82). Пока сырой UID платформы приводится к каноническому виду.
class FlutterNfcKitScanner implements NfcScanner {
  const FlutterNfcKitScanner();

  @override
  Stream<String> get uids => FlutterNfcKit.tagStream
      .map((NFCTag tag) => formatNfcUid(tag.id))
      .where((String uid) => uid.isNotEmpty);

  @override
  Future<NfcAvailability> checkAvailability() async {
    final NFCAvailability availability = await FlutterNfcKit.nfcAvailability;
    return switch (availability) {
      NFCAvailability.available => NfcAvailability.available,
      NFCAvailability.disabled => NfcAvailability.disabled,
      NFCAvailability.not_supported => NfcAvailability.notSupported,
    };
  }
}
