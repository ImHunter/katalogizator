import 'package:flutter/foundation.dart';

/// Фотография вещи: путь к файлу и необязательное текстовое описание.
@immutable
class ItemPhoto {
  const ItemPhoto({required this.path, this.caption = ''});

  /// Локальный путь к файлу.
  final String path;

  /// Подпись: «вид сбоку», «чек», «бирка».
  final String caption;

  ItemPhoto copyWith({String? path, String? caption}) {
    return ItemPhoto(
      path: path ?? this.path,
      caption: caption ?? this.caption,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ItemPhoto && other.path == path && other.caption == caption;

  @override
  int get hashCode => Object.hash(path, caption);
}
