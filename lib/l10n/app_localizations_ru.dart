// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Антресоль';

  @override
  String get addItem => 'Добавить запись';

  @override
  String get addBox => 'Добавить коробку';

  @override
  String get addAnchor => 'Добавить якорь';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get delete => 'Удалить';

  @override
  String get nameLabel => 'Название';

  @override
  String get choose => 'Выбрать';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get languageSection => 'Язык';

  @override
  String get languageSystem => 'Как в системе';

  @override
  String get themeSection => 'Оформление';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get themeLight => 'Светлое';

  @override
  String get themeDark => 'Тёмное';

  @override
  String get scanSection => 'Сканирование';

  @override
  String get scanFeedbackTitle => 'Отклик сканов';

  @override
  String get scanFeedbackNote =>
      'Короткая вибрация подтверждает чтение метки. Визуальные подсказки остаются.';

  @override
  String get scanRepeat => 'повтор';

  @override
  String get aboutSection => 'О программе';

  @override
  String get whatsNewTitle => 'Что нового';

  @override
  String get whatsNewLoadError => 'Не удалось загрузить историю изменений';

  @override
  String get privacyPolicyTitle => 'Политика конфиденциальности';

  @override
  String get privacyPolicyLoadError =>
      'Не удалось загрузить политику конфиденциальности';

  @override
  String versionLabel(String version) {
    return 'Версия $version';
  }

  @override
  String get catalogSearchHint => 'Поиск по каталогу';

  @override
  String get catalogWithoutAnchor => 'Без якоря';

  @override
  String get catalogWithoutBox => 'Без коробки';

  @override
  String get catalogEmpty => 'Каталог пуст';

  @override
  String get catalogEmptyHint => 'Добавьте вещь — она появится здесь.';

  @override
  String get catalogEmptyHintBox => 'Добавьте коробку — она появится здесь.';

  @override
  String get catalogEmptyHintAnchor => 'Добавьте якорь — он появится здесь.';

  @override
  String get catalogNoResults => 'Ничего не найдено';

  @override
  String get catalogTitle => 'Каталог';

  @override
  String get itemNewTitle => 'Новая вещь';

  @override
  String get itemDescriptionLabel => 'Описание';

  @override
  String get itemNoBox => 'Вещь без коробки';

  @override
  String get itemBoxField => 'Коробка';

  @override
  String get itemAnchorField => 'Якорь';

  @override
  String get entityAddDescription => 'ввести описание';

  @override
  String get entityKindItem => 'Вещь';

  @override
  String get entityKindBox => 'Коробка';

  @override
  String get entityKindAnchor => 'Якорь';

  @override
  String get entityDeleteItem => 'Удалить вещь';

  @override
  String get entityDeleteBox => 'Удалить коробку';

  @override
  String get entityDeleteAnchor => 'Удалить якорь';

  @override
  String get entityNoPhoto => 'Нет фото';

  @override
  String get photoMakeDefault => 'Сделать главным';

  @override
  String get photoReplace => 'Заменить';

  @override
  String get photoComingSoon => 'Работа с фото появится позже';

  @override
  String get photoDelete => 'Удалить фото';

  @override
  String get photoDeleteTitle => 'Удалить фото?';

  @override
  String get photoDeleteMessage => 'Фото будет удалено.';

  @override
  String get entityOpenCard => 'Открыть карточку';

  @override
  String get entityOpenCatalog => 'Открыть каталог';

  @override
  String get entityDeleted => 'Удалено';

  @override
  String get quickScanBound => 'Привязка изменена';

  @override
  String get undo => 'Отменить';

  @override
  String get entityNoAnchor => 'Без якоря';

  @override
  String anchorNeighbors(int count) {
    return 'Соседей: $count';
  }

  @override
  String get entityToBox => 'Сделать коробкой';

  @override
  String get entityToBoxTitle => 'Сделать коробкой?';

  @override
  String get entityToBoxMessage =>
      'Якорь перестанет быть якорем: фотографии удалятся, соседи потеряют связь, коробки останутся без якоря, а вещи на якоре — без привязки.';

  @override
  String get entityToBoxDone => 'Теперь это коробка';

  @override
  String get entityToAnchor => 'Сделать якорем';

  @override
  String get entityToAnchorTitle => 'Сделать якорем?';

  @override
  String get entityToAnchorMessage =>
      'Коробка перестанет быть коробкой: фотографии удалятся, соседей нет, а её вещи останутся без привязки.';

  @override
  String get entityToAnchorDone => 'Теперь это якорь';

  @override
  String get entityNeighbors => 'Соседи';

  @override
  String get neighborsEmpty => 'Соседей пока нет';

  @override
  String get newBoxTitle => 'Новая коробка';

  @override
  String get newAnchorTitle => 'Новый якорь';

  @override
  String get tagIsBox => 'Это коробка';

  @override
  String get tagIsAnchor => 'Это якорь';

  @override
  String get tagSkip => 'Пропустить';

  @override
  String get tagUnknownTitle => 'Неизвестная метка';

  @override
  String get tagUnknownHint =>
      'Метка ещё ни к чему не привязана. Выберите, как обработать новую метку.';

  @override
  String get tagKindBoxSubtitle => 'Создать новую или привязать к существующей';

  @override
  String get tagKindAnchorSubtitle =>
      'Создать новый или привязать к существующему';

  @override
  String get deleteTitle => 'Удалить?';

  @override
  String deleteMessage(String name) {
    return 'Удалить «$name»?';
  }

  @override
  String get deleteConfirm => 'Удалить';

  @override
  String get photoCaption => 'Описание картинки';

  @override
  String get photoStorageSection => 'Фотографии';

  @override
  String get photoStorageDatabase => 'В базе';

  @override
  String get photoStorageFileSystem => 'В файлах';

  @override
  String get photoStorageNote =>
      'При смене режима все фотографии конвертируются в новое хранилище.';

  @override
  String get photoConversionTitle => 'Конвертация фотографий';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Конвертация фото: $done из $total…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Сконвертировано: $converted из $total. Ошибок: $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'Не удалось сохранить каталог. Сконвертированные фото пока не записаны; исходные файлы сохранены.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity: $reason';
  }

  @override
  String get photoConversionErrorMissing => 'файл не найден';

  @override
  String get photoConversionErrorEncode =>
      'не удалось прочитать или сжать файл';

  @override
  String get photoConversionErrorWrite => 'не удалось записать файл';

  @override
  String get photoConversionErrorOther => 'ошибка конвертации';

  @override
  String get close => 'Закрыть';

  @override
  String get photoSourceCamera => 'Камера';

  @override
  String get photoSourceGallery => 'Галерея';

  @override
  String get photoAdd => 'Добавить фото';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Фото: $count',
      many: 'Фото: $count',
      few: 'Фото: $count',
      one: 'Фото: 1',
      zero: 'Фото: (нет)',
    );
    return '$_temp0';
  }

  @override
  String get photoPickFailed => 'Не удалось добавить фото';

  @override
  String get catalogOfBox => 'Каталог коробки';

  @override
  String get catalogOfAnchor => 'Каталог якоря';

  @override
  String get tagsTitle => 'Теги';

  @override
  String get tagsEmpty => 'Видов тегов пока нет';

  @override
  String get addTagType => 'Новый вид тегов';

  @override
  String get tagTypeColor => 'Цвет';

  @override
  String get addTag => 'Новый тег';

  @override
  String get tagsSection => 'Теги';

  @override
  String get editTags => 'Выбрать теги';

  @override
  String get noTags => 'Без тегов';

  @override
  String get deleteTagTypeTitle => 'Удалить вид тегов?';

  @override
  String get deleteTagTypeMessage => 'Его теги будут сняты со всех вещей.';

  @override
  String get deleteTagTitle => 'Удалить тег?';

  @override
  String get deleteTagMessage => 'Тег будет снят со всех вещей.';

  @override
  String get rename => 'Переименовать';

  @override
  String get nameTaken => 'Такое название уже есть';

  @override
  String get itemFind => 'Найти';

  @override
  String get pickBoxTitle => 'Выбрать коробку';

  @override
  String get pickAnchorTitle => 'Выбрать якорь';

  @override
  String get pickNeighborTitle => 'Выбрать соседа';

  @override
  String pickNeighborFor(String name) {
    return 'Сосед для якоря «$name»';
  }

  @override
  String get pickBoxSearchHint => 'Поиск по названию коробки';

  @override
  String get pickAnchorSearchHint => 'Поиск по названию якоря';

  @override
  String get quickScanBoxTooltip => 'Сканировать коробку';

  @override
  String get quickScanAnchorTooltip => 'Сканировать якорь';

  @override
  String get quickScanNeedBox => 'Это не коробка. Приложите метку коробки.';

  @override
  String get quickScanNeedAnchor => 'Это не якорь. Приложите метку якоря.';

  @override
  String get searchFinish => 'Завершить поиск';

  @override
  String get searchUnknownTag => 'неизвестная метка';

  @override
  String get searchBingo => 'Бинго';

  @override
  String get searchHot => 'Горячо';

  @override
  String get searchWarm => 'Тепло';

  @override
  String get searchCold => 'Холодно';

  @override
  String get searchMiss => 'Промах';

  @override
  String get nfcDisabled => 'NFC выключен. Включите его в настройках телефона.';

  @override
  String get nfcStatusUnavailable => 'Недоступен';

  @override
  String get nfcModeScanning => 'Сканирование';

  @override
  String get nfcModeBingo => 'Бинго';

  @override
  String get nfcModeNeighbors => 'Определение соседей';

  @override
  String get nfcModeBinding => 'Привязка';

  @override
  String nfcTagValue(String uid) {
    return 'Метка: $uid';
  }

  @override
  String get nfcTagAbsent => 'Метка не задана';

  @override
  String get nfcTagInstall => 'Установить';

  @override
  String get nfcTagInstallMode => 'Установка метки';

  @override
  String get nfcTagInstallPrompt => 'Приложите метку к телефону';

  @override
  String get nfcTagInstalled => 'Метка установлена';

  @override
  String get nfcTagAlreadyInstalled => 'Метка уже установлена';

  @override
  String get nfcTagRemoved => 'Метка снята';

  @override
  String get nfcTagMoveTitle => 'Перенести метку?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'Метка уже привязана к коробке «$owner». Перенести привязку на эту коробку «$target»?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'Метка уже привязана к якорю «$owner». Перенести привязку на этот якорь «$target»?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'Текущая метка «$uid» будет снята.';
  }

  @override
  String get nfcTagMoveConfirm => 'Перенести';

  @override
  String get nfcTagWrongTypeBox =>
      'Для коробки нельзя установить метку типа Якорь.';

  @override
  String get nfcTagWrongTypeAnchor =>
      'Для якоря нельзя установить метку типа Коробка.';

  @override
  String get pickTagTitle => 'Выбор метки';

  @override
  String get nfcTagNone => 'Без метки';

  @override
  String get nfcTagPickerEmpty =>
      'Сохранённых меток нет — установите новую сканированием.';

  @override
  String get neighborsStart => 'Начать определение соседей';

  @override
  String get neighborsFinish => 'Завершить определение соседей';

  @override
  String get neighborsAdd => 'Добавить соседа';

  @override
  String get neighborsCreateAnchor => 'Создать якорь и добавить соседом';

  @override
  String get neighborsToggleStatus => 'Изменить отметку';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return 'якорь «$name» — подтверждён ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return 'якорь «$name» — добавлен +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return 'коробка «$box» → якорь «$anchor» — подтверждён ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return 'коробка «$box» → якорь «$anchor» — добавлен +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return 'коробка «$name» — без якоря';
  }

  @override
  String get neighborsLogUnknown => 'неизвестная метка — (неприменимо)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return 'якорь «$name» — чтение самого себя (неприменимо)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return 'коробка «$box» → якорь «$anchor» — чтение самого себя (неприменимо)';
  }

  @override
  String get neighborsDeleteTitle => 'Удалить соседа?';

  @override
  String neighborsDeleteMessage(String name) {
    return 'Убрать из соседей «$name»?';
  }

  @override
  String get neighborsDeleteConfirm => 'Удалить';

  @override
  String get backupSection => 'Резервная копия';

  @override
  String get backupExportTitle => 'Экспортировать данные';

  @override
  String get backupExportProgressTitle => 'Экспорт данных…';

  @override
  String get backupExportResultTitle => 'Результаты экспорта';

  @override
  String get backupExportSubtitle => 'Сохранить данные и фотографии в архив';

  @override
  String get backupImportTitle => 'Импортировать данные';

  @override
  String get backupImportSubtitle => 'Заменить текущие данные из файла .asl';

  @override
  String get backupExportPreparing => 'Подготовка архива…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Фото: $done из $total';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Архив готов. Якорей: $anchors, коробок: $boxes, вещей: $items, фото: $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'Файл: $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Место: $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Не удалось включить фото: $count';
  }

  @override
  String get backupImportConfirmTitle => 'Заменить данные?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Текущие данные: якорей — $anchors, коробок — $boxes, вещей — $items, фото — $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Архив: якорей — $anchors, коробок — $boxes, вещей — $items, фото — $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Заменить';

  @override
  String backupImportProgress(int done, int total) {
    return 'Импорт фото: $done из $total…';
  }

  @override
  String get backupImportProcessing => 'Импорт данных…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Данные импортированы. Якорей: $anchors, коробок: $boxes, вещей: $items, фото: $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Исправлено связей: $count';
  }

  @override
  String get backupExportFailedTitle => 'Не удалось экспортировать';

  @override
  String get backupExportCancelledTitle => 'Экспорт отменён';

  @override
  String get backupImportFailedTitle => 'Не удалось импортировать';

  @override
  String get backupErrorDamaged =>
      'Файл не является резервной копией или повреждён.';

  @override
  String get backupErrorUnsupported =>
      'Неподдерживаемая версия формата резервной копии.';

  @override
  String get backupErrorInvalid =>
      'В файле резервной копии нет корректных данных.';

  @override
  String get backupErrorWrongExtension =>
      'Выберите файл резервной копии с расширением .asl.';

  @override
  String get backupErrorPhotoMissing =>
      'В файле резервной копии не хватает фотографий, указанных в данных.';

  @override
  String get backupErrorPhotoEncode =>
      'Не удалось подготовить фотографию к текущему режиму хранения.';

  @override
  String get backupErrorRead => 'Не удалось прочитать файл резервной копии.';

  @override
  String get backupErrorWrite => 'Не удалось записать данные.';

  @override
  String get backupErrorSaveCancelled =>
      'Сохранение отменено. Файл не сохранён.';

  @override
  String get backupErrorSaveFailed =>
      'Не удалось сохранить файл резервной копии.';

  @override
  String get backupLocationInternal => 'Внутренняя память';

  @override
  String get backupLocationSdCard => 'SD-карта';

  @override
  String get backupLocationDownloads => 'Загрузки';

  @override
  String get backupLocationChosen => 'Выбранное место';

  @override
  String get backupErrorUnknown => 'Непредвиденная ошибка.';

  @override
  String get saveFailed =>
      'Не удалось сохранить изменения. Проверьте свободное место и попробуйте снова.';

  @override
  String get retry => 'Повторить';

  @override
  String get backupFolderTitle => 'Папка для копий';

  @override
  String get backupFolderNotChosen => 'Не выбрана';

  @override
  String get backupFolderChange => 'Изменить';

  @override
  String get backupFolderChangeMenu => 'Изменить папку…';

  @override
  String get backupFolderChooseTitle => 'Папка для резервных копий';

  @override
  String get backupFolderChoosePrompt => 'Выберите папку для резервных копий.';

  @override
  String get backupFolderChooseAction => 'Выбрать папку';

  @override
  String get backupExportSaveAs => 'Сохранить как…';

  @override
  String backupLastExport(String date, String file) {
    return 'Последний экспорт: $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'Папка для резервных копий недоступна. Выберите другую папку.';

  @override
  String get backupErrorFolderRead =>
      'Не удалось прочитать папку с резервными копиями.';

  @override
  String get backupImportPickerTitle => 'Выберите файл копии';

  @override
  String get backupImportFolderOther => 'Другая папка…';

  @override
  String get backupImportChooseFolder => 'Выбрать папку…';

  @override
  String get backupImportFolderPrompt =>
      'Выберите папку, в которой лежат файлы .asl.';

  @override
  String get backupImportEmptyFolder => 'В этой папке нет файлов .asl.';

  @override
  String get backupImportInspecting => 'Проверка архива…';

  @override
  String get backupImportChoosingFolder => 'Выбор папки…';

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
  String get backupClearTitle => 'Очистить каталог';

  @override
  String get backupClearSubtitle => 'Удалить все сущности, теги и фото из базы';

  @override
  String get backupClearEmptySubtitle => 'Каталог уже пуст';

  @override
  String get backupClearConfirmTitle => 'Очистить каталог?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'Будут удалены все данные: якорей — $anchors, коробок — $boxes, вещей — $items, тегов — $tags, фотографий в базе — $photos.\n\nФайлы фотографий на диске останутся.\nДействие нельзя отменить.';
  }

  @override
  String get backupClearConfirmAction => 'Очистить';

  @override
  String get backupClearDone => 'Каталог очищен';

  @override
  String get backupClearFailed => 'Не удалось очистить каталог.';

  @override
  String get backupFolderDefaultSuffix => ' (по умолчанию)';

  @override
  String get backupLastExportTitle => 'Последний экспорт';

  @override
  String get backupLastExportNone => 'Копий ещё не было. Сделайте первую.';

  @override
  String get backupDetails => 'Подробнее';

  @override
  String get backupShare => 'Поделиться';

  @override
  String get backupDone => 'Готово';

  @override
  String get backupBack => 'Назад';

  @override
  String get backupContinue => 'Продолжить';

  @override
  String get backupOr => 'или';

  @override
  String get backupEmptyExportTitle => 'Каталог пуст';

  @override
  String get backupEmptyExportBody =>
      'Копия будет пустой: данных для сохранения нет.';

  @override
  String backupExportToFolder(String folder) {
    return 'В папку $folder';
  }

  @override
  String get backupFolderReset => 'Сбросить';

  @override
  String get backupFolderResetDone => 'Выбрана папка по умолчанию';

  @override
  String get backupResultsDone => 'Экспорт выполнен';

  @override
  String get backupFileField => 'Файл';

  @override
  String get backupLocationField => 'Место';

  @override
  String get backupSizeField => 'Размер';

  @override
  String get backupVersionField => 'Версия';

  @override
  String get backupWhatsIncluded => 'Что вошло в файл';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, формат $format';
  }

  @override
  String get backupPrivacyNote =>
      'Файл .asl не зашифрован: его могут прочитать другие приложения.';

  @override
  String get backupJournalTitle => 'Журнал экспортов';

  @override
  String get backupJournalOpen => 'Весь журнал';

  @override
  String get backupJournalEmpty => 'Журнал пока пуст';

  @override
  String backupArchiveCreated(String date) {
    return 'Копия от $date';
  }

  @override
  String get backupFileFound => 'Файл найден';

  @override
  String get backupTimeJustNow => 'только что';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты назад',
      many: '$count минут назад',
      few: '$count минуты назад',
      one: '1 минуту назад',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count часа назад',
      many: '$count часов назад',
      few: '$count часа назад',
      one: '1 час назад',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня назад',
      many: '$count дней назад',
      few: '$count дня назад',
      one: '1 день назад',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'якоря',
      many: 'якорей',
      few: 'якоря',
      one: 'якорь',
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
      other: 'вещи',
      many: 'вещей',
      few: 'вещи',
      one: 'вещь',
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
      other: 'тега',
      many: 'тегов',
      few: 'тега',
      one: 'тег',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'NFC-метки',
      many: 'NFC-меток',
      few: 'NFC-метки',
      one: 'NFC-метка',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Якоря';

  @override
  String get backupCategoryBoxes => 'Коробки';

  @override
  String get backupCategoryItems => 'Вещи';

  @override
  String get backupCategoryPhotos => 'Фото';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'С тех пор изменено $signed вещи',
      many: 'С тех пор изменено $signed вещей',
      few: 'С тех пор изменено $signed вещи',
      one: 'С тех пор изменена $signed вещь',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не вошло $count фото: файлы недоступны',
      many: 'Не вошло $count фото: файлы недоступны',
      few: 'Не вошло $count фото: файлы недоступны',
      one: 'Не вошло $count фото: файлы недоступны',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'В архиве нет сигнального файла резервной копии.';

  @override
  String get backupErrorFileMissing =>
      'Файл не найден: его переместили или удалили.';

  @override
  String get backupFolderFallbackNotice =>
      'Выбранная папка недоступна. Копия сохранена в Documents/antresol.';

  @override
  String get backupImportSourcePrompt =>
      'Откуда взять данные? Текущий каталог будет заменён.';

  @override
  String get backupImportFromThisFile => 'Импортировать из этого файла';

  @override
  String get backupImportOtherFile => 'Выбрать другой файл…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Откроется папка Documents/antresol';

  @override
  String get backupRecentCopies => 'Недавние копии';

  @override
  String get backupImportConfirmPageTitle => 'Подтверждение импорта';

  @override
  String get backupImportTableNow => 'Сейчас';

  @override
  String get backupImportTableFile => 'В файле';

  @override
  String get backupImportReplaceWarning =>
      'Текущие данные будут заменены целиком. Отменить импорт нельзя.';

  @override
  String get backupImportSafety => 'Сначала сохранить текущие данные';

  @override
  String get backupImportSafetySubtitle =>
      'Перед импортом сохранить текущий каталог в новую копию';

  @override
  String get backupImportStart => 'Импортировать';

  @override
  String get backupImportSafetyFailed =>
      'Не удалось сохранить текущие данные. Импорт отменён.';

  @override
  String get backupImportSafetyProgress => 'Сохранение текущих данных…';

  @override
  String get backupToCatalog => 'К каталогу';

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
      other: '$count вещи',
      many: '$count вещей',
      few: '$count вещи',
      one: '$count вещь',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'В коробке пока нет вещей';

  @override
  String get contentsEmptyAnchor => 'У якоря пока нет вещей';

  @override
  String get contentsEmptyFilter => 'Нет вещей с выбранными тегами';

  @override
  String get hapticsDiagnosticsTitle => 'Диагностика вибрации';

  @override
  String get hapticsDiagnosticsNote =>
      'Сырые паттерны вибромотора без NFC и логики поиска';

  @override
  String get hapticsExplicitAmplitude => 'Явная амплитуда 255';

  @override
  String get hapticsUsage => 'Использование AudioAttributes';

  @override
  String get hapticsUsageDefault => 'По умолчанию';

  @override
  String get hapticsUsageAlarm => 'Будильник';

  @override
  String get hapticsUsageNotification => 'Уведомление';

  @override
  String get hapticsUsageAccessibility => 'Специальные возможности';

  @override
  String get hapticsCancelBefore => 'Отменять вибрацию перед запуском';

  @override
  String get hapticsPatternTick => '30 мс';

  @override
  String get hapticsPatternLong => '1000 мс';

  @override
  String get hapticsPatternDouble => '2 × 200 мс, пауза 400 мс';

  @override
  String get hapticsPatternTriple => '3 × 200 мс, пауза 200 мс';

  @override
  String get hapticsStop => 'Остановить';

  @override
  String get hapticsNoVibrator => 'На устройстве нет вибратора';

  @override
  String get hapticsLoadError => 'Не удалось получить параметры вибромотора';

  @override
  String get hapticsPlayError => 'Не удалось запустить вибрацию';

  @override
  String get homeAction => 'На главный экран';
}
