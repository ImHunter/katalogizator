// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'proto_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class ProtoLocalizationsRu extends ProtoLocalizations {
  ProtoLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get protoTitle => 'Каталогизатор — прототип';

  @override
  String get tagMenu => 'Теги';

  @override
  String get tagsTitle => 'Теги';

  @override
  String get addTagType => 'Новый вид тегов';

  @override
  String get addTag => 'Новый тег';

  @override
  String get tagTypeName => 'Название вида';

  @override
  String get tagName => 'Название тега';

  @override
  String get tagsEmpty => 'Видов тегов пока нет';

  @override
  String get noTags => 'Без тегов';

  @override
  String get tagsSection => 'Теги';

  @override
  String get editTags => 'Выбрать теги';

  @override
  String get deleteTagTypeTitle => 'Удалить вид тегов?';

  @override
  String get deleteTagTypeMessage => 'Его теги будут сняты со всех вещей.';

  @override
  String get deleteTagTitle => 'Удалить тег?';

  @override
  String get deleteTagMessage => 'Тег будет снят со всех вещей.';

  @override
  String stubDone(String action) {
    return 'Выполнили действие: $action';
  }

  @override
  String get stubNeighbors => 'Соседи';

  @override
  String get stubToBox => 'Сделать коробкой';

  @override
  String get stubToAnchor => 'Сделать якорем';

  @override
  String get stubFind => 'Найти';

  @override
  String get stubBind => 'Привязать';
}
