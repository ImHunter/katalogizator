import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'proto_localizations_en.dart';
import 'proto_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ProtoLocalizations
/// returned by `ProtoLocalizations.of(context)`.
///
/// Applications need to include `ProtoLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/proto_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ProtoLocalizations.localizationsDelegates,
///   supportedLocales: ProtoLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the ProtoLocalizations.supportedLocales
/// property.
abstract class ProtoLocalizations {
  ProtoLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ProtoLocalizations of(BuildContext context) {
    return Localizations.of<ProtoLocalizations>(context, ProtoLocalizations)!;
  }

  static const LocalizationsDelegate<ProtoLocalizations> delegate =
      _ProtoLocalizationsDelegate();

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

  /// Application title in the prototype.
  ///
  /// In en, this message translates to:
  /// **'Katalogizator — prototype'**
  String get protoTitle;

  /// Toast for stubbed actions.
  ///
  /// In en, this message translates to:
  /// **'Did action: {action}'**
  String stubDone(String action);

  /// No description provided for @stubNeighbors.
  ///
  /// In en, this message translates to:
  /// **'Neighbors'**
  String get stubNeighbors;

  /// No description provided for @stubToBox.
  ///
  /// In en, this message translates to:
  /// **'Make box'**
  String get stubToBox;

  /// No description provided for @stubToAnchor.
  ///
  /// In en, this message translates to:
  /// **'Make anchor'**
  String get stubToAnchor;

  /// No description provided for @stubFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get stubFind;

  /// No description provided for @stubBind.
  ///
  /// In en, this message translates to:
  /// **'Bind'**
  String get stubBind;
}

class _ProtoLocalizationsDelegate
    extends LocalizationsDelegate<ProtoLocalizations> {
  const _ProtoLocalizationsDelegate();

  @override
  Future<ProtoLocalizations> load(Locale locale) {
    return SynchronousFuture<ProtoLocalizations>(
      lookupProtoLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_ProtoLocalizationsDelegate old) => false;
}

ProtoLocalizations lookupProtoLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return ProtoLocalizationsEn();
    case 'ru':
      return ProtoLocalizationsRu();
  }

  throw FlutterError(
    'ProtoLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
