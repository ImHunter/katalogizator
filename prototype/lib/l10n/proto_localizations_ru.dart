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
