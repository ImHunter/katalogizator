// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Cataloger';

  @override
  String get itemsTitle => 'Items';

  @override
  String get itemsEmpty => 'Nothing here yet';

  @override
  String get itemsEmptyHint => 'Tap the button below to add your first item.';

  @override
  String get addItem => 'Add item';

  @override
  String get editItem => 'Edit item';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get deleteItemTitle => 'Delete item?';

  @override
  String deleteItemMessage(String name) {
    return '\"$name\" will be removed permanently.';
  }

  @override
  String get nameLabel => 'Name';

  @override
  String get nameHint => 'For example: The Hobbit';

  @override
  String get noteLabel => 'Note';

  @override
  String get noteHint => 'Optional details';

  @override
  String get requiredField => 'This field is required';

  @override
  String get searchHint => 'Search';

  @override
  String get noResults => 'No matches found';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSection => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageRussian => 'Russian';

  @override
  String get themeSection => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get aboutSection => 'About';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get catalogSearchHint => 'Search by syllables';

  @override
  String get catalogFilterTags => 'Tags';

  @override
  String get catalogWithoutAnchor => 'No anchor';

  @override
  String get catalogWithoutBox => 'No box';

  @override
  String get catalogEmpty => 'Catalog is empty';

  @override
  String get catalogEmptyHint => 'Add an item — it will appear here.';

  @override
  String get catalogNoResults => 'Nothing found';

  @override
  String get catalogTitle => 'Catalog';

  @override
  String get itemNewTitle => 'New item';

  @override
  String get itemDescriptionLabel => 'Description';

  @override
  String get itemDescriptionHint => 'Optional';

  @override
  String get itemNoBox => 'No box';

  @override
  String get entityAddDescription => 'add description';

  @override
  String get entityNoPhoto => 'No photo';

  @override
  String get photoAdd => 'Add photo';

  @override
  String get photoMakeDefault => 'Make main';

  @override
  String get photoReplace => 'Replace';

  @override
  String get photoComingSoon => 'Photo editing is coming later';

  @override
  String get photoDelete => 'Delete photo';

  @override
  String get photoDeleteTitle => 'Delete photo?';

  @override
  String get photoDeleteMessage => 'The photo will be deleted permanently.';

  @override
  String get entityOpenCard => 'Open card';

  @override
  String get entityOpenCatalog => 'Open catalog';

  @override
  String get entityDeleted => 'Deleted';

  @override
  String get entityNoAnchor => 'No anchor';

  @override
  String anchorNeighbors(int count) {
    return 'Neighbors: $count';
  }

  @override
  String get entityToBox => 'Make box';

  @override
  String get entityToBoxTitle => 'Make it a box?';

  @override
  String get entityToBoxMessage =>
      'The anchor stops being an anchor: photos are deleted, neighbors lose the link, boxes stay without an anchor, and items on the anchor lose their binding.';

  @override
  String get entityToBoxDone => 'Now it is a box';

  @override
  String get entityToAnchor => 'Make anchor';

  @override
  String get entityToAnchorTitle => 'Make it an anchor?';

  @override
  String get entityToAnchorMessage =>
      'The box stops being a box: photos are deleted, there are no neighbors, and its items lose their binding.';

  @override
  String get entityToAnchorDone => 'Now it is an anchor';

  @override
  String get entityNeighbors => 'Neighbors';

  @override
  String get neighborsEmpty => 'No neighbors yet';

  @override
  String get newBoxTitle => 'New box';

  @override
  String get newAnchorTitle => 'New anchor';

  @override
  String get tagIsBox => 'This is a box';

  @override
  String get tagIsAnchor => 'This is an anchor';

  @override
  String get tagSkip => 'Skip';

  @override
  String get deleteTitle => 'Delete?';

  @override
  String deleteMessage(String name) {
    return '\"$name\" will be deleted permanently.';
  }

  @override
  String get deleteConfirm => 'Delete';
}
