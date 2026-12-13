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
  String get tagMenu => 'Tags';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get addTagType => 'New tag type';

  @override
  String get addTag => 'New tag';

  @override
  String get tagTypeName => 'Tag type name';

  @override
  String get tagName => 'Tag name';

  @override
  String get tagsEmpty => 'No tag types yet';

  @override
  String get noTags => 'No tags';

  @override
  String get tagsSection => 'Tags';

  @override
  String get editTags => 'Choose tags';

  @override
  String get deleteTagTypeTitle => 'Delete tag type?';

  @override
  String get deleteTagTypeMessage => 'Its tags will be removed from all items.';

  @override
  String get deleteTagTitle => 'Delete tag?';

  @override
  String get deleteTagMessage => 'The tag will be removed from all items.';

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
