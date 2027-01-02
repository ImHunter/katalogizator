/// Доступность NFC на устройстве.
///
/// Общий тип для платформенного адаптера чтения меток и прикладного слоя:
/// `core` остаётся листовым и не зависит от `data` или `application`.
enum NfcAvailability { available, disabled, notSupported }
