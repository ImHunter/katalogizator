import 'dart:async';

import 'package:katalogizator/data/nfc/nfc_scanner.dart';

/// Подставной сканер: тесты сами решают, какую метку «считать».
class FakeNfcScanner implements NfcScanner {
  final StreamController<String> _controller =
      StreamController<String>.broadcast();

  /// Текущая доступность NFC, которую вернёт [checkAvailability].
  NfcAvailability availability = NfcAvailability.available;

  @override
  Stream<String> get uids => _controller.stream;

  @override
  Future<NfcAvailability> checkAvailability() async => availability;

  /// Подаёт UID так, будто метку считали.
  void scan(String uid) => _controller.add(uid);

  Future<void> close() => _controller.close();
}
