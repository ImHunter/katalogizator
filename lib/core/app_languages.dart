import 'package:material_ui/material_ui.dart';

/// Язык интерфейса, доступный в настройках.
@immutable
class AppLanguage {
  const AppLanguage({required this.code, required this.nativeName});

  /// Код языка для `Locale` и ARB-файла.
  final String code;

  /// Название на самом языке: так пользователь найдёт его при любом
  /// выбранном интерфейсе.
  final String nativeName;
}

/// Языки выбора в настройках, в порядке показа.
///
/// Английский и русский — исторические языки приложения, остальные добавлены
/// для стран СНГ и Европы. Названия не переводятся.
const List<AppLanguage> kAppLanguages = <AppLanguage>[
  AppLanguage(code: 'ru', nativeName: 'Русский'),
  AppLanguage(code: 'en', nativeName: 'English'),
  AppLanguage(code: 'uk', nativeName: 'Українська'),
  AppLanguage(code: 'kk', nativeName: 'Қазақша'),
  AppLanguage(code: 'be', nativeName: 'Беларуская'),
  AppLanguage(code: 'de', nativeName: 'Deutsch'),
  AppLanguage(code: 'fr', nativeName: 'Français'),
  AppLanguage(code: 'es', nativeName: 'Español'),
];

/// Значение выпадающего списка для режима «как в системе».
const String kSystemLanguageCode = 'system';

/// Поддерживается ли язык интерфейса приложением.
bool isSupportedAppLanguageCode(String code) =>
    kAppLanguages.any((AppLanguage language) => language.code == code);

/// Переставляет поддерживаемые локали так, чтобы английская была первой.
///
/// Flutter выбирает первую локаль из `supportedLocales`, если язык системы не
/// поддерживается. Без этого английский откат сломался бы: ARB-файлы
/// сортируются по коду, и первым оказался бы, например, белорусский.
List<Locale> localesWithEnglishFallback(Iterable<Locale> locales) {
  final List<Locale> result = <Locale>[const Locale('en')];
  for (final Locale locale in locales) {
    if (locale.languageCode != 'en') {
      result.add(locale);
    }
  }
  return result;
}
