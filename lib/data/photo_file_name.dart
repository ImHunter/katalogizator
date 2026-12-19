import 'models/entity.dart';

/// Сколько символов названия сущности оставляем в имени файла.
const int kPhotoFileNameNameLimit = 40;

/// Имя файла для фото, которое переносится из базы в папку `photos/`.
///
/// Схема: `{вид}_{id сущности}_{название}_{id фото}.webp`. Название
/// очищается и обрезается, пустое — опускается. Уникальность обеспечивают
/// идентификаторы: названия сущностей могут повторяться.
String photoFileName({
  required EntityKind kind,
  required String entityId,
  required String entityName,
  required String photoId,
  String extension = 'webp',
}) {
  final String name = _sanitizeName(entityName);
  final String namePart = name.isEmpty ? '' : '${name}_';
  final String cleanExtension = _sanitizeExtension(extension);
  return '${kind.name}_${entityId}_$namePart$photoId.$cleanExtension';
}

String _sanitizeExtension(String extension) {
  final String clean = extension
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]'), '');
  return clean.isEmpty ? 'bin' : clean;
}

/// Добавляет номер к имени файла перед расширением: `a.webp` → `a_2.webp`.
String withFileNameSuffix(String fileName, int suffix) {
  final int dot = fileName.lastIndexOf('.');
  if (dot == -1) {
    return '${fileName}_$suffix';
  }
  return '${fileName.substring(0, dot)}_$suffix${fileName.substring(dot)}';
}

String _sanitizeName(String name) {
  final String replaced =
      name.replaceAll(RegExp(r'[\s\\/:*?"<>|\x00-\x1F\x7F]+'), '_');
  final String collapsed = replaced
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  final List<int> runes = collapsed.runes.toList();
  if (runes.length <= kPhotoFileNameNameLimit) {
    return collapsed;
  }
  return String.fromCharCodes(runes.take(kPhotoFileNameNameLimit))
      .replaceAll(RegExp(r'_+$'), '');
}
