// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'proto_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ProtoLocalizationsEn extends ProtoLocalizations {
  ProtoLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get protoTitle => 'Katalogizator — prototype';

  @override
  String stubDone(String action) {
    return 'Did action: $action';
  }

  @override
  String get stubNeighbors => 'Neighbors';

  @override
  String get stubToBox => 'Make box';

  @override
  String get stubToAnchor => 'Make anchor';

  @override
  String get stubFind => 'Find';

  @override
  String get stubBind => 'Bind';
}
