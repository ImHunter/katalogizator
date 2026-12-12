import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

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
    Locale('en'),
    Locale('ru'),
  ];

  /// Application name shown in the task switcher and app bar.
  ///
  /// In en, this message translates to:
  /// **'Cataloger'**
  String get appTitle;

  /// Title of the main list screen.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsTitle;

  /// Headline shown when the catalog is empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get itemsEmpty;

  /// Secondary text under the empty state headline.
  ///
  /// In en, this message translates to:
  /// **'Tap the button below to add your first item.'**
  String get itemsEmptyHint;

  /// Button that opens the item editor for a new item.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// Screen title when editing an existing item.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editItem;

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

  /// Title of the confirmation dialog before deleting an item.
  ///
  /// In en, this message translates to:
  /// **'Delete item?'**
  String get deleteItemTitle;

  /// Body of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed permanently.'**
  String deleteItemMessage(String name);

  /// Label of the required name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// No description provided for @nameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: The Hobbit'**
  String get nameHint;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteLabel;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional details'**
  String get noteHint;

  /// Validation message for empty required fields.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get requiredField;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchHint;

  /// Shown when the search query returns nothing.
  ///
  /// In en, this message translates to:
  /// **'No matches found'**
  String get noResults;

  /// Number of items in the catalog, pluralized.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items} =1{1 item} other{{count} items}}'**
  String itemCount(int count);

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

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageRussian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get languageRussian;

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

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// Shows the application version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @catalogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by syllables'**
  String get catalogSearchHint;

  /// No description provided for @catalogFilterTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get catalogFilterTags;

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

  /// No description provided for @itemDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get itemDescriptionHint;

  /// No description provided for @itemNoBox.
  ///
  /// In en, this message translates to:
  /// **'No box'**
  String get itemNoBox;

  /// No description provided for @entityAddDescription.
  ///
  /// In en, this message translates to:
  /// **'add description'**
  String get entityAddDescription;

  /// No description provided for @entityNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get entityNoPhoto;

  /// No description provided for @photoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get photoAdd;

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
  /// **'The photo will be deleted permanently.'**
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

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete?'**
  String get deleteTitle;

  /// Entity deletion confirmation.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be deleted permanently.'**
  String deleteMessage(String name);

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteConfirm;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
