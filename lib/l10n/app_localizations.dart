import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_be.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_kk.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('be'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('kk'),
    Locale('ru'),
    Locale('uk'),
  ];

  /// Application name shown in the task switcher and app bar.
  ///
  /// In en, this message translates to:
  /// **'Entresol'**
  String get appTitle;

  /// Button that opens the item editor for a new item.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// Button that opens the editor for a new box when the catalog depth is Box.
  ///
  /// In en, this message translates to:
  /// **'Add box'**
  String get addBox;

  /// Button that opens the editor for a new anchor when the catalog depth is Anchor.
  ///
  /// In en, this message translates to:
  /// **'Add anchor'**
  String get addAnchor;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Label of the required name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// Button in the new anchor name dialog that opens the list of existing anchors without a tag.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get choose;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Section header for the language picker.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSection;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// No description provided for @themeSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeSection;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Section header for scan feedback settings.
  ///
  /// In en, this message translates to:
  /// **'Scanning'**
  String get scanSection;

  /// Title of the master switch for scan haptic feedback.
  ///
  /// In en, this message translates to:
  /// **'Scan feedback'**
  String get scanFeedbackTitle;

  /// Explanation of the scan feedback switch.
  ///
  /// In en, this message translates to:
  /// **'A short vibration confirms tag reads. Visual cues remain.'**
  String get scanFeedbackNote;

  /// Verdict shown for a repeated scan of the same tag.
  ///
  /// In en, this message translates to:
  /// **'repeat'**
  String get scanRepeat;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// Title of the in-app release notes screen.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNewTitle;

  /// Shown when the bundled release notes cannot be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the change history'**
  String get whatsNewLoadError;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyPolicyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the privacy policy'**
  String get privacyPolicyLoadError;

  /// Shows the application version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @catalogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search catalog'**
  String get catalogSearchHint;

  /// No description provided for @catalogWithoutAnchor.
  ///
  /// In en, this message translates to:
  /// **'No anchor'**
  String get catalogWithoutAnchor;

  /// No description provided for @catalogWithoutBox.
  ///
  /// In en, this message translates to:
  /// **'No box'**
  String get catalogWithoutBox;

  /// No description provided for @catalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'Catalog is empty'**
  String get catalogEmpty;

  /// No description provided for @catalogEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add an item — it will appear here.'**
  String get catalogEmptyHint;

  /// No description provided for @catalogEmptyHintBox.
  ///
  /// In en, this message translates to:
  /// **'Add a box — it will appear here.'**
  String get catalogEmptyHintBox;

  /// No description provided for @catalogEmptyHintAnchor.
  ///
  /// In en, this message translates to:
  /// **'Add an anchor — it will appear here.'**
  String get catalogEmptyHintAnchor;

  /// No description provided for @catalogNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get catalogNoResults;

  /// No description provided for @catalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get catalogTitle;

  /// No description provided for @itemNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get itemNewTitle;

  /// No description provided for @itemDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get itemDescriptionLabel;

  /// No description provided for @itemNoBox.
  ///
  /// In en, this message translates to:
  /// **'Item without box'**
  String get itemNoBox;

  /// No description provided for @itemBoxField.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get itemBoxField;

  /// No description provided for @itemAnchorField.
  ///
  /// In en, this message translates to:
  /// **'Anchor'**
  String get itemAnchorField;

  /// No description provided for @entityAddDescription.
  ///
  /// In en, this message translates to:
  /// **'add description'**
  String get entityAddDescription;

  /// No description provided for @entityKindItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get entityKindItem;

  /// No description provided for @entityKindBox.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get entityKindBox;

  /// No description provided for @entityKindAnchor.
  ///
  /// In en, this message translates to:
  /// **'Anchor'**
  String get entityKindAnchor;

  /// No description provided for @entityDeleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get entityDeleteItem;

  /// No description provided for @entityDeleteBox.
  ///
  /// In en, this message translates to:
  /// **'Delete box'**
  String get entityDeleteBox;

  /// No description provided for @entityDeleteAnchor.
  ///
  /// In en, this message translates to:
  /// **'Delete anchor'**
  String get entityDeleteAnchor;

  /// No description provided for @entityNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get entityNoPhoto;

  /// No description provided for @photoMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make main'**
  String get photoMakeDefault;

  /// No description provided for @photoReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get photoReplace;

  /// No description provided for @photoComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Photo editing is coming later'**
  String get photoComingSoon;

  /// No description provided for @photoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete photo'**
  String get photoDelete;

  /// No description provided for @photoDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete photo?'**
  String get photoDeleteTitle;

  /// No description provided for @photoDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The photo will be deleted.'**
  String get photoDeleteMessage;

  /// No description provided for @entityOpenCard.
  ///
  /// In en, this message translates to:
  /// **'Open card'**
  String get entityOpenCard;

  /// No description provided for @entityOpenCatalog.
  ///
  /// In en, this message translates to:
  /// **'Open catalog'**
  String get entityOpenCatalog;

  /// No description provided for @entityDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get entityDeleted;

  /// Snackbar after a quick field scan changes the binding.
  ///
  /// In en, this message translates to:
  /// **'Binding changed'**
  String get quickScanBound;

  /// Button in the snackbar that undoes the last destructive action.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @entityNoAnchor.
  ///
  /// In en, this message translates to:
  /// **'No anchor'**
  String get entityNoAnchor;

  /// How many neighbors the anchor has.
  ///
  /// In en, this message translates to:
  /// **'Neighbors: {count}'**
  String anchorNeighbors(int count);

  /// No description provided for @entityToBox.
  ///
  /// In en, this message translates to:
  /// **'Make box'**
  String get entityToBox;

  /// No description provided for @entityToBoxTitle.
  ///
  /// In en, this message translates to:
  /// **'Make it a box?'**
  String get entityToBoxTitle;

  /// No description provided for @entityToBoxMessage.
  ///
  /// In en, this message translates to:
  /// **'The anchor stops being an anchor: photos are deleted, neighbors lose the link, boxes stay without an anchor, and items on the anchor lose their binding.'**
  String get entityToBoxMessage;

  /// No description provided for @entityToBoxDone.
  ///
  /// In en, this message translates to:
  /// **'Now it is a box'**
  String get entityToBoxDone;

  /// No description provided for @entityToAnchor.
  ///
  /// In en, this message translates to:
  /// **'Make anchor'**
  String get entityToAnchor;

  /// No description provided for @entityToAnchorTitle.
  ///
  /// In en, this message translates to:
  /// **'Make it an anchor?'**
  String get entityToAnchorTitle;

  /// No description provided for @entityToAnchorMessage.
  ///
  /// In en, this message translates to:
  /// **'The box stops being a box: photos are deleted, there are no neighbors, and its items lose their binding.'**
  String get entityToAnchorMessage;

  /// No description provided for @entityToAnchorDone.
  ///
  /// In en, this message translates to:
  /// **'Now it is an anchor'**
  String get entityToAnchorDone;

  /// No description provided for @entityNeighbors.
  ///
  /// In en, this message translates to:
  /// **'Neighbors'**
  String get entityNeighbors;

  /// No description provided for @neighborsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No neighbors yet'**
  String get neighborsEmpty;

  /// No description provided for @newBoxTitle.
  ///
  /// In en, this message translates to:
  /// **'New box'**
  String get newBoxTitle;

  /// No description provided for @newAnchorTitle.
  ///
  /// In en, this message translates to:
  /// **'New anchor'**
  String get newAnchorTitle;

  /// No description provided for @tagIsBox.
  ///
  /// In en, this message translates to:
  /// **'This is a box'**
  String get tagIsBox;

  /// No description provided for @tagIsAnchor.
  ///
  /// In en, this message translates to:
  /// **'This is an anchor'**
  String get tagIsAnchor;

  /// No description provided for @tagSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tagSkip;

  /// No description provided for @tagUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Unknown tag'**
  String get tagUnknownTitle;

  /// No description provided for @tagUnknownHint.
  ///
  /// In en, this message translates to:
  /// **'This tag isn\'t linked to anything yet. Choose how to handle the new tag.'**
  String get tagUnknownHint;

  /// No description provided for @tagKindBoxSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new box or link it to an existing one'**
  String get tagKindBoxSubtitle;

  /// No description provided for @tagKindAnchorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new anchor or link it to an existing one'**
  String get tagKindAnchorSubtitle;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete?'**
  String get deleteTitle;

  /// Entity deletion confirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deleteMessage(String name);

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteConfirm;

  /// No description provided for @photoCaption.
  ///
  /// In en, this message translates to:
  /// **'Photo caption'**
  String get photoCaption;

  /// No description provided for @photoStorageSection.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photoStorageSection;

  /// No description provided for @photoStorageDatabase.
  ///
  /// In en, this message translates to:
  /// **'In database'**
  String get photoStorageDatabase;

  /// No description provided for @photoStorageFileSystem.
  ///
  /// In en, this message translates to:
  /// **'In files'**
  String get photoStorageFileSystem;

  /// No description provided for @photoStorageNote.
  ///
  /// In en, this message translates to:
  /// **'When you change the mode, all photos are converted to the new storage.'**
  String get photoStorageNote;

  /// No description provided for @photoConversionTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos conversion'**
  String get photoConversionTitle;

  /// No description provided for @photoConversionProgress.
  ///
  /// In en, this message translates to:
  /// **'Converting photo {done} of {total}…'**
  String photoConversionProgress(int done, int total);

  /// No description provided for @photoConversionSummary.
  ///
  /// In en, this message translates to:
  /// **'Converted: {converted} of {total}. Errors: {failed}.'**
  String photoConversionSummary(int converted, int total, int failed);

  /// No description provided for @photoConversionSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the catalog. Converted photos are not written yet; source files were kept.'**
  String get photoConversionSaveError;

  /// No description provided for @photoConversionErrorItem.
  ///
  /// In en, this message translates to:
  /// **'{entity}: {reason}'**
  String photoConversionErrorItem(String entity, String reason);

  /// No description provided for @photoConversionErrorMissing.
  ///
  /// In en, this message translates to:
  /// **'file not found'**
  String get photoConversionErrorMissing;

  /// No description provided for @photoConversionErrorEncode.
  ///
  /// In en, this message translates to:
  /// **'couldn\'t read or compress the file'**
  String get photoConversionErrorEncode;

  /// No description provided for @photoConversionErrorWrite.
  ///
  /// In en, this message translates to:
  /// **'couldn\'t write the file'**
  String get photoConversionErrorWrite;

  /// No description provided for @photoConversionErrorOther.
  ///
  /// In en, this message translates to:
  /// **'conversion error'**
  String get photoConversionErrorOther;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @photoSourceCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get photoSourceCamera;

  /// No description provided for @photoSourceGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get photoSourceGallery;

  /// Button label in the photo block header
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get photoAdd;

  /// Photo block header with the number of photos
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Photos: (none)} one{Photo: 1} other{Photos: {count}}}'**
  String photoCount(int count);

  /// No description provided for @photoPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the photo'**
  String get photoPickFailed;

  /// No description provided for @catalogOfBox.
  ///
  /// In en, this message translates to:
  /// **'Box catalog'**
  String get catalogOfBox;

  /// No description provided for @catalogOfAnchor.
  ///
  /// In en, this message translates to:
  /// **'Anchor catalog'**
  String get catalogOfAnchor;

  /// No description provided for @tagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsTitle;

  /// No description provided for @tagsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tag types yet'**
  String get tagsEmpty;

  /// No description provided for @addTagType.
  ///
  /// In en, this message translates to:
  /// **'New tag type'**
  String get addTagType;

  /// Title of the tag type color picker dialog and tooltip of its color button
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get tagTypeColor;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get addTag;

  /// No description provided for @tagsSection.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsSection;

  /// No description provided for @editTags.
  ///
  /// In en, this message translates to:
  /// **'Choose tags'**
  String get editTags;

  /// No description provided for @noTags.
  ///
  /// In en, this message translates to:
  /// **'No tags'**
  String get noTags;

  /// No description provided for @deleteTagTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete tag type?'**
  String get deleteTagTypeTitle;

  /// No description provided for @deleteTagTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Its tags will be removed from all items.'**
  String get deleteTagTypeMessage;

  /// No description provided for @deleteTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete tag?'**
  String get deleteTagTitle;

  /// No description provided for @deleteTagMessage.
  ///
  /// In en, this message translates to:
  /// **'The tag will be removed from all items.'**
  String get deleteTagMessage;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @nameTaken.
  ///
  /// In en, this message translates to:
  /// **'This name already exists'**
  String get nameTaken;

  /// No description provided for @itemFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get itemFind;

  /// No description provided for @pickBoxTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose box'**
  String get pickBoxTitle;

  /// No description provided for @pickAnchorTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose anchor'**
  String get pickAnchorTitle;

  /// Title of the anchor picker when choosing a neighbor for the current anchor.
  ///
  /// In en, this message translates to:
  /// **'Choose neighbor'**
  String get pickNeighborTitle;

  /// Fixed context line in the anchor picker: which anchor the neighbor is selected for.
  ///
  /// In en, this message translates to:
  /// **'Neighbor for anchor \"{name}\"'**
  String pickNeighborFor(String name);

  /// No description provided for @pickBoxSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search boxes by name'**
  String get pickBoxSearchHint;

  /// No description provided for @pickAnchorSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search anchors by name'**
  String get pickAnchorSearchHint;

  /// No description provided for @quickScanBoxTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan a box tag'**
  String get quickScanBoxTooltip;

  /// No description provided for @quickScanAnchorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan an anchor tag'**
  String get quickScanAnchorTooltip;

  /// No description provided for @quickScanNeedBox.
  ///
  /// In en, this message translates to:
  /// **'This is not a box. Tap a box tag.'**
  String get quickScanNeedBox;

  /// No description provided for @quickScanNeedAnchor.
  ///
  /// In en, this message translates to:
  /// **'This is not an anchor. Tap an anchor tag.'**
  String get quickScanNeedAnchor;

  /// No description provided for @searchFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish search'**
  String get searchFinish;

  /// No description provided for @searchUnknownTag.
  ///
  /// In en, this message translates to:
  /// **'unknown tag'**
  String get searchUnknownTag;

  /// No description provided for @searchBingo.
  ///
  /// In en, this message translates to:
  /// **'Bingo'**
  String get searchBingo;

  /// No description provided for @searchHot.
  ///
  /// In en, this message translates to:
  /// **'Hot'**
  String get searchHot;

  /// No description provided for @searchWarm.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get searchWarm;

  /// No description provided for @searchCold.
  ///
  /// In en, this message translates to:
  /// **'Cold'**
  String get searchCold;

  /// No description provided for @searchMiss.
  ///
  /// In en, this message translates to:
  /// **'Miss'**
  String get searchMiss;

  /// No description provided for @nfcDisabled.
  ///
  /// In en, this message translates to:
  /// **'NFC is off. Turn it on in the phone settings.'**
  String get nfcDisabled;

  /// Text in the top bar instead of the current mode when NFC is off or not supported
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get nfcStatusUnavailable;

  /// Current scan mode in the top bar: normal scanning
  ///
  /// In en, this message translates to:
  /// **'Scanning'**
  String get nfcModeScanning;

  /// Current scan mode in the top bar: bingo search
  ///
  /// In en, this message translates to:
  /// **'Bingo'**
  String get nfcModeBingo;

  /// Current scan mode in the top bar: defining anchor neighbors
  ///
  /// In en, this message translates to:
  /// **'Defining neighbors'**
  String get nfcModeNeighbors;

  /// Current scan mode in the top bar: quick selection of a card field
  ///
  /// In en, this message translates to:
  /// **'Binding'**
  String get nfcModeBinding;

  /// Card status line: the entity's NFC tag UID.
  ///
  /// In en, this message translates to:
  /// **'Tag: {uid}'**
  String nfcTagValue(String uid);

  /// Card status line when the entity has no NFC tag.
  ///
  /// In en, this message translates to:
  /// **'No tag set'**
  String get nfcTagAbsent;

  /// Button that starts scanning a tag to assign it to the entity.
  ///
  /// In en, this message translates to:
  /// **'Set tag'**
  String get nfcTagInstall;

  /// Current scan mode in the top bar: assigning a tag to the entity.
  ///
  /// In en, this message translates to:
  /// **'Setting tag'**
  String get nfcTagInstallMode;

  /// Card status line while waiting for a tag to be scanned.
  ///
  /// In en, this message translates to:
  /// **'Hold a tag to the phone'**
  String get nfcTagInstallPrompt;

  /// Snackbar after a tag is assigned to the entity.
  ///
  /// In en, this message translates to:
  /// **'Tag set'**
  String get nfcTagInstalled;

  /// Message when the scanned tag is already assigned to this entity.
  ///
  /// In en, this message translates to:
  /// **'Tag already set'**
  String get nfcTagAlreadyInstalled;

  /// Snackbar after a tag is removed from the entity.
  ///
  /// In en, this message translates to:
  /// **'Tag removed'**
  String get nfcTagRemoved;

  /// Title of the confirmation dialog that moves a tag from another entity.
  ///
  /// In en, this message translates to:
  /// **'Move tag?'**
  String get nfcTagMoveTitle;

  /// Confirmation when a tag from another box is assigned to this box.
  ///
  /// In en, this message translates to:
  /// **'This tag is already bound to box \"{owner}\". Move the binding to this box \"{target}\"?'**
  String nfcTagMoveFromBox(String owner, String target);

  /// Confirmation when a tag from another anchor is assigned to this anchor.
  ///
  /// In en, this message translates to:
  /// **'This tag is already bound to anchor \"{owner}\". Move the binding to this anchor \"{target}\"?'**
  String nfcTagMoveFromAnchor(String owner, String target);

  /// Warning in the tag transfer dialog when the target already has a tag.
  ///
  /// In en, this message translates to:
  /// **'The current tag \"{uid}\" will be removed.'**
  String nfcTagMoveRemovesCurrent(String uid);

  /// Confirm button in the tag transfer dialog.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get nfcTagMoveConfirm;

  /// Refusal when a tag owned by an anchor is scanned in a box card.
  ///
  /// In en, this message translates to:
  /// **'A box cannot be assigned an anchor tag.'**
  String get nfcTagWrongTypeBox;

  /// Refusal when a tag owned by a box is scanned in an anchor card.
  ///
  /// In en, this message translates to:
  /// **'An anchor cannot be assigned a box tag.'**
  String get nfcTagWrongTypeAnchor;

  /// Title of the screen that lists saved NFC tags.
  ///
  /// In en, this message translates to:
  /// **'Choose tag'**
  String get pickTagTitle;

  /// Item in the tag picker that removes the current tag.
  ///
  /// In en, this message translates to:
  /// **'No tag'**
  String get nfcTagNone;

  /// Hint in the tag picker when no saved tags of this type exist.
  ///
  /// In en, this message translates to:
  /// **'No saved tags. Set a new one by scanning.'**
  String get nfcTagPickerEmpty;

  /// No description provided for @neighborsStart.
  ///
  /// In en, this message translates to:
  /// **'Start defining neighbors'**
  String get neighborsStart;

  /// No description provided for @neighborsFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish defining neighbors'**
  String get neighborsFinish;

  /// Button on the neighbors screen that opens the anchor picker to add a neighbor without scanning
  ///
  /// In en, this message translates to:
  /// **'Add neighbor'**
  String get neighborsAdd;

  /// Choice for an unknown tag in neighbor scanning mode: create an anchor with this NFC code and add it as a neighbor
  ///
  /// In en, this message translates to:
  /// **'Create anchor and add as neighbor'**
  String get neighborsCreateAnchor;

  /// Tooltip for the button that toggles a neighbor's session mark between question and check
  ///
  /// In en, this message translates to:
  /// **'Change mark'**
  String get neighborsToggleStatus;

  /// No description provided for @neighborsLogAnchorConfirmed.
  ///
  /// In en, this message translates to:
  /// **'anchor \"{name}\" — confirmed ✓'**
  String neighborsLogAnchorConfirmed(String name);

  /// No description provided for @neighborsLogAnchorAdded.
  ///
  /// In en, this message translates to:
  /// **'anchor \"{name}\" — added +'**
  String neighborsLogAnchorAdded(String name);

  /// No description provided for @neighborsLogBoxConfirmed.
  ///
  /// In en, this message translates to:
  /// **'box \"{box}\" → anchor \"{anchor}\" — confirmed ✓'**
  String neighborsLogBoxConfirmed(String box, String anchor);

  /// No description provided for @neighborsLogBoxAdded.
  ///
  /// In en, this message translates to:
  /// **'box \"{box}\" → anchor \"{anchor}\" — added +'**
  String neighborsLogBoxAdded(String box, String anchor);

  /// No description provided for @neighborsLogBoxWithoutAnchor.
  ///
  /// In en, this message translates to:
  /// **'box \"{name}\" — no anchor'**
  String neighborsLogBoxWithoutAnchor(String name);

  /// No description provided for @neighborsLogUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown tag — (not applicable)'**
  String get neighborsLogUnknown;

  /// No description provided for @neighborsLogSelfAnchor.
  ///
  /// In en, this message translates to:
  /// **'anchor \"{name}\" — reading itself (not applicable)'**
  String neighborsLogSelfAnchor(String name);

  /// No description provided for @neighborsLogSelfBox.
  ///
  /// In en, this message translates to:
  /// **'box \"{box}\" → anchor \"{anchor}\" — reading itself (not applicable)'**
  String neighborsLogSelfBox(String box, String anchor);

  /// No description provided for @neighborsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove neighbor?'**
  String get neighborsDeleteTitle;

  /// No description provided for @neighborsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from the neighbors?'**
  String neighborsDeleteMessage(String name);

  /// No description provided for @neighborsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get neighborsDeleteConfirm;

  /// Section header for catalog backup actions on the settings screen.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupSection;

  /// Action that creates a backup file and asks where to save it.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get backupExportTitle;

  /// Title of the export dialog while the backup archive is being prepared.
  ///
  /// In en, this message translates to:
  /// **'Exporting data…'**
  String get backupExportProgressTitle;

  /// Title of the export dialog after the archive has been created.
  ///
  /// In en, this message translates to:
  /// **'Export results'**
  String get backupExportResultTitle;

  /// Explanation of the export action.
  ///
  /// In en, this message translates to:
  /// **'Save data and photos to an archive'**
  String get backupExportSubtitle;

  /// Action that picks a backup file and replaces the catalog.
  ///
  /// In en, this message translates to:
  /// **'Import data'**
  String get backupImportTitle;

  /// Explanation of the import action.
  ///
  /// In en, this message translates to:
  /// **'Replace the current data from an .asl file'**
  String get backupImportSubtitle;

  /// Progress text while the backup archive is being built.
  ///
  /// In en, this message translates to:
  /// **'Preparing archive…'**
  String get backupExportPreparing;

  /// Progress of adding photos to the archive.
  ///
  /// In en, this message translates to:
  /// **'Photos: {done} of {total}'**
  String backupExportProgress(int done, int total);

  /// Summary shown after the backup archive has been saved.
  ///
  /// In en, this message translates to:
  /// **'Archive ready. Anchors: {anchors}, boxes: {boxes}, items: {items}, photos: {photos}.'**
  String backupExportSummary(int anchors, int boxes, int items, int photos);

  /// Name of the saved backup file.
  ///
  /// In en, this message translates to:
  /// **'File: {name}'**
  String backupExportFile(String name);

  /// Human-readable location where the backup file was saved.
  ///
  /// In en, this message translates to:
  /// **'Location: {location}'**
  String backupExportLocation(String location);

  /// Warning line when some photo files could not be read for export.
  ///
  /// In en, this message translates to:
  /// **'Photos that could not be included: {count}'**
  String backupExportSkipped(int count);

  /// Title of the confirmation dialog before import.
  ///
  /// In en, this message translates to:
  /// **'Replace data?'**
  String get backupImportConfirmTitle;

  /// Counts of the catalog that will be replaced.
  ///
  /// In en, this message translates to:
  /// **'Current data: anchors {anchors}, boxes {boxes}, items {items}, photos {photos}.'**
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  );

  /// Counts of the catalog stored in the selected archive.
  ///
  /// In en, this message translates to:
  /// **'Archive: anchors {anchors}, boxes {boxes}, items {items}, photos {photos}.'**
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  );

  /// Confirmation button that starts the catalog import.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get backupImportConfirmReplace;

  /// Progress of importing photos from the archive.
  ///
  /// In en, this message translates to:
  /// **'Importing photo {done} of {total}…'**
  String backupImportProgress(int done, int total);

  /// Indeterminate progress text when the archive has no photos.
  ///
  /// In en, this message translates to:
  /// **'Importing data…'**
  String get backupImportProcessing;

  /// Summary shown after the import completed.
  ///
  /// In en, this message translates to:
  /// **'Data imported. Anchors: {anchors}, boxes: {boxes}, items: {items}, photos: {photos}.'**
  String backupImportSummary(int anchors, int boxes, int items, int photos);

  /// How many references were repaired by the import.
  ///
  /// In en, this message translates to:
  /// **'Fixed references: {count}'**
  String backupImportRepairs(int count);

  /// Title of the error dialog when export could not be completed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get backupExportFailedTitle;

  /// Title of the export dialog when the user cancels the save dialog.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled'**
  String get backupExportCancelledTitle;

  /// Title of the error dialog when import could not be completed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get backupImportFailedTitle;

  /// Import error: the selected file cannot be decoded as a backup archive.
  ///
  /// In en, this message translates to:
  /// **'The file is not a valid backup file or is damaged.'**
  String get backupErrorDamaged;

  /// Import error: the archive format version is not supported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported backup format version.'**
  String get backupErrorUnsupported;

  /// Import error: data.json is missing or malformed.
  ///
  /// In en, this message translates to:
  /// **'The backup file does not contain valid data.'**
  String get backupErrorInvalid;

  /// Import error: the selected file has an extension other than the app's backup extension.
  ///
  /// In en, this message translates to:
  /// **'Select a backup file with the .asl extension.'**
  String get backupErrorWrongExtension;

  /// Import error: a referenced photo file is absent from the backup archive.
  ///
  /// In en, this message translates to:
  /// **'The backup file is missing photos listed in its data.'**
  String get backupErrorPhotoMissing;

  /// Import error: a photo could not be converted to the database storage mode.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare a photo for the current storage mode.'**
  String get backupErrorPhotoEncode;

  /// Import error: the archive file could not be read.
  ///
  /// In en, this message translates to:
  /// **'Could not read the backup file.'**
  String get backupErrorRead;

  /// Import error: the catalog or a photo file could not be written.
  ///
  /// In en, this message translates to:
  /// **'Could not write the data.'**
  String get backupErrorWrite;

  /// Message when the user cancels the system save dialog.
  ///
  /// In en, this message translates to:
  /// **'Saving was cancelled. The file was not saved.'**
  String get backupErrorSaveCancelled;

  /// Message when the backup file could not be saved to the chosen location.
  ///
  /// In en, this message translates to:
  /// **'Could not save the backup file.'**
  String get backupErrorSaveFailed;

  /// Root name for the device's internal storage in the export result.
  ///
  /// In en, this message translates to:
  /// **'Internal storage'**
  String get backupLocationInternal;

  /// Root name for a removable storage card in the export result.
  ///
  /// In en, this message translates to:
  /// **'SD card'**
  String get backupLocationSdCard;

  /// Root name for the Downloads provider in the export result.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get backupLocationDownloads;

  /// Fallback name for a save location whose provider could not be named.
  ///
  /// In en, this message translates to:
  /// **'Chosen location'**
  String get backupLocationChosen;

  /// Fallback error message for backup operations.
  ///
  /// In en, this message translates to:
  /// **'Unexpected error.'**
  String get backupErrorUnknown;

  /// Banner shown when the catalog could not be saved.
  ///
  /// In en, this message translates to:
  /// **'Could not save changes. Check free space and try again.'**
  String get saveFailed;

  /// Action button that retries the failed catalog save.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Settings item that shows and changes the folder for backup files.
  ///
  /// In en, this message translates to:
  /// **'Backup folder'**
  String get backupFolderTitle;

  /// Shown when no backup folder has been chosen yet.
  ///
  /// In en, this message translates to:
  /// **'Not selected'**
  String get backupFolderNotChosen;

  /// Action that opens the folder picker for backups.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get backupFolderChange;

  /// No description provided for @backupFolderChangeMenu.
  ///
  /// In en, this message translates to:
  /// **'Change folder…'**
  String get backupFolderChangeMenu;

  /// Title of the explanation before choosing a backup folder.
  ///
  /// In en, this message translates to:
  /// **'Backup folder'**
  String get backupFolderChooseTitle;

  /// Explains where backup files will be saved.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder for backups.'**
  String get backupFolderChoosePrompt;

  /// Button that opens the system folder picker.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get backupFolderChooseAction;

  /// Alternative export action that opens the system Save as dialog.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get backupExportSaveAs;

  /// Short description of the most recent successful export.
  ///
  /// In en, this message translates to:
  /// **'Last export: {date} · {file}'**
  String backupLastExport(String date, String file);

  /// Shown when access to the chosen backup folder was lost.
  ///
  /// In en, this message translates to:
  /// **'The backup folder is unavailable. Choose another folder.'**
  String get backupErrorFolderUnavailable;

  /// Shown when the list of backup files could not be read.
  ///
  /// In en, this message translates to:
  /// **'Could not read the backup folder.'**
  String get backupErrorFolderRead;

  /// Title of the dialog that lists .asl files in the backup folder.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup file'**
  String get backupImportPickerTitle;

  /// Action that lets the user pick another folder for import.
  ///
  /// In en, this message translates to:
  /// **'Another folder…'**
  String get backupImportFolderOther;

  /// Action that opens the folder picker when no import folder is set.
  ///
  /// In en, this message translates to:
  /// **'Choose folder…'**
  String get backupImportChooseFolder;

  /// Prompt shown in the import picker before a folder is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder that contains .asl files.'**
  String get backupImportFolderPrompt;

  /// Shown when the chosen folder has no backup files.
  ///
  /// In en, this message translates to:
  /// **'There are no .asl files in this folder.'**
  String get backupImportEmptyFolder;

  /// Progress text while the selected backup file is being checked.
  ///
  /// In en, this message translates to:
  /// **'Checking the archive…'**
  String get backupImportInspecting;

  /// Progress text while the system folder picker is open.
  ///
  /// In en, this message translates to:
  /// **'Choosing a folder…'**
  String get backupImportChoosingFolder;

  /// Human-readable size of a backup file.
  ///
  /// In en, this message translates to:
  /// **'{value} {unit}'**
  String backupFileSize(String value, String unit);

  /// Short byte unit for file size.
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get backupSizeBytes;

  /// Short kilobyte unit for file size.
  ///
  /// In en, this message translates to:
  /// **'KB'**
  String get backupSizeKb;

  /// Short megabyte unit for file size.
  ///
  /// In en, this message translates to:
  /// **'MB'**
  String get backupSizeMb;

  /// Short gigabyte unit for file size.
  ///
  /// In en, this message translates to:
  /// **'GB'**
  String get backupSizeGb;

  /// Action that deletes all catalog entities, tags and database photos.
  ///
  /// In en, this message translates to:
  /// **'Clear catalog'**
  String get backupClearTitle;

  /// Explanation of the clear catalog action.
  ///
  /// In en, this message translates to:
  /// **'Delete all entities, tags and photos from the database'**
  String get backupClearSubtitle;

  /// Shown when the clear catalog action is disabled because there is nothing to delete.
  ///
  /// In en, this message translates to:
  /// **'The catalog is already empty'**
  String get backupClearEmptySubtitle;

  /// Title of the clear catalog confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Clear the catalog?'**
  String get backupClearConfirmTitle;

  /// Warning that lists the data to be deleted and what remains.
  ///
  /// In en, this message translates to:
  /// **'All data will be deleted: anchors — {anchors}, boxes — {boxes}, items — {items}, tags — {tags}, photos in the database — {photos}.\n\nPhoto files on disk will remain.\nThis action cannot be undone.'**
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  );

  /// Confirmation button for clearing the catalog.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get backupClearConfirmAction;

  /// Snackbar shown after the catalog was cleared.
  ///
  /// In en, this message translates to:
  /// **'Catalog cleared'**
  String get backupClearDone;

  /// Snackbar shown when clearing the catalog failed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear the catalog.'**
  String get backupClearFailed;

  /// No description provided for @backupFolderDefaultSuffix.
  ///
  /// In en, this message translates to:
  /// **' (default)'**
  String get backupFolderDefaultSuffix;

  /// No description provided for @backupLastExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Last export'**
  String get backupLastExportTitle;

  /// No description provided for @backupLastExportNone.
  ///
  /// In en, this message translates to:
  /// **'No backups yet. Create the first one.'**
  String get backupLastExportNone;

  /// No description provided for @backupDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get backupDetails;

  /// No description provided for @backupShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get backupShare;

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get backupDone;

  /// No description provided for @backupBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backupBack;

  /// No description provided for @backupContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get backupContinue;

  /// No description provided for @backupOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get backupOr;

  /// No description provided for @backupEmptyExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Catalog is empty'**
  String get backupEmptyExportTitle;

  /// No description provided for @backupEmptyExportBody.
  ///
  /// In en, this message translates to:
  /// **'The backup will be empty: there is no data to save.'**
  String get backupEmptyExportBody;

  /// No description provided for @backupExportToFolder.
  ///
  /// In en, this message translates to:
  /// **'To folder {folder}'**
  String backupExportToFolder(String folder);

  /// No description provided for @backupFolderReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get backupFolderReset;

  /// No description provided for @backupFolderResetDone.
  ///
  /// In en, this message translates to:
  /// **'Default folder selected'**
  String get backupFolderResetDone;

  /// No description provided for @backupResultsDone.
  ///
  /// In en, this message translates to:
  /// **'Export completed'**
  String get backupResultsDone;

  /// No description provided for @backupFileField.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get backupFileField;

  /// No description provided for @backupLocationField.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get backupLocationField;

  /// No description provided for @backupSizeField.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get backupSizeField;

  /// No description provided for @backupVersionField.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get backupVersionField;

  /// No description provided for @backupWhatsIncluded.
  ///
  /// In en, this message translates to:
  /// **'What\'s in the file'**
  String get backupWhatsIncluded;

  /// No description provided for @backupVersionValue.
  ///
  /// In en, this message translates to:
  /// **'{appName} {version}, format {format}'**
  String backupVersionValue(String appName, String version, int format);

  /// No description provided for @backupPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'The .asl file is not encrypted: other apps can read it.'**
  String get backupPrivacyNote;

  /// No description provided for @backupJournalTitle.
  ///
  /// In en, this message translates to:
  /// **'Export journal'**
  String get backupJournalTitle;

  /// No description provided for @backupJournalOpen.
  ///
  /// In en, this message translates to:
  /// **'Full journal'**
  String get backupJournalOpen;

  /// No description provided for @backupJournalEmpty.
  ///
  /// In en, this message translates to:
  /// **'The journal is empty'**
  String get backupJournalEmpty;

  /// No description provided for @backupArchiveCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup from {date}'**
  String backupArchiveCreated(String date);

  /// No description provided for @backupFileFound.
  ///
  /// In en, this message translates to:
  /// **'File found'**
  String get backupFileFound;

  /// No description provided for @backupTimeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get backupTimeJustNow;

  /// No description provided for @backupTimeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 minute ago} other{{count} minutes ago}}'**
  String backupTimeMinutesAgo(int count);

  /// No description provided for @backupTimeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 hour ago} other{{count} hours ago}}'**
  String backupTimeHoursAgo(int count);

  /// No description provided for @backupTimeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day ago} other{{count} days ago}}'**
  String backupTimeDaysAgo(int count);

  /// No description provided for @backupAnchorsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{anchor} other{anchors}}'**
  String backupAnchorsLabel(int count);

  /// No description provided for @backupBoxesLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{box} other{boxes}}'**
  String backupBoxesLabel(int count);

  /// No description provided for @backupItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{item} other{items}}'**
  String backupItemsLabel(int count);

  /// No description provided for @backupPhotosLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{photo} other{photos}}'**
  String backupPhotosLabel(int count);

  /// No description provided for @backupTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{tag} other{tags}}'**
  String backupTagsLabel(int count);

  /// No description provided for @backupNfcLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{NFC tag} other{NFC tags}}'**
  String backupNfcLabel(int count);

  /// No description provided for @backupCategoryAnchors.
  ///
  /// In en, this message translates to:
  /// **'Anchors'**
  String get backupCategoryAnchors;

  /// No description provided for @backupCategoryBoxes.
  ///
  /// In en, this message translates to:
  /// **'Boxes'**
  String get backupCategoryBoxes;

  /// No description provided for @backupCategoryItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get backupCategoryItems;

  /// No description provided for @backupCategoryPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get backupCategoryPhotos;

  /// No description provided for @backupStaleSinceChanged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Changed since then: {signed} item} other{Changed since then: {signed} items}}'**
  String backupStaleSinceChanged(int count, String signed);

  /// No description provided for @backupSkippedPhotosWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 photo was not included: files are unavailable} other{{count} photos were not included: files are unavailable}}'**
  String backupSkippedPhotosWarning(int count);

  /// No description provided for @backupErrorMarkerMissing.
  ///
  /// In en, this message translates to:
  /// **'The archive does not contain the backup marker file.'**
  String get backupErrorMarkerMissing;

  /// No description provided for @backupErrorFileMissing.
  ///
  /// In en, this message translates to:
  /// **'The file was not found: it may have been moved or deleted.'**
  String get backupErrorFileMissing;

  /// No description provided for @backupFolderFallbackNotice.
  ///
  /// In en, this message translates to:
  /// **'The selected folder is unavailable. The copy was saved to Documents/antresol.'**
  String get backupFolderFallbackNotice;

  /// No description provided for @backupImportSourcePrompt.
  ///
  /// In en, this message translates to:
  /// **'Where should the data come from? The current catalog will be replaced.'**
  String get backupImportSourcePrompt;

  /// No description provided for @backupImportFromThisFile.
  ///
  /// In en, this message translates to:
  /// **'Import from this file'**
  String get backupImportFromThisFile;

  /// No description provided for @backupImportOtherFile.
  ///
  /// In en, this message translates to:
  /// **'Choose another file…'**
  String get backupImportOtherFile;

  /// No description provided for @backupImportOtherFileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Opens the Documents/antresol folder'**
  String get backupImportOtherFileSubtitle;

  /// No description provided for @backupRecentCopies.
  ///
  /// In en, this message translates to:
  /// **'Recent copies'**
  String get backupRecentCopies;

  /// No description provided for @backupImportConfirmPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Import confirmation'**
  String get backupImportConfirmPageTitle;

  /// No description provided for @backupImportTableNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get backupImportTableNow;

  /// No description provided for @backupImportTableFile.
  ///
  /// In en, this message translates to:
  /// **'In the file'**
  String get backupImportTableFile;

  /// No description provided for @backupImportReplaceWarning.
  ///
  /// In en, this message translates to:
  /// **'The current data will be replaced completely. Import cannot be undone.'**
  String get backupImportReplaceWarning;

  /// No description provided for @backupImportSafety.
  ///
  /// In en, this message translates to:
  /// **'Save current data first'**
  String get backupImportSafety;

  /// No description provided for @backupImportSafetySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save the current catalog to a new backup before importing'**
  String get backupImportSafetySubtitle;

  /// No description provided for @backupImportStart.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get backupImportStart;

  /// No description provided for @backupImportSafetyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the current data. Import cancelled.'**
  String get backupImportSafetyFailed;

  /// No description provided for @backupImportSafetyProgress.
  ///
  /// In en, this message translates to:
  /// **'Saving current data…'**
  String get backupImportSafetyProgress;

  /// No description provided for @backupToCatalog.
  ///
  /// In en, this message translates to:
  /// **'To catalog'**
  String get backupToCatalog;

  /// No description provided for @contentsBoxesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} box} other{{count} boxes}}'**
  String contentsBoxesCount(int count);

  /// No description provided for @contentsItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} other{{count} items}}'**
  String contentsItemsCount(int count);

  /// No description provided for @contentsEmptyBox.
  ///
  /// In en, this message translates to:
  /// **'No items in this box yet'**
  String get contentsEmptyBox;

  /// No description provided for @contentsEmptyAnchor.
  ///
  /// In en, this message translates to:
  /// **'No items at this anchor yet'**
  String get contentsEmptyAnchor;

  /// No description provided for @contentsEmptyFilter.
  ///
  /// In en, this message translates to:
  /// **'No items match the selected tags'**
  String get contentsEmptyFilter;

  /// No description provided for @hapticsDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Vibration diagnostics'**
  String get hapticsDiagnosticsTitle;

  /// No description provided for @hapticsDiagnosticsNote.
  ///
  /// In en, this message translates to:
  /// **'Raw vibration patterns without NFC or search logic'**
  String get hapticsDiagnosticsNote;

  /// No description provided for @hapticsExplicitAmplitude.
  ///
  /// In en, this message translates to:
  /// **'Explicit amplitude 255'**
  String get hapticsExplicitAmplitude;

  /// No description provided for @hapticsUsage.
  ///
  /// In en, this message translates to:
  /// **'AudioAttributes usage'**
  String get hapticsUsage;

  /// No description provided for @hapticsUsageDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get hapticsUsageDefault;

  /// No description provided for @hapticsUsageAlarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get hapticsUsageAlarm;

  /// No description provided for @hapticsUsageNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get hapticsUsageNotification;

  /// No description provided for @hapticsUsageAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get hapticsUsageAccessibility;

  /// No description provided for @hapticsCancelBefore.
  ///
  /// In en, this message translates to:
  /// **'Cancel vibration before playing'**
  String get hapticsCancelBefore;

  /// No description provided for @hapticsPatternTick.
  ///
  /// In en, this message translates to:
  /// **'30 ms'**
  String get hapticsPatternTick;

  /// No description provided for @hapticsPatternLong.
  ///
  /// In en, this message translates to:
  /// **'1000 ms'**
  String get hapticsPatternLong;

  /// No description provided for @hapticsPatternDouble.
  ///
  /// In en, this message translates to:
  /// **'2 × 200 ms, pause 400 ms'**
  String get hapticsPatternDouble;

  /// No description provided for @hapticsPatternTriple.
  ///
  /// In en, this message translates to:
  /// **'3 × 200 ms, pause 200 ms'**
  String get hapticsPatternTriple;

  /// No description provided for @hapticsStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get hapticsStop;

  /// No description provided for @hapticsNoVibrator.
  ///
  /// In en, this message translates to:
  /// **'This device has no vibrator'**
  String get hapticsNoVibrator;

  /// No description provided for @hapticsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read vibrator capabilities'**
  String get hapticsLoadError;

  /// No description provided for @hapticsPlayError.
  ///
  /// In en, this message translates to:
  /// **'Could not start vibration'**
  String get hapticsPlayError;

  /// Tooltip and accessibility label for the button that returns to the main screen.
  ///
  /// In en, this message translates to:
  /// **'Go to main screen'**
  String get homeAction;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'be',
    'de',
    'en',
    'es',
    'fr',
    'kk',
    'ru',
    'uk',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'be':
      return AppLocalizationsBe();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'kk':
      return AppLocalizationsKk();
    case 'ru':
      return AppLocalizationsRu();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
