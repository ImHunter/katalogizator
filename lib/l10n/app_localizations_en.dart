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
  String get addItem => 'Add item';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get nameLabel => 'Name';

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
  String get itemNoBox => 'No box';

  @override
  String get entityAddDescription => 'add description';

  @override
  String get entityNoPhoto => 'No photo';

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
    return 'Delete \"$name\"? This can\'t be undone.';
  }

  @override
  String get deleteConfirm => 'Delete';

  @override
  String get photoCaption => 'Photo caption';

  @override
  String get photoStorageSection => 'Photos';

  @override
  String get photoStorageDatabase => 'In database';

  @override
  String get photoStorageFileSystem => 'In files';

  @override
  String get photoStorageNote =>
      'Old photos are not converted: the mode applies to new photos only.';

  @override
  String get photoSourceCamera => 'Camera';

  @override
  String get photoSourceGallery => 'Gallery';

  @override
  String get photoPickFailed => 'Couldn\'t add the photo';

  @override
  String get catalogOfBox => 'Box catalog';

  @override
  String get catalogOfAnchor => 'Anchor catalog';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get tagsEmpty => 'No tag types yet';

  @override
  String get addTagType => 'New tag type';

  @override
  String get addTag => 'New tag';

  @override
  String get tagsSection => 'Tags';

  @override
  String get editTags => 'Choose tags';

  @override
  String get noTags => 'No tags';

  @override
  String get deleteTagTypeTitle => 'Delete tag type?';

  @override
  String get deleteTagTypeMessage => 'Its tags will be removed from all items.';

  @override
  String get deleteTagTitle => 'Delete tag?';

  @override
  String get deleteTagMessage => 'The tag will be removed from all items.';

  @override
  String get rename => 'Rename';

  @override
  String get nameTaken => 'This name already exists';
}
