// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kazakh (`kk`).
class AppLocalizationsKk extends AppLocalizations {
  AppLocalizationsKk([String locale = 'kk']) : super(locale);

  @override
  String get appTitle => 'Антресоль';

  @override
  String get addItem => 'Зат қосу';

  @override
  String get addBox => 'Қорап қосу';

  @override
  String get addAnchor => 'Анкер қосу';

  @override
  String get save => 'Сақтау';

  @override
  String get cancel => 'Бас тарту';

  @override
  String get delete => 'Жою';

  @override
  String get nameLabel => 'Атауы';

  @override
  String get choose => 'Таңдау';

  @override
  String get settingsTitle => 'Параметрлер';

  @override
  String get languageSection => 'Тіл';

  @override
  String get languageSystem => 'Жүйе тілі';

  @override
  String get themeSection => 'Сыртқы түрі';

  @override
  String get themeSystem => 'Жүйелік';

  @override
  String get themeLight => 'Ашық';

  @override
  String get themeDark => 'Қараңғы';

  @override
  String get scanSection => 'Сканерлеу';

  @override
  String get scanFeedbackTitle => 'Сканерлеу кері байланысы';

  @override
  String get scanFeedbackNote =>
      'Қысқа діріл тегтің оқылғанын растайды. Көрнекі белгілер сақталады.';

  @override
  String get scanRepeat => 'қайталау';

  @override
  String get aboutSection => 'Бағдарлама туралы';

  @override
  String get whatsNewTitle => 'Жаңалықтар';

  @override
  String get whatsNewLoadError => 'Өзгерістер тарихын жүктеу мүмкін болмады';

  @override
  String get privacyPolicyTitle => 'Құпиялылық саясаты';

  @override
  String get privacyPolicyLoadError =>
      'Құпиялылық саясатын жүктеу мүмкін болмады';

  @override
  String versionLabel(String version) {
    return 'Нұсқа $version';
  }

  @override
  String get catalogSearchHint => 'Каталогтан іздеу';

  @override
  String get catalogWithoutAnchor => 'Анкерсіз';

  @override
  String get catalogWithoutBox => 'Қорапсыз';

  @override
  String get catalogEmpty => 'Каталог бос';

  @override
  String get catalogEmptyHint => 'Зат қосыңыз — ол осында пайда болады.';

  @override
  String get catalogEmptyHintBox => 'Қорап қосыңыз — ол осында пайда болады.';

  @override
  String get catalogEmptyHintAnchor =>
      'Анкер қосыңыз — ол осында пайда болады.';

  @override
  String get catalogNoResults => 'Ештеңе табылмады';

  @override
  String get catalogTitle => 'Каталог';

  @override
  String get itemNewTitle => 'Жаңа зат';

  @override
  String get itemDescriptionLabel => 'Сипаттама';

  @override
  String get itemNoBox => 'Қорапсыз зат';

  @override
  String get itemBoxField => 'Қорап';

  @override
  String get itemAnchorField => 'Анкер';

  @override
  String get entityAddDescription => 'сипаттама қосу';

  @override
  String get entityKindItem => 'Зат';

  @override
  String get entityKindBox => 'Қорап';

  @override
  String get entityKindAnchor => 'Анкер';

  @override
  String get entityDeleteItem => 'Затты жою';

  @override
  String get entityDeleteBox => 'Қорапты жою';

  @override
  String get entityDeleteAnchor => 'Анкерді жою';

  @override
  String get entityNoPhoto => 'Фото жоқ';

  @override
  String get photoMakeDefault => 'Негізгі ету';

  @override
  String get photoReplace => 'Ауыстыру';

  @override
  String get photoComingSoon =>
      'Фотоны өңдеу мүмкіндігі кейінірек пайда болады';

  @override
  String get photoDelete => 'Фотоны жою';

  @override
  String get photoDeleteTitle => 'Фотоны жою керек пе?';

  @override
  String get photoDeleteMessage => 'Фото жойылады.';

  @override
  String get entityOpenCard => 'Картаны ашу';

  @override
  String get entityOpenCatalog => 'Каталогты ашу';

  @override
  String get entityDeleted => 'Жойылды';

  @override
  String get quickScanBound => 'Байланыс өзгертілді';

  @override
  String get undo => 'Болдырмау';

  @override
  String get entityNoAnchor => 'Анкерсіз';

  @override
  String anchorNeighbors(int count) {
    return 'Көршілер: $count';
  }

  @override
  String get entityToBox => 'Қорапқа айналдыру';

  @override
  String get entityToBoxTitle => 'Қорапқа айналдырасыз ба?';

  @override
  String get entityToBoxMessage =>
      'Анкер анкер болуын тоқтатады: фотолар жойылады, көршілер байланысын жоғалтады, қораптар анкерсіз қалады, ал анкердегі заттар байланыстан айырылады.';

  @override
  String get entityToBoxDone => 'Енді бұл қорап';

  @override
  String get entityToAnchor => 'Анкерге айналдыру';

  @override
  String get entityToAnchorTitle => 'Анкерге айналдырасыз ба?';

  @override
  String get entityToAnchorMessage =>
      'Қорап қорап болуын тоқтатады: фотолар жойылады, көршілер болмайды, ал оның заттары байланыстан айырылады.';

  @override
  String get entityToAnchorDone => 'Енді бұл анкер';

  @override
  String get entityNeighbors => 'Көршілер';

  @override
  String get neighborsEmpty => 'Көршілер әзірге жоқ';

  @override
  String get newBoxTitle => 'Жаңа қорап';

  @override
  String get newAnchorTitle => 'Жаңа анкер';

  @override
  String get tagIsBox => 'Бұл қорап';

  @override
  String get tagIsAnchor => 'Бұл анкер';

  @override
  String get tagSkip => 'Өткізіп жіберу';

  @override
  String get tagUnknownTitle => 'Белгісіз тег';

  @override
  String get tagUnknownHint =>
      'Тег әлі ештеңеге байланыстырылмаған. Жаңа тегті қалай өңдеу керегін таңдаңыз.';

  @override
  String get tagKindBoxSubtitle =>
      'Жаңасын құру немесе бар қорапқа байланыстыру';

  @override
  String get tagKindAnchorSubtitle =>
      'Жаңасын құру немесе бар анкерге байланыстыру';

  @override
  String get deleteTitle => 'Жою керек пе?';

  @override
  String deleteMessage(String name) {
    return '«$name» жойылсын ба?';
  }

  @override
  String get deleteConfirm => 'Жою';

  @override
  String get photoCaption => 'Фото сипаттамасы';

  @override
  String get photoStorageSection => 'Фотолар';

  @override
  String get photoStorageDatabase => 'Дерекқорда';

  @override
  String get photoStorageFileSystem => 'Файлдарда';

  @override
  String get photoStorageNote =>
      'Режимді өзгерткенде барлық фото жаңа сақтау орнына түрлендіріледі.';

  @override
  String get photoConversionTitle => 'Фотоларды түрлендіру';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Фото түрлендірілуде: $total ішінен $done…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Түрлендірілді: $total ішінен $converted. Қателер: $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'Каталогты сақтау мүмкін болмады. Түрлендірілген фотолар әлі жазылмаған; бастапқы файлдар сақталды.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity: $reason';
  }

  @override
  String get photoConversionErrorMissing => 'файл табылмады';

  @override
  String get photoConversionErrorEncode =>
      'файлды оқу немесе сығу мүмкін болмады';

  @override
  String get photoConversionErrorWrite => 'файлды жазу мүмкін болмады';

  @override
  String get photoConversionErrorOther => 'түрлендіру қатесі';

  @override
  String get close => 'Жабу';

  @override
  String get photoSourceCamera => 'Камера';

  @override
  String get photoSourceGallery => 'Галерея';

  @override
  String get photoAdd => 'Фото қосу';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Фото: $count',
      one: 'Фото: 1',
      zero: 'Фото: (жоқ)',
    );
    return '$_temp0';
  }

  @override
  String get photoPickFailed => 'Фото қосу мүмкін болмады';

  @override
  String get catalogOfBox => 'Қорап каталогы';

  @override
  String get catalogOfAnchor => 'Анкер каталогы';

  @override
  String get tagsTitle => 'Тегтер';

  @override
  String get tagsEmpty => 'Тег түрлері әзірге жоқ';

  @override
  String get addTagType => 'Жаңа тег түрі';

  @override
  String get tagTypeColor => 'Түс';

  @override
  String get addTag => 'Жаңа тег';

  @override
  String get tagsSection => 'Тегтер';

  @override
  String get editTags => 'Тегтерді таңдау';

  @override
  String get noTags => 'Тегтер жоқ';

  @override
  String get deleteTagTypeTitle => 'Тег түрін жою керек пе?';

  @override
  String get deleteTagTypeMessage => 'Оның тегтері барлық заттардан алынады.';

  @override
  String get deleteTagTitle => 'Тегті жою керек пе?';

  @override
  String get deleteTagMessage => 'Тег барлық заттардан алынады.';

  @override
  String get rename => 'Атын өзгерту';

  @override
  String get nameTaken => 'Мұндай атау бар';

  @override
  String get itemFind => 'Табу';

  @override
  String get pickBoxTitle => 'Қорапты таңдау';

  @override
  String get pickAnchorTitle => 'Анкерді таңдау';

  @override
  String get pickNeighborTitle => 'Көршіні таңдау';

  @override
  String pickNeighborFor(String name) {
    return '«$name» анкері үшін көрші';
  }

  @override
  String get pickBoxSearchHint => 'Қорапты атауы бойынша іздеу';

  @override
  String get pickAnchorSearchHint => 'Анкерді атауы бойынша іздеу';

  @override
  String get quickScanBoxTooltip => 'Қорап тегін сканерлеу';

  @override
  String get quickScanAnchorTooltip => 'Анкер тегін сканерлеу';

  @override
  String get quickScanNeedBox => 'Бұл қорап емес. Қорап тегін тигізіңіз.';

  @override
  String get quickScanNeedAnchor => 'Бұл анкер емес. Анкер тегін тигізіңіз.';

  @override
  String get searchFinish => 'Іздеуді аяқтау';

  @override
  String get searchUnknownTag => 'белгісіз тег';

  @override
  String get searchBingo => 'Бинго';

  @override
  String get searchHot => 'Ыстық';

  @override
  String get searchWarm => 'Жылы';

  @override
  String get searchCold => 'Суық';

  @override
  String get searchMiss => 'Мүлт кетті';

  @override
  String get nfcDisabled => 'NFC өшірулі. Оны телефон параметрлерінен қосыңыз.';

  @override
  String get nfcStatusUnavailable => 'Қолжетімсіз';

  @override
  String get nfcModeScanning => 'Сканерлеу';

  @override
  String get nfcModeBingo => 'Бинго';

  @override
  String get nfcModeNeighbors => 'Көршілерді анықтау';

  @override
  String get nfcModeBinding => 'Байланыстыру';

  @override
  String nfcTagValue(String uid) {
    return 'Тег: $uid';
  }

  @override
  String get nfcTagAbsent => 'Тег орнатылмаған';

  @override
  String get nfcTagInstall => 'Тег орнату';

  @override
  String get nfcTagInstallMode => 'Тег орнатылуда';

  @override
  String get nfcTagInstallPrompt => 'Тегті телефонға тигізіңіз';

  @override
  String get nfcTagInstalled => 'Тег орнатылды';

  @override
  String get nfcTagAlreadyInstalled => 'Тег әлдеқашан орнатылған';

  @override
  String get nfcTagRemoved => 'Тег алынды';

  @override
  String get nfcTagMoveTitle => 'Тегті көшіру керек пе?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'Бұл тег «$owner» қорабына байланыстырылған. Байланысты осы «$target» қорабына көшіру керек пе?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'Бұл тег «$owner» анкеріне байланыстырылған. Байланысты осы «$target» анкеріне көшіру керек пе?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'Ағымдағы «$uid» тегі алынады.';
  }

  @override
  String get nfcTagMoveConfirm => 'Көшіру';

  @override
  String get nfcTagWrongTypeBox => 'Қорапқа анкер тегін орнатуға болмайды.';

  @override
  String get nfcTagWrongTypeAnchor => 'Анкерге қорап тегін орнатуға болмайды.';

  @override
  String get pickTagTitle => 'Тегті таңдау';

  @override
  String get nfcTagNone => 'Тег жоқ';

  @override
  String get nfcTagPickerEmpty =>
      'Сақталған тегтер жоқ — жаңасын сканерлеу арқылы орнатыңыз.';

  @override
  String get neighborsStart => 'Көршілерді анықтауды бастау';

  @override
  String get neighborsFinish => 'Көршілерді анықтауды аяқтау';

  @override
  String get neighborsAdd => 'Көрші қосу';

  @override
  String get neighborsCreateAnchor => 'Анкер құрып, көрші ретінде қосу';

  @override
  String get neighborsToggleStatus => 'Белгіні өзгерту';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return '«$name» анкері — расталды ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return '«$name» анкері — қосылды +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return '«$box» қорабы → «$anchor» анкері — расталды ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return '«$box» қорабы → «$anchor» анкері — қосылды +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return '«$name» қорабы — анкерсіз';
  }

  @override
  String get neighborsLogUnknown => 'белгісіз тег — (қолданылмайды)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return '«$name» анкері — өзін оқу (қолданылмайды)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return '«$box» қорабы → «$anchor» анкері — өзін оқу (қолданылмайды)';
  }

  @override
  String get neighborsDeleteTitle => 'Көршіні жою керек пе?';

  @override
  String neighborsDeleteMessage(String name) {
    return '«$name» көршілерден алынсын ба?';
  }

  @override
  String get neighborsDeleteConfirm => 'Жою';

  @override
  String get backupSection => 'Сақтық көшірме';

  @override
  String get backupExportTitle => 'Деректерді экспорттау';

  @override
  String get backupExportProgressTitle => 'Деректер экспортталуда…';

  @override
  String get backupExportResultTitle => 'Экспорт нәтижелері';

  @override
  String get backupExportSubtitle => 'Деректер мен фотоларды мұрағатқа сақтау';

  @override
  String get backupImportTitle => 'Деректерді импорттау';

  @override
  String get backupImportSubtitle =>
      'Ағымдағы деректерді .asl файлынан ауыстыру';

  @override
  String get backupExportPreparing => 'Мұрағат дайындалуда…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Фотолар: $total ішінен $done';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Мұрағат дайын. Анкерлер: $anchors, қораптар: $boxes, заттар: $items, фотолар: $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'Файл: $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Орналасқан жері: $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Қосылмаған фотолар: $count';
  }

  @override
  String get backupImportConfirmTitle => 'Деректерді ауыстыру керек пе?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Ағымдағы деректер: анкерлер — $anchors, қораптар — $boxes, заттар — $items, фотолар — $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Мұрағат: анкерлер — $anchors, қораптар — $boxes, заттар — $items, фотолар — $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Ауыстыру';

  @override
  String backupImportProgress(int done, int total) {
    return 'Фото импортталуда: $total ішінен $done…';
  }

  @override
  String get backupImportProcessing => 'Деректер импортталуда…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Деректер импортталды. Анкерлер: $anchors, қораптар: $boxes, заттар: $items, фотолар: $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Түзетілген сілтемелер: $count';
  }

  @override
  String get backupExportFailedTitle => 'Экспорт орындалмады';

  @override
  String get backupExportCancelledTitle => 'Экспорт тоқтатылды';

  @override
  String get backupImportFailedTitle => 'Импорт орындалмады';

  @override
  String get backupErrorDamaged =>
      'Файл жарамды сақтық көшірме емес немесе зақымдалған.';

  @override
  String get backupErrorUnsupported =>
      'Қолдау көрсетілмейтін сақтық көшірме пішімінің нұсқасы.';

  @override
  String get backupErrorInvalid =>
      'Сақтық көшірме файлында жарамды деректер жоқ.';

  @override
  String get backupErrorWrongExtension =>
      '.asl кеңейтімі бар сақтық көшірме файлын таңдаңыз.';

  @override
  String get backupErrorPhotoMissing =>
      'Сақтық көшірме файлында деректерде көрсетілген фотолар жоқ.';

  @override
  String get backupErrorPhotoEncode =>
      'Фотоны ағымдағы сақтау режиміне дайындау мүмкін болмады.';

  @override
  String get backupErrorRead => 'Сақтық көшірме файлын оқу мүмкін болмады.';

  @override
  String get backupErrorWrite => 'Деректерді жазу мүмкін болмады.';

  @override
  String get backupErrorSaveCancelled => 'Сақтау тоқтатылды. Файл сақталмады.';

  @override
  String get backupErrorSaveFailed =>
      'Сақтық көшірме файлын сақтау мүмкін болмады.';

  @override
  String get backupLocationInternal => 'Ішкі жады';

  @override
  String get backupLocationSdCard => 'SD карта';

  @override
  String get backupLocationDownloads => 'Жүктеулер';

  @override
  String get backupLocationChosen => 'Таңдалған жер';

  @override
  String get backupErrorUnknown => 'Күтпеген қате.';

  @override
  String get saveFailed =>
      'Өзгерістерді сақтау мүмкін болмады. Бос орынды тексеріп, қайталап көріңіз.';

  @override
  String get retry => 'Қайталау';

  @override
  String get backupFolderTitle => 'Сақтық көшірмелер бумасы';

  @override
  String get backupFolderNotChosen => 'Таңдалмаған';

  @override
  String get backupFolderChange => 'Өзгерту';

  @override
  String get backupFolderChangeMenu => 'Буманы өзгерту…';

  @override
  String get backupFolderChooseTitle => 'Сақтық көшірмелер бумасы';

  @override
  String get backupFolderChoosePrompt =>
      'Сақтық көшірмелер үшін буманы таңдаңыз.';

  @override
  String get backupFolderChooseAction => 'Буманы таңдау';

  @override
  String get backupExportSaveAs => 'Басқаша сақтау…';

  @override
  String backupLastExport(String date, String file) {
    return 'Соңғы экспорт: $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'Сақтық көшірмелер бумасы қолжетімсіз. Басқа буманы таңдаңыз.';

  @override
  String get backupErrorFolderRead =>
      'Сақтық көшірмелер бумасын оқу мүмкін болмады.';

  @override
  String get backupImportPickerTitle => 'Сақтық көшірме файлын таңдау';

  @override
  String get backupImportFolderOther => 'Басқа бума…';

  @override
  String get backupImportChooseFolder => 'Буманы таңдау…';

  @override
  String get backupImportFolderPrompt => '.asl файлдары бар буманы таңдаңыз.';

  @override
  String get backupImportEmptyFolder => 'Бұл бумада .asl файлдары жоқ.';

  @override
  String get backupImportInspecting => 'Мұрағат тексерілуде…';

  @override
  String get backupImportChoosingFolder => 'Бума таңдалуда…';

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
  String get backupClearTitle => 'Каталогты тазалау';

  @override
  String get backupClearSubtitle =>
      'Барлық нысанды, тегті және дерекқордағы фотоны жою';

  @override
  String get backupClearEmptySubtitle => 'Каталог әлдеқашан бос';

  @override
  String get backupClearConfirmTitle => 'Каталогты тазалау керек пе?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'Барлық деректер жойылады: анкерлер — $anchors, қораптар — $boxes, заттар — $items, тегтер — $tags, дерекқордағы фотолар — $photos.\n\nДискідегі фото файлдары қалады.\nБұл әрекетті болдырмауға болмайды.';
  }

  @override
  String get backupClearConfirmAction => 'Тазалау';

  @override
  String get backupClearDone => 'Каталог тазартылды';

  @override
  String get backupClearFailed => 'Каталогты тазалау мүмкін болмады.';

  @override
  String get backupFolderDefaultSuffix => ' (әдепкі)';

  @override
  String get backupLastExportTitle => 'Соңғы экспорт';

  @override
  String get backupLastExportNone => 'Көшірмелер әлі жоқ. Біріншісін жасаңыз.';

  @override
  String get backupDetails => 'Толығырақ';

  @override
  String get backupShare => 'Бөлісу';

  @override
  String get backupDone => 'Дайын';

  @override
  String get backupBack => 'Артқа';

  @override
  String get backupContinue => 'Жалғастыру';

  @override
  String get backupOr => 'немесе';

  @override
  String get backupEmptyExportTitle => 'Каталог бос';

  @override
  String get backupEmptyExportBody =>
      'Көшірме бос болады: сақтайтын деректер жоқ.';

  @override
  String backupExportToFolder(String folder) {
    return '$folder бумасына';
  }

  @override
  String get backupFolderReset => 'Әдепкіге қайтару';

  @override
  String get backupFolderResetDone => 'Әдепкі бума таңдалды';

  @override
  String get backupResultsDone => 'Экспорт орындалды';

  @override
  String get backupFileField => 'Файл';

  @override
  String get backupLocationField => 'Орналасқан жері';

  @override
  String get backupSizeField => 'Өлшемі';

  @override
  String get backupVersionField => 'Нұсқа';

  @override
  String get backupWhatsIncluded => 'Файлға не кірді';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, пішім $format';
  }

  @override
  String get backupPrivacyNote =>
      '.asl файлы шифрланбаған: оны басқа қосымшалар оқи алады.';

  @override
  String get backupJournalTitle => 'Экспорт журналы';

  @override
  String get backupJournalOpen => 'Бүкіл журнал';

  @override
  String get backupJournalEmpty => 'Журнал әзірге бос';

  @override
  String backupArchiveCreated(String date) {
    return '$date күнгі көшірме';
  }

  @override
  String get backupFileFound => 'Файл табылды';

  @override
  String get backupTimeJustNow => 'жаңа ғана';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минут бұрын',
      one: '1 минут бұрын',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сағат бұрын',
      one: '1 сағат бұрын',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count күн бұрын',
      one: '1 күн бұрын',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'анкер',
      one: 'анкер',
    );
    return '$_temp0';
  }

  @override
  String backupBoxesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'қорап',
      one: 'қорап',
    );
    return '$_temp0';
  }

  @override
  String backupItemsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'зат',
      one: 'зат',
    );
    return '$_temp0';
  }

  @override
  String backupPhotosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'фото',
      one: 'фото',
    );
    return '$_temp0';
  }

  @override
  String backupTagsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'тег',
      one: 'тег',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'NFC тегі',
      one: 'NFC тегі',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Анкерлер';

  @override
  String get backupCategoryBoxes => 'Қораптар';

  @override
  String get backupCategoryItems => 'Заттар';

  @override
  String get backupCategoryPhotos => 'Фотолар';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Содан бері өзгертілді: $signed зат',
      one: 'Содан бері өзгертілді: $signed зат',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото қосылмады: файлдар қолжетімсіз',
      one: '$count фото қосылмады: файлдар қолжетімсіз',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'Мұрағатта сақтық көшірменің белгі файлы жоқ.';

  @override
  String get backupErrorFileMissing =>
      'Файл табылмады: ол жылжытылған немесе жойылған болуы мүмкін.';

  @override
  String get backupFolderFallbackNotice =>
      'Таңдалған бума қолжетімсіз. Көшірме Documents/antresol бумасына сақталды.';

  @override
  String get backupImportSourcePrompt =>
      'Деректерді қайдан алу керек? Ағымдағы каталог ауыстырылады.';

  @override
  String get backupImportFromThisFile => 'Осы файлдан импорттау';

  @override
  String get backupImportOtherFile => 'Басқа файлды таңдау…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Documents/antresol бумасы ашылады';

  @override
  String get backupRecentCopies => 'Жақындағы көшірмелер';

  @override
  String get backupImportConfirmPageTitle => 'Импортты растау';

  @override
  String get backupImportTableNow => 'Қазір';

  @override
  String get backupImportTableFile => 'Файлда';

  @override
  String get backupImportReplaceWarning =>
      'Ағымдағы деректер толықтай ауыстырылады. Импортты болдырмауға болмайды.';

  @override
  String get backupImportSafety => 'Алдымен ағымдағы деректерді сақтау';

  @override
  String get backupImportSafetySubtitle =>
      'Импорт алдында ағымдағы каталогты жаңа көшірмеге сақтау';

  @override
  String get backupImportStart => 'Импорттау';

  @override
  String get backupImportSafetyFailed =>
      'Ағымдағы деректерді сақтау мүмкін болмады. Импорт тоқтатылды.';

  @override
  String get backupImportSafetyProgress => 'Ағымдағы деректер сақталуда…';

  @override
  String get backupToCatalog => 'Каталогқа';

  @override
  String contentsBoxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count қорап',
      one: '$count қорап',
    );
    return '$_temp0';
  }

  @override
  String contentsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count зат',
      one: '$count зат',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'Бұл қорапта әзірге зат жоқ';

  @override
  String get contentsEmptyAnchor => 'Бұл анкерде әзірге зат жоқ';

  @override
  String get contentsEmptyFilter => 'Таңдалған тегтерге сәйкес зат жоқ';

  @override
  String get hapticsDiagnosticsTitle => 'Діріл диагностикасы';

  @override
  String get hapticsDiagnosticsNote =>
      'NFC және іздеу логикасынсыз дірілдің шикі үлгілері';

  @override
  String get hapticsExplicitAmplitude => 'Айқын амплитуда 255';

  @override
  String get hapticsUsage => 'AudioAttributes қолданылуы';

  @override
  String get hapticsUsageDefault => 'Әдепкі';

  @override
  String get hapticsUsageAlarm => 'Дабыл';

  @override
  String get hapticsUsageNotification => 'Хабарлама';

  @override
  String get hapticsUsageAccessibility => 'Арнайы мүмкіндіктер';

  @override
  String get hapticsCancelBefore => 'Іске қосу алдында дірілді тоқтату';

  @override
  String get hapticsPatternTick => '30 мс';

  @override
  String get hapticsPatternLong => '1000 мс';

  @override
  String get hapticsPatternDouble => '2 × 200 мс, кідіріс 400 мс';

  @override
  String get hapticsPatternTriple => '3 × 200 мс, кідіріс 200 мс';

  @override
  String get hapticsStop => 'Тоқтату';

  @override
  String get hapticsNoVibrator => 'Құрылғыда дірілдеткіш жоқ';

  @override
  String get hapticsLoadError => 'Дірілдеткіш параметрлерін алу мүмкін болмады';

  @override
  String get hapticsPlayError => 'Дірілді іске қосу мүмкін болмады';

  @override
  String get homeAction => 'Басты экранға';
}
