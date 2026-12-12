// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Каталогизатор';

  @override
  String get itemsTitle => 'Записи';

  @override
  String get itemsEmpty => 'Пока ничего нет';

  @override
  String get itemsEmptyHint =>
      'Нажмите кнопку ниже, чтобы добавить первую запись.';

  @override
  String get addItem => 'Добавить запись';

  @override
  String get editItem => 'Изменить запись';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get delete => 'Удалить';

  @override
  String get deleteItemTitle => 'Удалить запись?';

  @override
  String deleteItemMessage(String name) {
    return '«$name» будет удалена безвозвратно.';
  }

  @override
  String get nameLabel => 'Название';

  @override
  String get nameHint => 'Например: Хоббит';

  @override
  String get noteLabel => 'Заметка';

  @override
  String get noteHint => 'Необязательные подробности';

  @override
  String get requiredField => 'Поле обязательно для заполнения';

  @override
  String get searchHint => 'Поиск';

  @override
  String get noResults => 'Ничего не найдено';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи',
      many: '$count записей',
      few: '$count записи',
      one: '1 запись',
      zero: 'Нет записей',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get languageSection => 'Язык';

  @override
  String get languageSystem => 'Как в системе';

  @override
  String get languageEnglish => 'Английский';

  @override
  String get languageRussian => 'Русский';

  @override
  String get themeSection => 'Оформление';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get themeLight => 'Светлое';

  @override
  String get themeDark => 'Тёмное';

  @override
  String get aboutSection => 'О программе';

  @override
  String versionLabel(String version) {
    return 'Версия $version';
  }

  @override
  String get catalogSearchHint => 'Поиск по слогам';

  @override
  String get catalogFilterTags => 'Теги';

  @override
  String get catalogWithoutAnchor => 'Без якоря';

  @override
  String get catalogWithoutBox => 'Без коробки';

  @override
  String get catalogEmpty => 'Каталог пуст';

  @override
  String get catalogEmptyHint => 'Добавьте вещь — она появится здесь.';

  @override
  String get catalogNoResults => 'Ничего не найдено';

  @override
  String get catalogTitle => 'Каталог';

  @override
  String get itemNewTitle => 'Новая вещь';

  @override
  String get itemDescriptionLabel => 'Описание';

  @override
  String get itemDescriptionHint => 'Необязательно';

  @override
  String get itemNoBox => 'Без коробки';

  @override
  String get entityAddDescription => 'ввести описание';

  @override
  String get entityNoPhoto => 'Нет фото';

  @override
  String get photoAdd => 'Добавить фото';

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
  String get photoDeleteMessage => 'Фото будет удалено безвозвратно.';

  @override
  String get entityOpenCard => 'Открыть карточку';

  @override
  String get entityOpenCatalog => 'Открыть каталог';

  @override
  String get entityDeleted => 'Удалено';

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
  String get deleteTitle => 'Удалить?';

  @override
  String deleteMessage(String name) {
    return '«$name» будет удалена безвозвратно.';
  }

  @override
  String get deleteConfirm => 'Удалить';
}
