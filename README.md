# Антресоль

[English version](README.en.md)

Мобильное приложение-каталог на Flutter (Android) для личного учёта вещей: якоря,
коробки и вещи, NFC-метки, фотографии, теги, поиск и резервные копии. Интерфейс
на русском и английском, все данные хранятся только на устройстве.

Инструкция для пользователя (в игровом стиле) — [docs/user-guide.md](docs/user-guide.md)
(русский) и [docs/user-guide.en.md](docs/user-guide.en.md) (English); для просмотра в
браузере — [docs/user-guide.html](docs/user-guide.html) и
[docs/user-guide.en.html](docs/user-guide.en.html).

## Возможности

- **Каталог** — иерархия «якорь → коробка → вещь», создание и редактирование
  сущностей, выбор коробки или якоря.
- **NFC** — привязка меток к якорям и коробкам, поиск «горячо — холодно — бинго»
  с виброоткликом, карта соседей.
- **Фото** — камера или галерея, сжатие в WebP, хранение в базе или отдельными файлами.
- **Теги** — виды и значения, назначение вещам, фильтрация.
- **Поиск** — по названию и описанию вещей, коробок и якорей, а также по тегам.
- **Резервная копия** — экспорт и импорт файла `.asl` (внутри ZIP); экспорт
  сохраняет файлы в выбранную папку (по умолчанию предлагается «Документы/Entresol»),
  в настройках виден последний экспорт, импорт показывает только `.asl`.
- **Отмена действий** — снэкбар «Отменить» после удаления и быстрой перепривязки.
- **Оформление** — светлая и тёмная тема, языки `ru` и `en`.

## Стек

| Слой | Решение |
|---|---|
| UI | Flutter 3.50.2, Dart 3.14.2, Material 3 (пакет `material_ui`) |
| Состояние | `provider` + `ChangeNotifier` |
| Локализация | `gen-l10n` (ARB → `AppLocalizations`), языки: `en`, `ru` |
| Хранение | SQLite через `drift`; настройки — `shared_preferences` или таблица в той же базе |
| Резервная копия | файл `.asl` (ZIP, `archive`), системный выбор папки (SAF) и сохранение файла (`ACTION_CREATE_DOCUMENT` как запасной вариант) |

## Структура

```
lib/
├── main.dart              точка входа: настройки, провайдеры
├── app.dart               MaterialApp: тема, локаль, делегаты
├── core/                  настройки, тема, общий каркас экранов, правовые тексты, отклик сканов
├── application/           прикладной слой: ScanController и стратегии режимов сканирования
├── data/                  модели, CatalogStore, Drift-БД, NFC-адаптер, фото, резервная копия
│   └── catalog/           запросы, починка и сервисы сущностей/фото/тегов/NFC
├── features/
│   ├── catalog/           каталог, карточки, теги, соседи, создание сущностей
│   └── settings/          настройки и резервная копия
└── l10n/                  ARB-строки и сгенерированные локализации (en, ru)
```

## Сборка и проверки

Нужны Flutter 3.50.2 (Dart 3.14.2), JDK 17+ и Android SDK. Для NFC и камеры
нужен реальный телефон.

```powershell
flutter pub get
flutter run                  # запуск на подключённом устройстве
flutter test                 # тесты
flutter analyze              # статический анализ
flutter build apk --debug    # отладочная сборка APK

# Релизная сборка с обфускацией (символы остаются в build/symbols и не публикуются):
powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Target appbundle

# Генерация кода Drift после правок таблиц:
flutter pub run build_runner build
```

Для release-сборки нужны `private/key.properties` и keystore в `private/`;
этот каталог в Git не входит. Debug-сборка работает без него.

Выпуск версии, обновление [CHANGELOG.md](CHANGELOG.md) и сборка всех бинарников —
по инструкции [docs/release-process.md](docs/release-process.md).

## Прототип

Отдельное приложение для показа лежит в [`prototype/`](prototype/README.md). Оно
зависит от основного пакета (`path: ..`), свои экраны держит у себя, а основной
`lib/` не меняет. Собирается и запускается независимо:

```powershell
cd prototype
flutter pub get
flutter run
```

## Локализация

1. Строки добавляются в `lib/l10n/app_en.arb` (шаблон) и переводятся в `app_ru.arb`.
2. Генерация: `flutter gen-l10n` (или автоматически при `flutter pub get`, т.к. в `pubspec.yaml` стоит `generate: true`).
3. Новый язык: создать `app_<код>.arb`, выполнить `flutter gen-l10n` — `supportedLocales` соберётся сам.
4. В коде строки берутся так: `AppLocalizations.of(context).itemsTitle`. Хардкода текста в виджетах нет.

## Бренд

- Название — «Антресоль» (англ. `Entresol`).
- Иконка: тёмно-синий фон `#1F2A44`, кремовая коробка, дуги сигнала `#5BB5FF`,
  `#FF9A3D`, `#FF5A4A`.
- Векторные исходники — `assets/branding/`; PNG-иконки для Android и витрины
  перегенерируются командой `powershell -ExecutionPolicy Bypass -File tool\generate_icons.ps1`
  (нужен Chrome или Edge).

## Лицензия и правообладание

- Правообладатель: **Sergey Dolinin**, 2026 (`© 2026 Sergey Dolinin`).
- Политика конфиденциальности: [privacy.html](privacy.html) (русский)
  и [privacy.en.html](privacy.en.html) (English).
- Исходный код распространяется на условиях закрытой лицензии: [LICENSE](LICENSE).
- Условия использования приложения: [EULA.md](EULA.md).
- Сторонние компоненты: [NOTICE.md](NOTICE.md).
