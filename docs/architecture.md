# Архитектура «Антресоли»

Документ для разработчиков и ИИ-агентов: как устроены слои, как проходит скан
NFC-метки и как данные попадают в SQLite и резервную копию. Пользовательская
инструкция — [user-guide.md](user-guide.md), правила работы с репозиторием —
[CONTRIBUTING.md](../CONTRIBUTING.md).

## Слои и направление зависимостей

```
lib/
├── main.dart, app.dart   сборка приложения: провайдеры, тема, приём исходов скана
├── features/             экраны и виджеты (catalog, settings, shared)
├── application/          сценарии сканирования: ScanController и обработчики режимов
├── data/                 модели, CatalogStore, SQLite, фото, backup, NFC-адаптер
├── core/                 настройки, тема, локализация, вибрословарь, платформенные обёртки
└── l10n/                 ARB-строки и сгенерированные AppLocalizations
```

Правило зависимостей: стрелки идут только вниз —
`features → application → data → core`, `features → data → core`.

- `core` — листовой слой. Он не импортирует `data`, `application` и `features`.
  Поэтому общий каркас экранов `BaseScreen` живёт в `features/shared/`, а не в
  `core`: он знает про `ScanController` и режимы сканирования.
- `data` не импортирует `application` и `features`. Модели и хранилище не знают,
  кто их вызывает.
- `application` не импортирует `features`. Исходы скана — это данные, а не
  виджеты.
- `features` может пользоваться всем, что ниже. Экраны не открывают
  `CatalogPersistence` напрямую: настройки видят только снимок `CatalogData` и
  стор `CatalogStore`; запись в SQLite скрыта за стором.
- `main.dart` и `app.dart` — единственное место, где сходятся все слои: здесь
  собираются провайдеры и обрабатываются исходы скана.

Ссылки вида `FR-NN` в комментариях — трассировка к внутреннему документу с
требованиями (`private/concept.md`). Он намеренно не публикуется; ссылки не
попадают в интерфейс и пользовательские строки. Новые `FR`-ссылки допустимы
только если требование действительно есть в этом документе.

## Состояние и провайдеры

Глобальное состояние — `ChangeNotifier`, доступный через `provider`.
`MultiProvider` в [main.dart](../lib/main.dart) регистрирует:

| Провайдер | Что хранит |
|---|---|
| `AppSettings` | язык, тема, режим хранения фото, отклик сканов |
| `CatalogStore` | якоря, коробки, вещи, теги, фото; очередь сохранения |
| `ScanController` | текущий режим скана, доступность NFC, подавление повтора |
| `BackupController` | карточка последнего экспорта, журнал, ход импорта |
| `AppStorage` | путь к папке данных приложения |

Экраны читают состояние через `context.watch` / `context.read`; `Provider.value`
не даёт сторам создаваться заново при перестройке дерева.

## Путь скана NFC-метки

```
Android NFC → MainActivity.onNewIntent()
           → flutter_nfc_kit.handleTag() → tagStream
           → FlutterNfcKitScanner.uids (канонический UID)
           → ScanController._onUid()
                 ├─ окно повтора 0,8 с в поиске / 1 с в остальных режимах → RepeatScanOutcome
                 └─ обработчик режима (scan_mode_handler)
                       → ScanOutcome
                       → Stream<ScanOutcome> outcomes
           → app.dart _onOutcome()
                 ├─ signalForOutcome(outcome) → ScanFeedback.play(ScanSignal)
                 └─ OpenContentsOutcome / NewTagOutcome → навигация
```

Ключевые точки:

- [ScanController](../lib/application/scan/scan_controller.dart) — единая точка
  входа для всех UID. Держит один активный режим (`Normal`, `Search`,
  `Neighbors`, `Quick`, `SetTag`), считает паузы от диалогов и отдаёт исходы
  через широковещательный поток. Режимы не знают друг о друге: разбор делает
  обработчик из `handlers/`.
- `ScanOutcome` — запечатанная иерархия в
  [scan_outcome.dart](../lib/application/scan/scan_outcome.dart). Экран
  подписывается на поток и показывает журнал поиска, лог соседей или подсказки
  карточки; навигацию выполняет только `app.dart` для обычных режимов.
- Связка исхода и вибросигнала — `signalForOutcome()` в
  [scan_signal_mapping.dart](../lib/application/scan/scan_signal_mapping.dart).
  Сам словарь сигналов и длительности — в
  [scan_feedback.dart](../lib/core/scan_feedback.dart): `core` не зависит от
  исходов скана.
- `ScanFeedback` пропускает короткий «повтор», пока звучит основной сигнал, и
  уважает переключатель «Отклик сканов». Сигнал уходит через канал
  `katalogizator/haptics` в `MainActivity.playHaptic()`; системный тумблер
  «вибрация при касании» вибрацию приложения не выключает.
- Поиск «Бинго» оценивает близость по графу соседей якорей: метка коробки с
  вещью или якоря, к которому вещь привязана напрямую, → «Бинго»; якорь
  коробки → «Горячо»; прямой сосед → «Тепло»; остальное — «Холодно»;
  неизвестная метка или коробка без якоря — «Промах». «Бинго» завершает режим.

## Каталог и сохранение

- [CatalogStore](../lib/data/catalog_store.dart) держит каталог в памяти и
  реализует все изменения. Сервисы сущностей (`data/catalog/*_service.dart`) —
  `part`-файлы стора; запросы и починка связей — отдельные классы
  (`CatalogQueries`, `CatalogRepair`).
- Изменение возвращает `CatalogUndo`, поэтому экран может показать «Отменить».
- Сохранение идёт очередью: несколько правок подряд склеиваются в последний
  снимок. Ошибка не теряет данные, а запоминается в `lastSaveError`; повтор
  выполняется с нарастающей паузой. `app.dart` показывает баннер с кнопкой
  «Повторить», а при уходе в фон стор дописывается через `flush()`.
- [CatalogPersistence](../lib/data/db/catalog_persistence.dart) пишет разницу
  между последним сохранённым и новым снимком (`CatalogUnitOfWork`) в SQLite
  через Drift. Схема и внешние ключи — в
  [app_database.dart](../lib/data/db/app_database.dart).
- Настройки лежат в `shared_preferences` (`PrefsSettingsStorage`) или в таблице
  `app_settings`; для тестов есть `MemorySettingsStorage`.
- Фото хранятся в базе (WebP, уменьшенные) или файлами в папке данных.
  Переключение режима конвертирует все уже сохранённые фото; подробности — в
  `data/photo_converter.dart` и `data/catalog/photo_service.dart`.

## Резервная копия

Поток импорта и экспорта:

```
Настройки → BackupController → CatalogBackupService
              ├─ export(): CatalogData + фото → .asl (ZIP: data.json, photos/, marker)
              ├─ inspect(): проверка маркера, data.json и наличия фото
              └─ importCatalog(): фото → выбранный режим хранения
                                  → CatalogStore.replaceAll() одной операцией
```

- [backup_format.dart](../lib/data/backup/backup_format.dart) описывает формат,
  декодирование JSON, безопасные имена файлов и коды ошибок.
- [backup_service.dart](../lib/data/backup/backup_service.dart) — экспорт,
  проверка и импорт. Архив читается через `ZipDecoder(verify: true)` и
  ограничен `BackupLimits` (число файлов, размер `data.json`, одного фото и
  суммарный несжатый размер): поддельный архив отклоняется до распаковки.
  Импорт заменяет каталог целиком; при ошибке записанные файлы убираются.
  В режиме «В базе» байты фото после записи в SQLite освобождаются из памяти
  стора и подгружаются по требованию при показе.
- Журнал и карточка последнего экспорта — `BackupStore` и
  [backup_controller.dart](../lib/features/settings/backup_controller.dart);
  доступ к файлам, SAF и MediaStore — `platform_backup_files.dart` и
  нативный канал `katalogizator/storage`.

## Платформенные каналы

`MainActivity` регистрирует три `MethodChannel`:

- `katalogizator/storage` — сохранение и чтение `.asl`, выбор папки/файла,
  MediaStore, «Сохранить как…»;
- `katalogizator/haptics` — воспроизведение рисунка, возможности вибромотора,
  диагностический `playRaw` и отмена; логи Android-вибрации пишутся только при
  `HAPTICS_DIAGNOSTICS`;
- `katalogizator/screen` — удержание экрана включённым в поиске и при
  определении соседей.

NFC-метки приходят через foreground dispatch в `MainActivity` и передаются
плагину `flutter_nfc_kit`; Dart-адаптер — `data/nfc/flutter_nfc_kit_scanner.dart`.

## Диагностика и тесты

- Диагностическая сборка — `tool/build_current.ps1 -Diagnostics`: release-режим,
  суффикс версии `-dbg1`, `--dart-define=HAPTICS_DIAGNOSTICS=true`. В ней
  появляется экран «Настройки → Сканирование → Диагностика вибрации» и
  нативные логи `adb logcat -s Haptics`.
- Тесты лежат в `test/` и повторяют иерархию фич. Сканер подменяется
  `FakeNfcScanner`, вибродрайвер — тестовой реализацией `HapticDriver`,
  база — `AppDatabase.forTesting(NativeDatabase.memory())`.
- Перед сдачей: `flutter analyze` и `flutter test`. То же выполняет
  `.github/workflows/ci.yml` на каждый push и pull request.
