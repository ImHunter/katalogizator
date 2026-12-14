/// Доступность NFC на устройстве.
enum NfcAvailability { available, disabled, notSupported }

/// Источник UID считанных NFC-меток.
///
/// Платформа и плагин прячутся за этим интерфейсом: приложение работает с
/// потоком UID, а в тестах используется [FakeNfcScanner].
abstract class NfcScanner {
  /// Поток UID в каноническом виде `04:A2:7B:1C`.
  Stream<String> get uids;

  /// Доступность NFC на текущем устройстве (FR-54, FR-55).
  Future<NfcAvailability> checkAvailability();
}
