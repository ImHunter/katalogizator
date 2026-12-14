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
}) {
  final String name = _sanitizeName(entityName);
  final String namePart = name.isEmpty ? '' : '${name}_';
  return '${kind.name}_${entityId}_$namePart$photoId.webp';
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
