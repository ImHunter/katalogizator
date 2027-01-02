// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Belarusian (`be`).
class AppLocalizationsBe extends AppLocalizations {
  AppLocalizationsBe([String locale = 'be']) : super(locale);

  @override
  String get appTitle => 'Антресоль';

  @override
  String get addItem => 'Дадаць рэч';

  @override
  String get addBox => 'Дадаць каробку';

  @override
  String get addAnchor => 'Дадаць якар';

  @override
  String get save => 'Захаваць';

  @override
  String get cancel => 'Скасаваць';

  @override
  String get delete => 'Выдаліць';

  @override
  String get nameLabel => 'Назва';

  @override
  String get choose => 'Выбраць';

  @override
  String get settingsTitle => 'Настройкі';

  @override
  String get languageSection => 'Мова';

  @override
  String get languageSystem => 'Як у сістэме';

  @override
  String get themeSection => 'Афармленне';

  @override
  String get themeSystem => 'Як у сістэме';

  @override
  String get themeLight => 'Светлае';

  @override
  String get themeDark => 'Цёмнае';

  @override
  String get scanSection => 'Сканаванне';

  @override
  String get scanFeedbackTitle => 'Адгук сканаванняў';

  @override
  String get scanFeedbackNote =>
      'Кароткая вібрацыя пацвярджае чытанне меткі. Візуальныя падказкі застаюцца.';

  @override
  String get scanRepeat => 'паўтор';

  @override
  String get aboutSection => 'Аб праграме';

  @override
  String get whatsNewTitle => 'Што новага';

  @override
  String get whatsNewLoadError => 'Не ўдалося загрузіць гісторыю змен';

  @override
  String get privacyPolicyTitle => 'Палітыка прыватнасці';

  @override
  String get privacyPolicyLoadError =>
      'Не ўдалося загрузіць палітыку прыватнасці';

  @override
  String versionLabel(String version) {
    return 'Версія $version';
  }

  @override
  String get catalogSearchHint => 'Пошук па каталогу';

  @override
  String get catalogWithoutAnchor => 'Без якара';

  @override
  String get catalogWithoutBox => 'Без каробкі';

  @override
  String get catalogEmpty => 'Каталог пусты';

  @override
  String get catalogEmptyHint => 'Дадайце рэч — яна з’явіцца тут.';

  @override
  String get catalogEmptyHintBox => 'Дадайце каробку — яна з’явіцца тут.';

  @override
  String get catalogEmptyHintAnchor => 'Дадайце якар — ён з’явіцца тут.';

  @override
  String get catalogNoResults => 'Нічога не знойдзена';

  @override
  String get catalogTitle => 'Каталог';

  @override
  String get itemNewTitle => 'Новая рэч';

  @override
  String get itemDescriptionLabel => 'Апісанне';

  @override
  String get itemNoBox => 'Рэч без каробкі';

  @override
  String get itemBoxField => 'Каробка';

  @override
  String get itemAnchorField => 'Якар';

  @override
  String get entityAddDescription => 'дадаць апісанне';

  @override
  String get entityKindItem => 'Рэч';

  @override
  String get entityKindBox => 'Каробка';

  @override
  String get entityKindAnchor => 'Якар';

  @override
  String get entityDeleteItem => 'Выдаліць рэч';

  @override
  String get entityDeleteBox => 'Выдаліць каробку';

  @override
  String get entityDeleteAnchor => 'Выдаліць якар';

  @override
  String get entityNoPhoto => 'Няма фота';

  @override
  String get photoMakeDefault => 'Зрабіць галоўным';

  @override
  String get photoReplace => 'Замяніць';

  @override
  String get photoComingSoon => 'Рэдагаванне фота з’явіцца пазней';

  @override
  String get photoDelete => 'Выдаліць фота';

  @override
  String get photoDeleteTitle => 'Выдаліць фота?';

  @override
  String get photoDeleteMessage => 'Фота будзе выдалена.';

  @override
  String get entityOpenCard => 'Адкрыць картку';

  @override
  String get entityOpenCatalog => 'Адкрыць каталог';

  @override
  String get entityDeleted => 'Выдалена';

  @override
  String get quickScanBound => 'Прывязка зменена';

  @override
  String get undo => 'Адмяніць';

  @override
  String get entityNoAnchor => 'Без якара';

  @override
  String anchorNeighbors(int count) {
    return 'Суседзяў: $count';
  }

  @override
  String get entityToBox => 'Зрабіць каробкай';

  @override
  String get entityToBoxTitle => 'Зрабіць каробкай?';

  @override
  String get entityToBoxMessage =>
      'Якар перастане быць якарам: фота будуць выдалены, суседзі страцяць сувязь, каробкі застануцца без якара, а рэчы на якары страцяць прывязку.';

  @override
  String get entityToBoxDone => 'Цяпер гэта каробка';

  @override
  String get entityToAnchor => 'Зрабіць якарам';

  @override
  String get entityToAnchorTitle => 'Зрабіць якарам?';

  @override
  String get entityToAnchorMessage =>
      'Каробка перастане быць каробкай: фота будуць выдалены, суседзяў не будзе, а яе рэчы страцяць прывязку.';

  @override
  String get entityToAnchorDone => 'Цяпер гэта якар';

  @override
  String get entityNeighbors => 'Суседзі';

  @override
  String get neighborsEmpty => 'Суседзяў пакуль няма';

  @override
  String get newBoxTitle => 'Новая каробка';

  @override
  String get newAnchorTitle => 'Новы якар';

  @override
  String get tagIsBox => 'Гэта каробка';

  @override
  String get tagIsAnchor => 'Гэта якар';

  @override
  String get tagSkip => 'Прапусціць';

  @override
  String get tagUnknownTitle => 'Невядомая метка';

  @override
  String get tagUnknownHint =>
      'Метка яшчэ ні да чаго не прывязаная. Выберыце, як апрацаваць новую метку.';

  @override
  String get tagKindBoxSubtitle => 'Стварыць новую або прывязаць да існуючай';

  @override
  String get tagKindAnchorSubtitle =>
      'Стварыць новы або прывязаць да існуючага';

  @override
  String get deleteTitle => 'Выдаліць?';

  @override
  String deleteMessage(String name) {
    return 'Выдаліць «$name»?';
  }

  @override
  String get deleteConfirm => 'Выдаліць';

  @override
  String get photoCaption => 'Подпіс да фота';

  @override
  String get photoStorageSection => 'Фота';

  @override
  String get photoStorageDatabase => 'У базе';

  @override
  String get photoStorageFileSystem => 'У файлах';

  @override
  String get photoStorageNote =>
      'Пры змене рэжыму ўсе фота канвертуюцца ў новае сховішча.';

  @override
  String get photoConversionTitle => 'Канвертацыя фота';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Канвертацыя фота: $done з $total…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Сканвертавана: $converted з $total. Памылак: $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'Не ўдалося захаваць каталог. Сканвертаваныя фота яшчэ не запісаны; зыходныя файлы захаваны.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity: $reason';
  }

  @override
  String get photoConversionErrorMissing => 'файл не знойдзены';

  @override
  String get photoConversionErrorEncode =>
      'не ўдалося прачытаць або сціснуць файл';

  @override
  String get photoConversionErrorWrite => 'не ўдалося запісаць файл';

  @override
  String get photoConversionErrorOther => 'памылка канвертацыі';

  @override
  String get close => 'Закрыць';

  @override
  String get photoSourceCamera => 'Камера';

  @override
  String get photoSourceGallery => 'Галерэя';

  @override
  String get photoAdd => 'Дадаць фота';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Фота: $count',
      many: 'Фота: $count',
      few: 'Фота: $count',
      one: 'Фота: 1',
      zero: 'Фота: (няма)',
    );
    return '$_temp0';
  }

  @override
  String get photoPickFailed => 'Не ўдалося дадаць фота';

  @override
  String get catalogOfBox => 'Каталог каробкі';

  @override
  String get catalogOfAnchor => 'Каталог якара';

  @override
  String get tagsTitle => 'Тэгі';

  @override
  String get tagsEmpty => 'Відаў тэгаў пакуль няма';

  @override
  String get addTagType => 'Новы від тэгаў';

  @override
  String get tagTypeColor => 'Колер';

  @override
  String get addTag => 'Новы тэг';

  @override
  String get tagsSection => 'Тэгі';

  @override
  String get editTags => 'Выбраць тэгі';

  @override
  String get noTags => 'Без тэгаў';

  @override
  String get deleteTagTypeTitle => 'Выдаліць від тэгаў?';

  @override
  String get deleteTagTypeMessage => 'Яго тэгі будуць зняты з усіх рэчаў.';

  @override
  String get deleteTagTitle => 'Выдаліць тэг?';

  @override
  String get deleteTagMessage => 'Тэг будзе зняты з усіх рэчаў.';

  @override
  String get rename => 'Перайменаваць';

  @override
  String get nameTaken => 'Такая назва ўжо ёсць';

  @override
  String get itemFind => 'Знайсці';

  @override
  String get pickBoxTitle => 'Выбраць каробку';

  @override
  String get pickAnchorTitle => 'Выбраць якар';

  @override
  String get pickNeighborTitle => 'Выбраць суседа';

  @override
  String pickNeighborFor(String name) {
    return 'Сусед для якара «$name»';
  }

  @override
  String get pickBoxSearchHint => 'Пошук па назве каробкі';

  @override
  String get pickAnchorSearchHint => 'Пошук па назве якара';

  @override
  String get quickScanBoxTooltip => 'Сканаваць каробку';

  @override
  String get quickScanAnchorTooltip => 'Сканаваць якар';

  @override
  String get quickScanNeedBox => 'Гэта не каробка. Прыкладзіце метку каробкі.';

  @override
  String get quickScanNeedAnchor => 'Гэта не якар. Прыкладзіце метку якара.';

  @override
  String get searchFinish => 'Завяршыць пошук';

  @override
  String get searchUnknownTag => 'невядомая метка';

  @override
  String get searchBingo => 'Бінга';

  @override
  String get searchHot => 'Горача';

  @override
  String get searchWarm => 'Цёпла';

  @override
  String get searchCold => 'Холадна';

  @override
  String get searchMiss => 'Прамах';

  @override
  String get nfcDisabled =>
      'NFC выключаны. Уключыце яго ў настройках тэлефона.';

  @override
  String get nfcStatusUnavailable => 'Недаступны';

  @override
  String get nfcModeScanning => 'Сканаванне';

  @override
  String get nfcModeBingo => 'Бінга';

  @override
  String get nfcModeNeighbors => 'Вызначэнне суседзяў';

  @override
  String get nfcModeBinding => 'Прывязка';

  @override
  String nfcTagValue(String uid) {
    return 'Метка: $uid';
  }

  @override
  String get nfcTagAbsent => 'Метка не зададзена';

  @override
  String get nfcTagInstall => 'Усталяваць';

  @override
  String get nfcTagInstallMode => 'Усталяванне меткі';

  @override
  String get nfcTagInstallPrompt => 'Прыкладзіце метку да тэлефона';

  @override
  String get nfcTagInstalled => 'Метка ўсталявана';

  @override
  String get nfcTagAlreadyInstalled => 'Метка ўжо ўсталявана';

  @override
  String get nfcTagRemoved => 'Метка знята';

  @override
  String get nfcTagMoveTitle => 'Перанесці метку?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'Метка ўжо прывязана да каробкі «$owner». Перанесці прывязку на гэтую каробку «$target»?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'Метка ўжо прывязана да якара «$owner». Перанесці прывязку на гэты якар «$target»?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'Бягучая метка «$uid» будзе знята.';
  }

  @override
  String get nfcTagMoveConfirm => 'Перанесці';

  @override
  String get nfcTagWrongTypeBox => 'Каробцы нельга прызначыць метку якара.';

  @override
  String get nfcTagWrongTypeAnchor => 'Якару нельга прызначыць метку каробкі.';

  @override
  String get pickTagTitle => 'Выбар меткі';

  @override
  String get nfcTagNone => 'Без меткі';

  @override
  String get nfcTagPickerEmpty =>
      'Захаваных метак няма — усталюйце новую сканаваннем.';

  @override
  String get neighborsStart => 'Пачаць вызначэнне суседзяў';

  @override
  String get neighborsFinish => 'Завяршыць вызначэнне суседзяў';

  @override
  String get neighborsAdd => 'Дадаць суседа';

  @override
  String get neighborsCreateAnchor => 'Стварыць якар і дадаць як суседа';

  @override
  String get neighborsToggleStatus => 'Змяніць адзнаку';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return 'якар «$name» — пацверджаны ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return 'якар «$name» — дададзены +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return 'каробка «$box» → якар «$anchor» — пацверджаны ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return 'каробка «$box» → якар «$anchor» — дададзены +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return 'каробка «$name» — без якара';
  }

  @override
  String get neighborsLogUnknown => 'невядомая метка — (не прымяняецца)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return 'якар «$name» — чытанне самога сябе (не прымяняецца)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return 'каробка «$box» → якар «$anchor» — чытанне самога сябе (не прымяняецца)';
  }

  @override
  String get neighborsDeleteTitle => 'Выдаліць суседа?';

  @override
  String neighborsDeleteMessage(String name) {
    return 'Прыбраць з суседзяў «$name»?';
  }

  @override
  String get neighborsDeleteConfirm => 'Выдаліць';

  @override
  String get backupSection => 'Рэзервовая копія';

  @override
  String get backupExportTitle => 'Экспартаваць даныя';

  @override
  String get backupExportProgressTitle => 'Экспарт даных…';

  @override
  String get backupExportResultTitle => 'Вынікі экспарту';

  @override
  String get backupExportSubtitle => 'Захаваць даныя і фота ў архіў';

  @override
  String get backupImportTitle => 'Імпартаваць даныя';

  @override
  String get backupImportSubtitle => 'Замяніць бягучыя даныя з файла .asl';

  @override
  String get backupExportPreparing => 'Падрыхтоўка архіва…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Фота: $done з $total';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Архіў гатовы. Якароў: $anchors, каробак: $boxes, рэчаў: $items, фота: $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'Файл: $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Месца: $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Не ўдалося ўключыць фота: $count';
  }

  @override
  String get backupImportConfirmTitle => 'Замяніць даныя?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Бягучыя даныя: якароў — $anchors, каробак — $boxes, рэчаў — $items, фота — $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Архіў: якароў — $anchors, каробак — $boxes, рэчаў — $items, фота — $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Замяніць';

  @override
  String backupImportProgress(int done, int total) {
    return 'Імпарт фота: $done з $total…';
  }

  @override
  String get backupImportProcessing => 'Імпарт даных…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Даныя імпартаваны. Якароў: $anchors, каробак: $boxes, рэчаў: $items, фота: $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Выпраўлена сувязей: $count';
  }

  @override
  String get backupExportFailedTitle => 'Не ўдалося экспартаваць';

  @override
  String get backupExportCancelledTitle => 'Экспарт скасаваны';

  @override
  String get backupImportFailedTitle => 'Не ўдалося імпартаваць';

  @override
  String get backupErrorDamaged =>
      'Файл не з’яўляецца рэзервовай копіяй або пашкоджаны.';

  @override
  String get backupErrorUnsupported =>
      'Версія фармату рэзервовай копіі не падтрымліваецца.';

  @override
  String get backupErrorInvalid =>
      'У файле рэзервовай копіі няма карэктных даных.';

  @override
  String get backupErrorWrongExtension =>
      'Выберыце файл рэзервовай копіі з пашырэннем .asl.';

  @override
  String get backupErrorPhotoMissing =>
      'У файле рэзервовай копіі не хапае фота, пазначаных у даных.';

  @override
  String get backupErrorPhotoEncode =>
      'Не ўдалося падрыхтаваць фота да бягучага рэжыму захавання.';

  @override
  String get backupErrorRead => 'Не ўдалося прачытаць файл рэзервовай копіі.';

  @override
  String get backupErrorWrite => 'Не ўдалося запісаць даныя.';

  @override
  String get backupErrorSaveCancelled =>
      'Захаванне скасавана. Файл не захаваны.';

  @override
  String get backupErrorSaveFailed =>
      'Не ўдалося захаваць файл рэзервовай копіі.';

  @override
  String get backupLocationInternal => 'Унутраная памяць';

  @override
  String get backupLocationSdCard => 'SD-карта';

  @override
  String get backupLocationDownloads => 'Загрузкі';

  @override
  String get backupLocationChosen => 'Выбранае месца';

  @override
  String get backupErrorUnknown => 'Непрадбачаная памылка.';

  @override
  String get saveFailed =>
      'Не ўдалося захаваць змены. Праверце вольнае месца і паспрабуйце яшчэ раз.';

  @override
  String get retry => 'Паўтарыць';

  @override
  String get backupFolderTitle => 'Папка для копій';

  @override
  String get backupFolderNotChosen => 'Не выбрана';

  @override
  String get backupFolderChange => 'Змяніць';

  @override
  String get backupFolderChangeMenu => 'Змяніць папку…';

  @override
  String get backupFolderChooseTitle => 'Папка для рэзервовых копій';

  @override
  String get backupFolderChoosePrompt => 'Выберыце папку для рэзервовых копій.';

  @override
  String get backupFolderChooseAction => 'Выбраць папку';

  @override
  String get backupExportSaveAs => 'Захаваць як…';

  @override
  String backupLastExport(String date, String file) {
    return 'Апошні экспарт: $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'Папка для рэзервовых копій недаступная. Выберыце іншую папку.';

  @override
  String get backupErrorFolderRead =>
      'Не ўдалося прачытаць папку з рэзервовымі копіямі.';

  @override
  String get backupImportPickerTitle => 'Выберыце файл копіі';

  @override
  String get backupImportFolderOther => 'Іншая папка…';

  @override
  String get backupImportChooseFolder => 'Выбраць папку…';

  @override
  String get backupImportFolderPrompt =>
      'Выберыце папку, у якой ляжаць файлы .asl.';

  @override
  String get backupImportEmptyFolder => 'У гэтай папцы няма файлаў .asl.';

  @override
  String get backupImportInspecting => 'Праверка архіва…';

  @override
  String get backupImportChoosingFolder => 'Выбар папкі…';

  @override
  String backupFileSize(String value, String unit) {
    return '$value $unit';
  }

  @override
  String get backupSizeBytes => 'Б';

  @override
  String get backupSizeKb => 'КБ';

  @override
  String get backupSizeMb => 'МБ';

  @override
  String get backupSizeGb => 'ГБ';

  @override
  String get backupClearTitle => 'Ачысціць каталог';

  @override
  String get backupClearSubtitle => 'Выдаліць усе сутнасці, тэгі і фота з базы';

  @override
  String get backupClearEmptySubtitle => 'Каталог ужо пусты';

  @override
  String get backupClearConfirmTitle => 'Ачысціць каталог?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'Будуць выдалены ўсе даныя: якароў — $anchors, каробак — $boxes, рэчаў — $items, тэгаў — $tags, фота ў базе — $photos.\n\nФайлы фота на дыску застануцца.\nДзеянне нельга скасаваць.';
  }

  @override
  String get backupClearConfirmAction => 'Ачысціць';

  @override
  String get backupClearDone => 'Каталог ачышчаны';

  @override
  String get backupClearFailed => 'Не ўдалося ачысціць каталог.';

  @override
  String get backupFolderDefaultSuffix => ' (па змаўчанні)';

  @override
  String get backupLastExportTitle => 'Апошні экспарт';

  @override
  String get backupLastExportNone => 'Копій яшчэ не было. Зрабіце першую.';

  @override
  String get backupDetails => 'Падрабязней';

  @override
  String get backupShare => 'Падзяліцца';

  @override
  String get backupDone => 'Гатова';

  @override
  String get backupBack => 'Назад';

  @override
  String get backupContinue => 'Працягнуць';

  @override
  String get backupOr => 'або';

  @override
  String get backupEmptyExportTitle => 'Каталог пусты';

  @override
  String get backupEmptyExportBody =>
      'Копія будзе пустая: даных для захавання няма.';

  @override
  String backupExportToFolder(String folder) {
    return 'У папку $folder';
  }

  @override
  String get backupFolderReset => 'Скінуць';

  @override
  String get backupFolderResetDone => 'Выбрана папка па змаўчанні';

  @override
  String get backupResultsDone => 'Экспарт выкананы';

  @override
  String get backupFileField => 'Файл';

  @override
  String get backupLocationField => 'Месца';

  @override
  String get backupSizeField => 'Памер';

  @override
  String get backupVersionField => 'Версія';

  @override
  String get backupWhatsIncluded => 'Што ўвайшло ў файл';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, фармат $format';
  }

  @override
  String get backupPrivacyNote =>
      'Файл .asl не зашыфраваны: яго могуць прачытаць іншыя праграмы.';

  @override
  String get backupJournalTitle => 'Журнал экспартаў';

  @override
  String get backupJournalOpen => 'Увесь журнал';

  @override
  String get backupJournalEmpty => 'Журнал пакуль пусты';

  @override
  String backupArchiveCreated(String date) {
    return 'Копія ад $date';
  }

  @override
  String get backupFileFound => 'Файл знойдзены';

  @override
  String get backupTimeJustNow => 'толькі што';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хвіліны таму',
      many: '$count хвілін таму',
      few: '$count хвіліны таму',
      one: '1 хвіліну таму',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count гадзіны таму',
      many: '$count гадзін таму',
      few: '$count гадзіны таму',
      one: '1 гадзіну таму',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дні таму',
      many: '$count дзён таму',
      few: '$count дні таму',
      one: '1 дзень таму',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'якара',
      many: 'якароў',
      few: 'якары',
      one: 'якар',
    );
    return '$_temp0';
  }

  @override
  String backupBoxesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'каробкі',
      many: 'каробак',
      few: 'каробкі',
      one: 'каробка',
    );
    return '$_temp0';
  }

  @override
  String backupItemsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'рэчы',
      many: 'рэчаў',
      few: 'рэчы',
      one: 'рэч',
    );
    return '$_temp0';
  }

  @override
  String backupPhotosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'фота',
      many: 'фота',
      few: 'фота',
      one: 'фота',
    );
    return '$_temp0';
  }

  @override
  String backupTagsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'тэга',
      many: 'тэгаў',
      few: 'тэгі',
      one: 'тэг',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'NFC-меткі',
      many: 'NFC-метак',
      few: 'NFC-меткі',
      one: 'NFC-метка',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Якары';

  @override
  String get backupCategoryBoxes => 'Каробкі';

  @override
  String get backupCategoryItems => 'Рэчы';

  @override
  String get backupCategoryPhotos => 'Фота';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'З таго часу змянілася $signed рэчы',
      many: 'З таго часу змянілася $signed рэчаў',
      few: 'З таго часу змяніліся $signed рэчы',
      one: 'З таго часу змянілася $signed рэч',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не ўвайшло $count фота: файлы недаступныя',
      many: 'Не ўвайшло $count фота: файлы недаступныя',
      few: 'Не ўвайшло $count фота: файлы недаступныя',
      one: 'Не ўвайшло $count фота: файлы недаступныя',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'У архіве няма сігнальнага файла рэзервовай копіі.';

  @override
  String get backupErrorFileMissing =>
      'Файл не знойдзены: яго маглі перамясціць або выдаліць.';

  @override
  String get backupFolderFallbackNotice =>
      'Выбраная папка недаступная. Копія захавана ў Documents/antresol.';

  @override
  String get backupImportSourcePrompt =>
      'Адкуль узяць даныя? Бягучы каталог будзе заменены.';

  @override
  String get backupImportFromThisFile => 'Імпартаваць з гэтага файла';

  @override
  String get backupImportOtherFile => 'Выбраць іншы файл…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Адкрыецца папка Documents/antresol';

  @override
  String get backupRecentCopies => 'Нядаўнія копіі';

  @override
  String get backupImportConfirmPageTitle => 'Пацвярджэнне імпарту';

  @override
  String get backupImportTableNow => 'Зараз';

  @override
  String get backupImportTableFile => 'У файле';

  @override
  String get backupImportReplaceWarning =>
      'Бягучыя даныя будуць заменены цалкам. Скасаваць імпарт нельга.';

  @override
  String get backupImportSafety => 'Спачатку захаваць бягучыя даныя';

  @override
  String get backupImportSafetySubtitle =>
      'Перад імпартам захаваць бягучы каталог у новую копію';

  @override
  String get backupImportStart => 'Імпартаваць';

  @override
  String get backupImportSafetyFailed =>
      'Не ўдалося захаваць бягучыя даныя. Імпарт скасаваны.';

  @override
  String get backupImportSafetyProgress => 'Захаванне бягучых даных…';

  @override
  String get backupToCatalog => 'Да каталога';

  @override
  String contentsBoxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count каробкі',
      many: '$count каробак',
      few: '$count каробкі',
      one: '$count каробка',
    );
    return '$_temp0';
  }

  @override
  String contentsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count рэчы',
      many: '$count рэчаў',
      few: '$count рэчы',
      one: '$count рэч',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'У каробцы яшчэ няма рэчаў';

  @override
  String get contentsEmptyAnchor => 'У якары яшчэ няма рэчаў';

  @override
  String get contentsEmptyFilter => 'Няма рэчаў з выбранымі тэгамі';

  @override
  String get hapticsDiagnosticsTitle => 'Дыягностыка вібрацыі';

  @override
  String get hapticsDiagnosticsNote =>
      'Сырыя патэрны вібраматара без NFC і логікі пошуку';

  @override
  String get hapticsExplicitAmplitude => 'Яўная амплітуда 255';

  @override
  String get hapticsUsage => 'Выкарыстанне AudioAttributes';

  @override
  String get hapticsUsageDefault => 'Па змаўчанні';

  @override
  String get hapticsUsageAlarm => 'Будзільнік';

  @override
  String get hapticsUsageNotification => 'Апавяшчэнне';

  @override
  String get hapticsUsageAccessibility => 'Спецыяльныя магчымасці';

  @override
  String get hapticsCancelBefore => 'Скасоўваць вібрацыю перад запускам';

  @override
  String get hapticsPatternTick => '30 мс';

  @override
  String get hapticsPatternLong => '1000 мс';

  @override
  String get hapticsPatternDouble => '2 × 200 мс, паўза 400 мс';

  @override
  String get hapticsPatternTriple => '3 × 200 мс, паўза 200 мс';

  @override
  String get hapticsStop => 'Спыніць';

  @override
  String get hapticsNoVibrator => 'На прыладзе няма вібратара';

  @override
  String get hapticsLoadError => 'Не ўдалося атрымаць параметры вібраматара';

  @override
  String get hapticsPlayError => 'Не ўдалося запусціць вібрацыю';

  @override
  String get homeAction => 'На галоўны экран';
}
