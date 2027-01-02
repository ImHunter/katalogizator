// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Entresol';

  @override
  String get addItem => 'Add item';

  @override
  String get addBox => 'Add box';

  @override
  String get addAnchor => 'Add anchor';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get nameLabel => 'Name';

  @override
  String get choose => 'Choose';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSection => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get themeSection => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get scanSection => 'Scanning';

  @override
  String get scanFeedbackTitle => 'Scan feedback';

  @override
  String get scanFeedbackNote =>
      'A short vibration confirms tag reads. Visual cues remain.';

  @override
  String get scanRepeat => 'repeat';

  @override
  String get aboutSection => 'About';

  @override
  String get whatsNewTitle => 'What\'s new';

  @override
  String get whatsNewLoadError => 'Couldn\'t load the change history';

  @override
  String get privacyPolicyTitle => 'Privacy policy';

  @override
  String get privacyPolicyLoadError => 'Couldn\'t load the privacy policy';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get catalogSearchHint => 'Search catalog';

  @override
  String get catalogWithoutAnchor => 'No anchor';

  @override
  String get catalogWithoutBox => 'No box';

  @override
  String get catalogEmpty => 'Catalog is empty';

  @override
  String get catalogEmptyHint => 'Add an item — it will appear here.';

  @override
  String get catalogEmptyHintBox => 'Add a box — it will appear here.';

  @override
  String get catalogEmptyHintAnchor => 'Add an anchor — it will appear here.';

  @override
  String get catalogNoResults => 'Nothing found';

  @override
  String get catalogTitle => 'Catalog';

  @override
  String get itemNewTitle => 'New item';

  @override
  String get itemDescriptionLabel => 'Description';

  @override
  String get itemNoBox => 'Item without box';

  @override
  String get itemBoxField => 'Box';

  @override
  String get itemAnchorField => 'Anchor';

  @override
  String get entityAddDescription => 'add description';

  @override
  String get entityKindItem => 'Item';

  @override
  String get entityKindBox => 'Box';

  @override
  String get entityKindAnchor => 'Anchor';

  @override
  String get entityDeleteItem => 'Delete item';

  @override
  String get entityDeleteBox => 'Delete box';

  @override
  String get entityDeleteAnchor => 'Delete anchor';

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
  String get photoDeleteMessage => 'The photo will be deleted.';

  @override
  String get entityOpenCard => 'Open card';

  @override
  String get entityOpenCatalog => 'Open catalog';

  @override
  String get entityDeleted => 'Deleted';

  @override
  String get quickScanBound => 'Binding changed';

  @override
  String get undo => 'Undo';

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
  String get tagUnknownTitle => 'Unknown tag';

  @override
  String get tagUnknownHint =>
      'This tag isn\'t linked to anything yet. Choose how to handle the new tag.';

  @override
  String get tagKindBoxSubtitle =>
      'Create a new box or link it to an existing one';

  @override
  String get tagKindAnchorSubtitle =>
      'Create a new anchor or link it to an existing one';

  @override
  String get deleteTitle => 'Delete?';

  @override
  String deleteMessage(String name) {
    return 'Delete \"$name\"?';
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
      'When you change the mode, all photos are converted to the new storage.';

  @override
  String get photoConversionTitle => 'Photos conversion';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Converting photo $done of $total…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Converted: $converted of $total. Errors: $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'Couldn\'t save the catalog. Converted photos are not written yet; source files were kept.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity: $reason';
  }

  @override
  String get photoConversionErrorMissing => 'file not found';

  @override
  String get photoConversionErrorEncode =>
      'couldn\'t read or compress the file';

  @override
  String get photoConversionErrorWrite => 'couldn\'t write the file';

  @override
  String get photoConversionErrorOther => 'conversion error';

  @override
  String get close => 'Close';

  @override
  String get photoSourceCamera => 'Camera';

  @override
  String get photoSourceGallery => 'Gallery';

  @override
  String get photoAdd => 'Add photo';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Photos: $count',
      one: 'Photo: 1',
      zero: 'Photos: (none)',
    );
    return '$_temp0';
  }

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
  String get tagTypeColor => 'Color';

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

  @override
  String get itemFind => 'Find';

  @override
  String get pickBoxTitle => 'Choose box';

  @override
  String get pickAnchorTitle => 'Choose anchor';

  @override
  String get pickNeighborTitle => 'Choose neighbor';

  @override
  String pickNeighborFor(String name) {
    return 'Neighbor for anchor \"$name\"';
  }

  @override
  String get pickBoxSearchHint => 'Search boxes by name';

  @override
  String get pickAnchorSearchHint => 'Search anchors by name';

  @override
  String get quickScanBoxTooltip => 'Scan a box tag';

  @override
  String get quickScanAnchorTooltip => 'Scan an anchor tag';

  @override
  String get quickScanNeedBox => 'This is not a box. Tap a box tag.';

  @override
  String get quickScanNeedAnchor => 'This is not an anchor. Tap an anchor tag.';

  @override
  String get searchFinish => 'Finish search';

  @override
  String get searchUnknownTag => 'unknown tag';

  @override
  String get searchBingo => 'Bingo';

  @override
  String get searchHot => 'Hot';

  @override
  String get searchWarm => 'Warm';

  @override
  String get searchCold => 'Cold';

  @override
  String get searchMiss => 'Miss';

  @override
  String get nfcDisabled => 'NFC is off. Turn it on in the phone settings.';

  @override
  String get nfcStatusUnavailable => 'Unavailable';

  @override
  String get nfcModeScanning => 'Scanning';

  @override
  String get nfcModeBingo => 'Bingo';

  @override
  String get nfcModeNeighbors => 'Defining neighbors';

  @override
  String get nfcModeBinding => 'Binding';

  @override
  String nfcTagValue(String uid) {
    return 'Tag: $uid';
  }

  @override
  String get nfcTagAbsent => 'No tag set';

  @override
  String get nfcTagInstall => 'Set tag';

  @override
  String get nfcTagInstallMode => 'Setting tag';

  @override
  String get nfcTagInstallPrompt => 'Hold a tag to the phone';

  @override
  String get nfcTagInstalled => 'Tag set';

  @override
  String get nfcTagAlreadyInstalled => 'Tag already set';

  @override
  String get nfcTagRemoved => 'Tag removed';

  @override
  String get nfcTagMoveTitle => 'Move tag?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'This tag is already bound to box \"$owner\". Move the binding to this box \"$target\"?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'This tag is already bound to anchor \"$owner\". Move the binding to this anchor \"$target\"?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'The current tag \"$uid\" will be removed.';
  }

  @override
  String get nfcTagMoveConfirm => 'Move';

  @override
  String get nfcTagWrongTypeBox => 'A box cannot be assigned an anchor tag.';

  @override
  String get nfcTagWrongTypeAnchor => 'An anchor cannot be assigned a box tag.';

  @override
  String get pickTagTitle => 'Choose tag';

  @override
  String get nfcTagNone => 'No tag';

  @override
  String get nfcTagPickerEmpty => 'No saved tags. Set a new one by scanning.';

  @override
  String get neighborsStart => 'Start defining neighbors';

  @override
  String get neighborsFinish => 'Finish defining neighbors';

  @override
  String get neighborsAdd => 'Add neighbor';

  @override
  String get neighborsCreateAnchor => 'Create anchor and add as neighbor';

  @override
  String get neighborsToggleStatus => 'Change mark';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return 'anchor \"$name\" — confirmed ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return 'anchor \"$name\" — added +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return 'box \"$box\" → anchor \"$anchor\" — confirmed ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return 'box \"$box\" → anchor \"$anchor\" — added +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return 'box \"$name\" — no anchor';
  }

  @override
  String get neighborsLogUnknown => 'unknown tag — (not applicable)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return 'anchor \"$name\" — reading itself (not applicable)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return 'box \"$box\" → anchor \"$anchor\" — reading itself (not applicable)';
  }

  @override
  String get neighborsDeleteTitle => 'Remove neighbor?';

  @override
  String neighborsDeleteMessage(String name) {
    return 'Remove \"$name\" from the neighbors?';
  }

  @override
  String get neighborsDeleteConfirm => 'Remove';

  @override
  String get backupSection => 'Backup';

  @override
  String get backupExportTitle => 'Export data';

  @override
  String get backupExportProgressTitle => 'Exporting data…';

  @override
  String get backupExportResultTitle => 'Export results';

  @override
  String get backupExportSubtitle => 'Save data and photos to an archive';

  @override
  String get backupImportTitle => 'Import data';

  @override
  String get backupImportSubtitle =>
      'Replace the current data from an .asl file';

  @override
  String get backupExportPreparing => 'Preparing archive…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Photos: $done of $total';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Archive ready. Anchors: $anchors, boxes: $boxes, items: $items, photos: $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'File: $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Location: $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Photos that could not be included: $count';
  }

  @override
  String get backupImportConfirmTitle => 'Replace data?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Current data: anchors $anchors, boxes $boxes, items $items, photos $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Archive: anchors $anchors, boxes $boxes, items $items, photos $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Replace';

  @override
  String backupImportProgress(int done, int total) {
    return 'Importing photo $done of $total…';
  }

  @override
  String get backupImportProcessing => 'Importing data…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Data imported. Anchors: $anchors, boxes: $boxes, items: $items, photos: $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Fixed references: $count';
  }

  @override
  String get backupExportFailedTitle => 'Export failed';

  @override
  String get backupExportCancelledTitle => 'Export cancelled';

  @override
  String get backupImportFailedTitle => 'Import failed';

  @override
  String get backupErrorDamaged =>
      'The file is not a valid backup file or is damaged.';

  @override
  String get backupErrorUnsupported => 'Unsupported backup format version.';

  @override
  String get backupErrorInvalid =>
      'The backup file does not contain valid data.';

  @override
  String get backupErrorWrongExtension =>
      'Select a backup file with the .asl extension.';

  @override
  String get backupErrorPhotoMissing =>
      'The backup file is missing photos listed in its data.';

  @override
  String get backupErrorPhotoEncode =>
      'Could not prepare a photo for the current storage mode.';

  @override
  String get backupErrorRead => 'Could not read the backup file.';

  @override
  String get backupErrorWrite => 'Could not write the data.';

  @override
  String get backupErrorSaveCancelled =>
      'Saving was cancelled. The file was not saved.';

  @override
  String get backupErrorSaveFailed => 'Could not save the backup file.';

  @override
  String get backupLocationInternal => 'Internal storage';

  @override
  String get backupLocationSdCard => 'SD card';

  @override
  String get backupLocationDownloads => 'Downloads';

  @override
  String get backupLocationChosen => 'Chosen location';

  @override
  String get backupErrorUnknown => 'Unexpected error.';

  @override
  String get saveFailed =>
      'Could not save changes. Check free space and try again.';

  @override
  String get retry => 'Retry';

  @override
  String get backupFolderTitle => 'Backup folder';

  @override
  String get backupFolderNotChosen => 'Not selected';

  @override
  String get backupFolderChange => 'Change';

  @override
  String get backupFolderChangeMenu => 'Change folder…';

  @override
  String get backupFolderChooseTitle => 'Backup folder';

  @override
  String get backupFolderChoosePrompt => 'Choose a folder for backups.';

  @override
  String get backupFolderChooseAction => 'Choose folder';

  @override
  String get backupExportSaveAs => 'Save as…';

  @override
  String backupLastExport(String date, String file) {
    return 'Last export: $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'The backup folder is unavailable. Choose another folder.';

  @override
  String get backupErrorFolderRead => 'Could not read the backup folder.';

  @override
  String get backupImportPickerTitle => 'Choose a backup file';

  @override
  String get backupImportFolderOther => 'Another folder…';

  @override
  String get backupImportChooseFolder => 'Choose folder…';

  @override
  String get backupImportFolderPrompt =>
      'Choose the folder that contains .asl files.';

  @override
  String get backupImportEmptyFolder =>
      'There are no .asl files in this folder.';

  @override
  String get backupImportInspecting => 'Checking the archive…';

  @override
  String get backupImportChoosingFolder => 'Choosing a folder…';

  @override
  String backupFileSize(String value, String unit) {
    return '$value $unit';
  }

  @override
  String get backupSizeBytes => 'B';

  @override
  String get backupSizeKb => 'KB';

  @override
  String get backupSizeMb => 'MB';

  @override
  String get backupSizeGb => 'GB';

  @override
  String get backupClearTitle => 'Clear catalog';

  @override
  String get backupClearSubtitle =>
      'Delete all entities, tags and photos from the database';

  @override
  String get backupClearEmptySubtitle => 'The catalog is already empty';

  @override
  String get backupClearConfirmTitle => 'Clear the catalog?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'All data will be deleted: anchors — $anchors, boxes — $boxes, items — $items, tags — $tags, photos in the database — $photos.\n\nPhoto files on disk will remain.\nThis action cannot be undone.';
  }

  @override
  String get backupClearConfirmAction => 'Clear';

  @override
  String get backupClearDone => 'Catalog cleared';

  @override
  String get backupClearFailed => 'Could not clear the catalog.';

  @override
  String get backupFolderDefaultSuffix => ' (default)';

  @override
  String get backupLastExportTitle => 'Last export';

  @override
  String get backupLastExportNone => 'No backups yet. Create the first one.';

  @override
  String get backupDetails => 'Details';

  @override
  String get backupShare => 'Share';

  @override
  String get backupDone => 'Done';

  @override
  String get backupBack => 'Back';

  @override
  String get backupContinue => 'Continue';

  @override
  String get backupOr => 'or';

  @override
  String get backupEmptyExportTitle => 'Catalog is empty';

  @override
  String get backupEmptyExportBody =>
      'The backup will be empty: there is no data to save.';

  @override
  String backupExportToFolder(String folder) {
    return 'To folder $folder';
  }

  @override
  String get backupFolderReset => 'Reset';

  @override
  String get backupFolderResetDone => 'Default folder selected';

  @override
  String get backupResultsDone => 'Export completed';

  @override
  String get backupFileField => 'File';

  @override
  String get backupLocationField => 'Location';

  @override
  String get backupSizeField => 'Size';

  @override
  String get backupVersionField => 'Version';

  @override
  String get backupWhatsIncluded => 'What\'s in the file';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, format $format';
  }

  @override
  String get backupPrivacyNote =>
      'The .asl file is not encrypted: other apps can read it.';

  @override
  String get backupJournalTitle => 'Export journal';

  @override
  String get backupJournalOpen => 'Full journal';

  @override
  String get backupJournalEmpty => 'The journal is empty';

  @override
  String backupArchiveCreated(String date) {
    return 'Backup from $date';
  }

  @override
  String get backupFileFound => 'File found';

  @override
  String get backupTimeJustNow => 'just now';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'anchors',
      one: 'anchor',
    );
    return '$_temp0';
  }

  @override
  String backupBoxesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'boxes',
      one: 'box',
    );
    return '$_temp0';
  }

  @override
  String backupItemsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'items',
      one: 'item',
    );
    return '$_temp0';
  }

  @override
  String backupPhotosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$_temp0';
  }

  @override
  String backupTagsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tags',
      one: 'tag',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'NFC tags',
      one: 'NFC tag',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Anchors';

  @override
  String get backupCategoryBoxes => 'Boxes';

  @override
  String get backupCategoryItems => 'Items';

  @override
  String get backupCategoryPhotos => 'Photos';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Changed since then: $signed items',
      one: 'Changed since then: $signed item',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos were not included: files are unavailable',
      one: '1 photo was not included: files are unavailable',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'The archive does not contain the backup marker file.';

  @override
  String get backupErrorFileMissing =>
      'The file was not found: it may have been moved or deleted.';

  @override
  String get backupFolderFallbackNotice =>
      'The selected folder is unavailable. The copy was saved to Documents/antresol.';

  @override
  String get backupImportSourcePrompt =>
      'Where should the data come from? The current catalog will be replaced.';

  @override
  String get backupImportFromThisFile => 'Import from this file';

  @override
  String get backupImportOtherFile => 'Choose another file…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Opens the Documents/antresol folder';

  @override
  String get backupRecentCopies => 'Recent copies';

  @override
  String get backupImportConfirmPageTitle => 'Import confirmation';

  @override
  String get backupImportTableNow => 'Now';

  @override
  String get backupImportTableFile => 'In the file';

  @override
  String get backupImportReplaceWarning =>
      'The current data will be replaced completely. Import cannot be undone.';

  @override
  String get backupImportSafety => 'Save current data first';

  @override
  String get backupImportSafetySubtitle =>
      'Save the current catalog to a new backup before importing';

  @override
  String get backupImportStart => 'Import';

  @override
  String get backupImportSafetyFailed =>
      'Could not save the current data. Import cancelled.';

  @override
  String get backupImportSafetyProgress => 'Saving current data…';

  @override
  String get backupToCatalog => 'To catalog';

  @override
  String contentsBoxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boxes',
      one: '$count box',
    );
    return '$_temp0';
  }

  @override
  String contentsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'No items in this box yet';

  @override
  String get contentsEmptyAnchor => 'No items at this anchor yet';

  @override
  String get contentsEmptyFilter => 'No items match the selected tags';

  @override
  String get hapticsDiagnosticsTitle => 'Vibration diagnostics';

  @override
  String get hapticsDiagnosticsNote =>
      'Raw vibration patterns without NFC or search logic';

  @override
  String get hapticsExplicitAmplitude => 'Explicit amplitude 255';

  @override
  String get hapticsUsage => 'AudioAttributes usage';

  @override
  String get hapticsUsageDefault => 'Default';

  @override
  String get hapticsUsageAlarm => 'Alarm';

  @override
  String get hapticsUsageNotification => 'Notification';

  @override
  String get hapticsUsageAccessibility => 'Accessibility';

  @override
  String get hapticsCancelBefore => 'Cancel vibration before playing';

  @override
  String get hapticsPatternTick => '30 ms';

  @override
  String get hapticsPatternLong => '1000 ms';

  @override
  String get hapticsPatternDouble => '2 × 200 ms, pause 400 ms';

  @override
  String get hapticsPatternTriple => '3 × 200 ms, pause 200 ms';

  @override
  String get hapticsStop => 'Stop';

  @override
  String get hapticsNoVibrator => 'This device has no vibrator';

  @override
  String get hapticsLoadError => 'Could not read vibrator capabilities';

  @override
  String get hapticsPlayError => 'Could not start vibration';

  @override
  String get homeAction => 'Go to main screen';
}
