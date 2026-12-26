import 'dart:typed_data';

/// Размеры и стороны, которые считаем уже пригодными для хранения в базе:
/// WebP с каждой стороной не больше этого значения.
const int kDatabasePhotoMaxSide = 1024;

/// Размер WebP по заголовку, без декодирования картинки.
///
/// Возвращает `null`, если данные не похожи на WebP или заголовок обрезан.
({int width, int height})? webpSize(Uint8List bytes) {
  if (bytes.length < 16) {
    return null;
  }
  bool matches(int offset, List<int> signature) {
    for (int i = 0; i < signature.length; i++) {
      if (bytes[offset + i] != signature[i]) {
        return false;
      }
    }
    return true;
  }

  if (!matches(0, const <int>[0x52, 0x49, 0x46, 0x46]) ||
      !matches(8, const <int>[0x57, 0x45, 0x42, 0x50])) {
    return null;
  }
  final String chunk = String.fromCharCodes(bytes.sublist(12, 16));
  switch (chunk) {
    case 'VP8 ':
      // Кадр: 3 байта тега, стартовый код 9D 01 2A, затем 14-битные стороны.
      if (bytes.length < 30 ||
          bytes[23] != 0x9D ||
          bytes[24] != 0x01 ||
          bytes[25] != 0x2A) {
        return null;
      }
      final int width = (bytes[26] | (bytes[27] << 8)) & 0x3FFF;
      final int height = (bytes[28] | (bytes[29] << 8)) & 0x3FFF;
      if (width == 0 || height == 0) {
        return null;
      }
      return (width: width, height: height);
    case 'VP8L':
      // Байт 20 — сигнатура 0x2F, дальше 14 бит ширины и 14 бит высоты.
      if (bytes.length < 25 || bytes[20] != 0x2F) {
        return null;
      }
      final int bits =
          bytes[21] | (bytes[22] << 8) | (bytes[23] << 16) | (bytes[24] << 24);
      return (width: (bits & 0x3FFF) + 1, height: ((bits >> 14) & 0x3FFF) + 1);
    case 'VP8X':
      // Флаги (1 байт), резерв (3 байта), затем стороны минус один.
      if (bytes.length < 30) {
        return null;
      }
      final int width = 1 + (bytes[24] | (bytes[25] << 8) | (bytes[26] << 16));
      final int height = 1 + (bytes[27] | (bytes[28] << 8) | (bytes[29] << 16));
      return (width: width, height: height);
    default:
      return null;
  }
}

/// Уже соответствует режиму «в базе»: WebP не больше [kDatabasePhotoMaxSide]
/// по каждой стороне, поэтому перекодировать его незачем.
bool isDatabaseReadyWebp(Uint8List bytes) {
  final ({int width, int height})? size = webpSize(bytes);
  return size != null &&
      size.width <= kDatabasePhotoMaxSide &&
      size.height <= kDatabasePhotoMaxSide;
}
