// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'Антресоль';

  @override
  String get addItem => 'Додати річ';

  @override
  String get addBox => 'Додати коробку';

  @override
  String get addAnchor => 'Додати якір';

  @override
  String get save => 'Зберегти';

  @override
  String get cancel => 'Скасувати';

  @override
  String get delete => 'Видалити';

  @override
  String get nameLabel => 'Назва';

  @override
  String get choose => 'Вибрати';

  @override
  String get settingsTitle => 'Налаштування';

  @override
  String get languageSection => 'Мова';

  @override
  String get languageSystem => 'Як у системі';

  @override
  String get themeSection => 'Оформлення';

  @override
  String get themeSystem => 'Як у системі';

  @override
  String get themeLight => 'Світле';

  @override
  String get themeDark => 'Темне';

  @override
  String get scanSection => 'Сканування';

  @override
  String get scanFeedbackTitle => 'Відгук сканування';

  @override
  String get scanFeedbackNote =>
      'Коротка вібрація підтверджує зчитування мітки. Візуальні підказки залишаються.';

  @override
  String get scanRepeat => 'повтор';

  @override
  String get aboutSection => 'Про програму';

  @override
  String get whatsNewTitle => 'Що нового';

  @override
  String get whatsNewLoadError => 'Не вдалося завантажити історію змін';

  @override
  String get privacyPolicyTitle => 'Політика конфіденційності';

  @override
  String get privacyPolicyLoadError =>
      'Не вдалося завантажити політику конфіденційності';

  @override
  String versionLabel(String version) {
    return 'Версія $version';
  }

  @override
  String get catalogSearchHint => 'Пошук у каталозі';

  @override
  String get catalogWithoutAnchor => 'Без якоря';

  @override
  String get catalogWithoutBox => 'Без коробки';

  @override
  String get catalogEmpty => 'Каталог порожній';

  @override
  String get catalogEmptyHint => 'Додайте річ — вона з’явиться тут.';

  @override
  String get catalogEmptyHintBox => 'Додайте коробку — вона з’явиться тут.';

  @override
  String get catalogEmptyHintAnchor => 'Додайте якір — він з’явиться тут.';

  @override
  String get catalogNoResults => 'Нічого не знайдено';

  @override
  String get catalogTitle => 'Каталог';

  @override
  String get itemNewTitle => 'Нова річ';

  @override
  String get itemDescriptionLabel => 'Опис';

  @override
  String get itemNoBox => 'Річ без коробки';

  @override
  String get itemBoxField => 'Коробка';

  @override
  String get itemAnchorField => 'Якір';

  @override
  String get entityAddDescription => 'додати опис';

  @override
  String get entityKindItem => 'Річ';

  @override
  String get entityKindBox => 'Коробка';

  @override
  String get entityKindAnchor => 'Якір';

  @override
  String get entityDeleteItem => 'Видалити річ';

  @override
  String get entityDeleteBox => 'Видалити коробку';

  @override
  String get entityDeleteAnchor => 'Видалити якір';

  @override
  String get entityNoPhoto => 'Немає фото';

  @override
  String get photoMakeDefault => 'Зробити головним';

  @override
  String get photoReplace => 'Замінити';

  @override
  String get photoComingSoon => 'Робота з фото з’явиться пізніше';

  @override
  String get photoDelete => 'Видалити фото';

  @override
  String get photoDeleteTitle => 'Видалити фото?';

  @override
  String get photoDeleteMessage => 'Фото буде видалено.';

  @override
  String get entityOpenCard => 'Відкрити картку';

  @override
  String get entityOpenCatalog => 'Відкрити каталог';

  @override
  String get entityDeleted => 'Видалено';

  @override
  String get quickScanBound => 'Прив’язку змінено';

  @override
  String get undo => 'Скасувати';

  @override
  String get entityNoAnchor => 'Без якоря';

  @override
  String anchorNeighbors(int count) {
    return 'Сусідів: $count';
  }

  @override
  String get entityToBox => 'Зробити коробкою';

  @override
  String get entityToBoxTitle => 'Зробити коробкою?';

  @override
  String get entityToBoxMessage =>
      'Якір перестане бути якорем: фотографії видаляться, сусіди втратять зв’язок, коробки залишаться без якоря, а речі на якорі — без прив’язки.';

  @override
  String get entityToBoxDone => 'Тепер це коробка';

  @override
  String get entityToAnchor => 'Зробити якорем';

  @override
  String get entityToAnchorTitle => 'Зробити якорем?';

  @override
  String get entityToAnchorMessage =>
      'Коробка перестане бути коробкою: фотографії видаляться, сусідів не буде, а її речі залишаться без прив’язки.';

  @override
  String get entityToAnchorDone => 'Тепер це якір';

  @override
  String get entityNeighbors => 'Сусіди';

  @override
  String get neighborsEmpty => 'Сусідів поки немає';

  @override
  String get newBoxTitle => 'Нова коробка';

  @override
  String get newAnchorTitle => 'Новий якір';

  @override
  String get tagIsBox => 'Це коробка';

  @override
  String get tagIsAnchor => 'Це якір';

  @override
  String get tagSkip => 'Пропустити';

  @override
  String get tagUnknownTitle => 'Невідома мітка';

  @override
  String get tagUnknownHint =>
      'Мітка ще ні до чого не прив’язана. Виберіть, як обробити нову мітку.';

  @override
  String get tagKindBoxSubtitle => 'Створити нову або прив’язати до наявної';

  @override
  String get tagKindAnchorSubtitle =>
      'Створити новий або прив’язати до наявного';

  @override
  String get deleteTitle => 'Видалити?';

  @override
  String deleteMessage(String name) {
    return 'Видалити «$name»?';
  }

  @override
  String get deleteConfirm => 'Видалити';

  @override
  String get photoCaption => 'Підпис до фото';

  @override
  String get photoStorageSection => 'Фотографії';

  @override
  String get photoStorageDatabase => 'У базі';

  @override
  String get photoStorageFileSystem => 'У файлах';

  @override
  String get photoStorageNote =>
      'Після зміни режиму всі фотографії конвертуються в нове сховище.';

  @override
  String get photoConversionTitle => 'Конвертація фотографій';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Конвертація фото: $done з $total…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Сконвертовано: $converted з $total. Помилок: $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'Не вдалося зберегти каталог. Сконвертовані фото ще не записані; вихідні файли збережено.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity: $reason';
  }

  @override
  String get photoConversionErrorMissing => 'файл не знайдено';

  @override
  String get photoConversionErrorEncode =>
      'не вдалося прочитати або стиснути файл';

  @override
  String get photoConversionErrorWrite => 'не вдалося записати файл';

  @override
  String get photoConversionErrorOther => 'помилка конвертації';

  @override
  String get close => 'Закрити';

  @override
  String get photoSourceCamera => 'Камера';

  @override
  String get photoSourceGallery => 'Галерея';

  @override
  String get photoAdd => 'Додати фото';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Фото: $count',
      many: 'Фото: $count',
      few: 'Фото: $count',
      one: 'Фото: 1',
      zero: 'Фото: (немає)',
    );
    return '$_temp0';
  }

  @override
  String get photoPickFailed => 'Не вдалося додати фото';

  @override
  String get catalogOfBox => 'Каталог коробки';

  @override
  String get catalogOfAnchor => 'Каталог якоря';

  @override
  String get tagsTitle => 'Теги';

  @override
  String get tagsEmpty => 'Видів тегів поки немає';

  @override
  String get addTagType => 'Новий вид тегів';

  @override
  String get tagTypeColor => 'Колір';

  @override
  String get addTag => 'Новий тег';

  @override
  String get tagsSection => 'Теги';

  @override
  String get editTags => 'Вибрати теги';

  @override
  String get noTags => 'Без тегів';

  @override
  String get deleteTagTypeTitle => 'Видалити вид тегів?';

  @override
  String get deleteTagTypeMessage => 'Його теги буде знято з усіх речей.';

  @override
  String get deleteTagTitle => 'Видалити тег?';

  @override
  String get deleteTagMessage => 'Тег буде знято з усіх речей.';

  @override
  String get rename => 'Перейменувати';

  @override
  String get nameTaken => 'Така назва вже є';

  @override
  String get itemFind => 'Знайти';

  @override
  String get pickBoxTitle => 'Вибрати коробку';

  @override
  String get pickAnchorTitle => 'Вибрати якір';

  @override
  String get pickNeighborTitle => 'Вибрати сусіда';

  @override
  String pickNeighborFor(String name) {
    return 'Сусід для якоря «$name»';
  }

  @override
  String get pickBoxSearchHint => 'Пошук за назвою коробки';

  @override
  String get pickAnchorSearchHint => 'Пошук за назвою якоря';

  @override
  String get quickScanBoxTooltip => 'Сканувати коробку';

  @override
  String get quickScanAnchorTooltip => 'Сканувати якір';

  @override
  String get quickScanNeedBox => 'Це не коробка. Прикладіть мітку коробки.';

  @override
  String get quickScanNeedAnchor => 'Це не якір. Прикладіть мітку якоря.';

  @override
  String get searchFinish => 'Завершити пошук';

  @override
  String get searchUnknownTag => 'невідома мітка';

  @override
  String get searchBingo => 'Бінго';

  @override
  String get searchHot => 'Гаряче';

  @override
  String get searchWarm => 'Тепло';

  @override
  String get searchCold => 'Холодно';

  @override
  String get searchMiss => 'Промах';

  @override
  String get nfcDisabled =>
      'NFC вимкнено. Увімкніть його в налаштуваннях телефону.';

  @override
  String get nfcStatusUnavailable => 'Недоступно';

  @override
  String get nfcModeScanning => 'Сканування';

  @override
  String get nfcModeBingo => 'Бінго';

  @override
  String get nfcModeNeighbors => 'Визначення сусідів';

  @override
  String get nfcModeBinding => 'Прив’язка';

  @override
  String nfcTagValue(String uid) {
    return 'Мітка: $uid';
  }

  @override
  String get nfcTagAbsent => 'Мітку не задано';

  @override
  String get nfcTagInstall => 'Встановити';

  @override
  String get nfcTagInstallMode => 'Встановлення мітки';

  @override
  String get nfcTagInstallPrompt => 'Прикладіть мітку до телефону';

  @override
  String get nfcTagInstalled => 'Мітку встановлено';

  @override
  String get nfcTagAlreadyInstalled => 'Мітку вже встановлено';

  @override
  String get nfcTagRemoved => 'Мітку знято';

  @override
  String get nfcTagMoveTitle => 'Перенести мітку?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'Мітку вже прив’язано до коробки «$owner». Перенести прив’язку на цю коробку «$target»?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'Мітку вже прив’язано до якоря «$owner». Перенести прив’язку на цей якір «$target»?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'Поточну мітку «$uid» буде знято.';
  }

  @override
  String get nfcTagMoveConfirm => 'Перенести';

  @override
  String get nfcTagWrongTypeBox =>
      'Для коробки не можна встановити мітку типу «Якір».';

  @override
  String get nfcTagWrongTypeAnchor =>
      'Для якоря не можна встановити мітку типу «Коробка».';

  @override
  String get pickTagTitle => 'Вибір мітки';

  @override
  String get nfcTagNone => 'Без мітки';

  @override
  String get nfcTagPickerEmpty =>
      'Збережених міток немає — встановіть нову скануванням.';

  @override
  String get neighborsStart => 'Почати визначення сусідів';

  @override
  String get neighborsFinish => 'Завершити визначення сусідів';

  @override
  String get neighborsAdd => 'Додати сусіда';

  @override
  String get neighborsCreateAnchor => 'Створити якір і додати сусідом';

  @override
  String get neighborsToggleStatus => 'Змінити позначку';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return 'якір «$name» — підтверджено ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return 'якір «$name» — додано +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return 'коробка «$box» → якір «$anchor» — підтверджено ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return 'коробка «$box» → якір «$anchor» — додано +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return 'коробка «$name» — без якоря';
  }

  @override
  String get neighborsLogUnknown => 'невідома мітка — (не застосовується)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return 'якір «$name» — зчитування самого себе (не застосовується)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return 'коробка «$box» → якір «$anchor» — зчитування самого себе (не застосовується)';
  }

  @override
  String get neighborsDeleteTitle => 'Видалити сусіда?';

  @override
  String neighborsDeleteMessage(String name) {
    return 'Прибрати з сусідів «$name»?';
  }

  @override
  String get neighborsDeleteConfirm => 'Видалити';

  @override
  String get backupSection => 'Резервна копія';

  @override
  String get backupExportTitle => 'Експортувати дані';

  @override
  String get backupExportProgressTitle => 'Експорт даних…';

  @override
  String get backupExportResultTitle => 'Результати експорту';

  @override
  String get backupExportSubtitle => 'Зберегти дані та фотографії в архів';

  @override
  String get backupImportTitle => 'Імпортувати дані';

  @override
  String get backupImportSubtitle => 'Замінити поточні дані з файлу .asl';

  @override
  String get backupExportPreparing => 'Підготовка архіву…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Фото: $done з $total';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Архів готовий. Якорів: $anchors, коробок: $boxes, речей: $items, фото: $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'Файл: $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Місце: $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Не вдалося включити фото: $count';
  }

  @override
  String get backupImportConfirmTitle => 'Замінити дані?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Поточні дані: якорів — $anchors, коробок — $boxes, речей — $items, фото — $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Архів: якорів — $anchors, коробок — $boxes, речей — $items, фото — $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Замінити';

  @override
  String backupImportProgress(int done, int total) {
    return 'Імпорт фото: $done з $total…';
  }

  @override
  String get backupImportProcessing => 'Імпорт даних…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Дані імпортовано. Якорів: $anchors, коробок: $boxes, речей: $items, фото: $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Виправлено зв’язків: $count';
  }

  @override
  String get backupExportFailedTitle => 'Не вдалося експортувати';

  @override
  String get backupExportCancelledTitle => 'Експорт скасовано';

  @override
  String get backupImportFailedTitle => 'Не вдалося імпортувати';

  @override
  String get backupErrorDamaged =>
      'Файл не є резервною копією або пошкоджений.';

  @override
  String get backupErrorUnsupported =>
      'Непідтримувана версія формату резервної копії.';

  @override
  String get backupErrorInvalid =>
      'У файлі резервної копії немає коректних даних.';

  @override
  String get backupErrorWrongExtension =>
      'Виберіть файл резервної копії з розширенням .asl.';

  @override
  String get backupErrorPhotoMissing =>
      'У файлі резервної копії бракує фотографій, зазначених у даних.';

  @override
  String get backupErrorPhotoEncode =>
      'Не вдалося підготувати фотографію до поточного режиму зберігання.';

  @override
  String get backupErrorRead => 'Не вдалося прочитати файл резервної копії.';

  @override
  String get backupErrorWrite => 'Не вдалося записати дані.';

  @override
  String get backupErrorSaveCancelled =>
      'Збереження скасовано. Файл не збережено.';

  @override
  String get backupErrorSaveFailed =>
      'Не вдалося зберегти файл резервної копії.';

  @override
  String get backupLocationInternal => 'Внутрішня пам’ять';

  @override
  String get backupLocationSdCard => 'SD-карта';

  @override
  String get backupLocationDownloads => 'Завантаження';

  @override
  String get backupLocationChosen => 'Вибране місце';

  @override
  String get backupErrorUnknown => 'Непередбачена помилка.';

  @override
  String get saveFailed =>
      'Не вдалося зберегти зміни. Перевірте вільне місце та спробуйте ще раз.';

  @override
  String get retry => 'Повторити';

  @override
  String get backupFolderTitle => 'Папка для резервних копій';

  @override
  String get backupFolderNotChosen => 'Не вибрано';

  @override
  String get backupFolderChange => 'Змінити';

  @override
  String get backupFolderChangeMenu => 'Змінити папку…';

  @override
  String get backupFolderChooseTitle => 'Папка для резервних копій';

  @override
  String get backupFolderChoosePrompt => 'Виберіть папку для резервних копій.';

  @override
  String get backupFolderChooseAction => 'Вибрати папку';

  @override
  String get backupExportSaveAs => 'Зберегти як…';

  @override
  String backupLastExport(String date, String file) {
    return 'Останній експорт: $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'Папка для резервних копій недоступна. Виберіть іншу папку.';

  @override
  String get backupErrorFolderRead =>
      'Не вдалося прочитати папку з резервними копіями.';

  @override
  String get backupImportPickerTitle => 'Виберіть файл копії';

  @override
  String get backupImportFolderOther => 'Інша папка…';

  @override
  String get backupImportChooseFolder => 'Вибрати папку…';

  @override
  String get backupImportFolderPrompt => 'Виберіть папку з файлами .asl.';

  @override
  String get backupImportEmptyFolder => 'У цій папці немає файлів .asl.';

  @override
  String get backupImportInspecting => 'Перевірка архіву…';

  @override
  String get backupImportChoosingFolder => 'Вибір папки…';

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
  String get backupClearTitle => 'Очистити каталог';

  @override
  String get backupClearSubtitle =>
      'Видалити всі сутності, теги та фото з бази даних';

  @override
  String get backupClearEmptySubtitle => 'Каталог уже порожній';

  @override
  String get backupClearConfirmTitle => 'Очистити каталог?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'Буде видалено всі дані: якорів — $anchors, коробок — $boxes, речей — $items, тегів — $tags, фотографій у базі даних — $photos.\\n\\nФайли фотографій на диску залишаться.\\nДію не можна скасувати.';
  }

  @override
  String get backupClearConfirmAction => 'Очистити';

  @override
  String get backupClearDone => 'Каталог очищено';

  @override
  String get backupClearFailed => 'Не вдалося очистити каталог.';

  @override
  String get backupFolderDefaultSuffix => ' (за замовчуванням)';

  @override
  String get backupLastExportTitle => 'Останній експорт';

  @override
  String get backupLastExportNone => 'Копій ще не було. Створіть першу.';

  @override
  String get backupDetails => 'Детальніше';

  @override
  String get backupShare => 'Поділитися';

  @override
  String get backupDone => 'Готово';

  @override
  String get backupBack => 'Назад';

  @override
  String get backupContinue => 'Продовжити';

  @override
  String get backupOr => 'або';

  @override
  String get backupEmptyExportTitle => 'Каталог порожній';

  @override
  String get backupEmptyExportBody =>
      'Копія буде порожньою: даних для збереження немає.';

  @override
  String backupExportToFolder(String folder) {
    return 'До папки $folder';
  }

  @override
  String get backupFolderReset => 'Скинути';

  @override
  String get backupFolderResetDone => 'Вибрано папку за замовчуванням';

  @override
  String get backupResultsDone => 'Експорт виконано';

  @override
  String get backupFileField => 'Файл';

  @override
  String get backupLocationField => 'Місце';

  @override
  String get backupSizeField => 'Розмір';

  @override
  String get backupVersionField => 'Версія';

  @override
  String get backupWhatsIncluded => 'Що увійшло у файл';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, формат $format';
  }

  @override
  String get backupPrivacyNote =>
      'Файл .asl не зашифровано: його можуть прочитати інші програми.';

  @override
  String get backupJournalTitle => 'Журнал експортів';

  @override
  String get backupJournalOpen => 'Повний журнал';

  @override
  String get backupJournalEmpty => 'Журнал поки порожній';

  @override
  String backupArchiveCreated(String date) {
    return 'Копія від $date';
  }

  @override
  String get backupFileFound => 'Файл знайдено';

  @override
  String get backupTimeJustNow => 'щойно';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хвилини тому',
      many: '$count хвилин тому',
      few: '$count хвилини тому',
      one: '1 хвилину тому',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count години тому',
      many: '$count годин тому',
      few: '$count години тому',
      one: '1 годину тому',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня тому',
      many: '$count днів тому',
      few: '$count дні тому',
      one: '1 день тому',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'якоря',
      many: 'якорів',
      few: 'якорі',
      one: 'якір',
    );
    return '$_temp0';
  }

  @override
  String backupBoxesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'коробки',
      many: 'коробок',
      few: 'коробки',
      one: 'коробка',
    );
    return '$_temp0';
  }

  @override
  String backupItemsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'речі',
      many: 'речей',
      few: 'речі',
      one: 'річ',
    );
    return '$_temp0';
  }

  @override
  String backupPhotosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'фото',
      many: 'фото',
      few: 'фото',
      one: 'фото',
    );
    return '$_temp0';
  }

  @override
  String backupTagsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'теги',
      many: 'тегів',
      few: 'теги',
      one: 'тег',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'NFC-мітки',
      many: 'NFC-міток',
      few: 'NFC-мітки',
      one: 'NFC-мітка',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Якорі';

  @override
  String get backupCategoryBoxes => 'Коробки';

  @override
  String get backupCategoryItems => 'Речі';

  @override
  String get backupCategoryPhotos => 'Фото';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'З того часу змінено: $signed речі',
      many: 'З того часу змінено: $signed речей',
      few: 'З того часу змінено: $signed речі',
      one: 'З того часу змінено: $signed річ',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не увійшло $count фото: файли недоступні',
      many: 'Не увійшло $count фото: файли недоступні',
      few: 'Не увійшло $count фото: файли недоступні',
      one: 'Не увійшло $count фото: файли недоступні',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'В архіві немає сигнального файлу резервної копії.';

  @override
  String get backupErrorFileMissing =>
      'Файл не знайдено: його могли перемістити або видалити.';

  @override
  String get backupFolderFallbackNotice =>
      'Вибрана папка недоступна. Копію збережено в Documents/antresol.';

  @override
  String get backupImportSourcePrompt =>
      'Звідки взяти дані? Поточний каталог буде замінено.';

  @override
  String get backupImportFromThisFile => 'Імпортувати з цього файлу';

  @override
  String get backupImportOtherFile => 'Вибрати інший файл…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Відкриється папка Documents/antresol';

  @override
  String get backupRecentCopies => 'Нещодавні копії';

  @override
  String get backupImportConfirmPageTitle => 'Підтвердження імпорту';

  @override
  String get backupImportTableNow => 'Зараз';

  @override
  String get backupImportTableFile => 'У файлі';

  @override
  String get backupImportReplaceWarning =>
      'Поточні дані буде замінено повністю. Скасувати імпорт неможливо.';

  @override
  String get backupImportSafety => 'Спершу зберегти поточні дані';

  @override
  String get backupImportSafetySubtitle =>
      'Перед імпортом зберегти поточний каталог у нову копію';

  @override
  String get backupImportStart => 'Імпортувати';

  @override
  String get backupImportSafetyFailed =>
      'Не вдалося зберегти поточні дані. Імпорт скасовано.';

  @override
  String get backupImportSafetyProgress => 'Збереження поточних даних…';

  @override
  String get backupToCatalog => 'До каталогу';

  @override
  String contentsBoxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count коробки',
      many: '$count коробок',
      few: '$count коробки',
      one: '$count коробка',
    );
    return '$_temp0';
  }

  @override
  String contentsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count речі',
      many: '$count речей',
      few: '$count речі',
      one: '$count річ',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'У коробці ще немає речей';

  @override
  String get contentsEmptyAnchor => 'У якорі ще немає речей';

  @override
  String get contentsEmptyFilter => 'Немає речей із вибраними тегами';

  @override
  String get hapticsDiagnosticsTitle => 'Діагностика вібрації';

  @override
  String get hapticsDiagnosticsNote =>
      'Сирі патерни вібромотора без NFC і логіки пошуку';

  @override
  String get hapticsExplicitAmplitude => 'Явна амплітуда 255';

  @override
  String get hapticsUsage => 'Використання AudioAttributes';

  @override
  String get hapticsUsageDefault => 'За замовчуванням';

  @override
  String get hapticsUsageAlarm => 'Будильник';

  @override
  String get hapticsUsageNotification => 'Сповіщення';

  @override
  String get hapticsUsageAccessibility => 'Спеціальні можливості';

  @override
  String get hapticsCancelBefore => 'Скасовувати вібрацію перед запуском';

  @override
  String get hapticsPatternTick => '30 мс';

  @override
  String get hapticsPatternLong => '1000 мс';

  @override
  String get hapticsPatternDouble => '2 × 200 мс, пауза 400 мс';

  @override
  String get hapticsPatternTriple => '3 × 200 мс, пауза 200 мс';

  @override
  String get hapticsStop => 'Зупинити';

  @override
  String get hapticsNoVibrator => 'На пристрої немає вібратора';

  @override
  String get hapticsLoadError => 'Не вдалося отримати параметри вібромотора';

  @override
  String get hapticsPlayError => 'Не вдалося запустити вібрацію';

  @override
  String get homeAction => 'На головний екран';
}
