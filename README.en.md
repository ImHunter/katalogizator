# Entresol

[Русская версия](README.md)

A Flutter (Android) catalog app for keeping track of personal belongings: anchors,
boxes and items, NFC tags, photos, tags, search, and backups. The interface is
available in eight languages — Russian, English, Ukrainian, Kazakh, Belarusian,
German, French and Spanish; the language is selected from a dropdown in Settings.
All data is stored only on the device.

User guide (game-style) — [docs/user-guide.en.md](docs/user-guide.en.md);
browser version — [docs/user-guide.en.html](docs/user-guide.en.html).
Russian version — [docs/user-guide.md](docs/user-guide.md).

Architecture and data flow — [docs/architecture.md](docs/architecture.md). Rules for
developers and AI agents — [CONTRIBUTING.md](CONTRIBUTING.md).

## Features

- **Catalog** — the "anchor → box → item" hierarchy, creating and editing
  entities, choosing a box or anchor.
- **NFC** — binding tags to anchors and boxes, "hot — cold — bingo" search
  with haptic feedback and a pop-up heat indicator, a map of neighbors.
- **Photos** — camera or gallery, WebP compression, storage in the database or as
  separate files.
- **Tags** — types and values, assignment to items, filtering.
- **Search** — by the name and description of items, boxes and anchors, and by tags.
- **Backup** — export and import of an `.asl` file (ZIP inside) with a marker file;
  on Android 10+ export is one tap to `Documents/antresol`, Settings shows the last
  export card and journal, and import offers the last copy or another file.
- **Undo** — an "Undo" snackbar after deletion and quick rebinding.
- **Appearance** — light and dark themes, eight interface languages (`ru`, `en`,
  `uk`, `kk`, `be`, `de`, `fr`, `es`) selected from a dropdown.

## Stack

| Layer | Solution |
|---|---|
| UI | Flutter 3.50.2, Dart 3.14.2, Material 3 (`material_ui` package) |
| State | `provider` + `ChangeNotifier` |
| Localization | `gen-l10n` (ARB → `AppLocalizations`), languages: `ru`, `en`, `uk`, `kk`, `be`, `de`, `fr`, `es` |
| Storage | SQLite via `drift`; settings — `shared_preferences` or a table in the same database |
| Backup | `.asl` file (ZIP, `archive`), MediaStore/SAF for the folder, `ACTION_CREATE_DOCUMENT` as fallback |

## Structure

```
lib/
├── main.dart              entry point: settings, providers
├── app.dart               MaterialApp: theme, locale, delegates
├── core/                  settings, theme, app version, legal texts, scan feedback
├── application/           application layer: ScanController and scan mode strategies
├── data/                  models, CatalogStore, Drift DB, NFC adapter, photos, backup
│   └── catalog/           queries, integrity repair, and entity/photo/tag/NFC services
├── features/
│   ├── catalog/           catalog, cards, tags, neighbors, entity creation
│   ├── settings/          settings and backup
│   └── shared/            shared screen shell (BaseScreen, NFC status strip)
└── l10n/                  ARB strings and generated localizations (ru, en, uk, kk, be, de, fr, es)
```

## Build and checks

Requires Flutter 3.50.2 (Dart 3.14.2), JDK 17+, and the Android SDK. NFC and the
camera require a real phone.

```powershell
flutter pub get
flutter run                  # run on a connected device
flutter test                 # tests
flutter analyze              # static analysis
flutter build apk --debug    # debug APK build

# Release build with obfuscation (symbols stay in build/symbols and are not published):
powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Target appbundle

# Test build for a phone (version X.Y.Z-test):
powershell -ExecutionPolicy Bypass -File tool\build_current.ps1

# Diagnostics build: haptics diagnostics screen and native Haptics logs
# (version X.Y.Z-dbg1, enabled with --dart-define=HAPTICS_DIAGNOSTICS=true):
powershell -ExecutionPolicy Bypass -File tool\build_current.ps1 -Diagnostics

# Generate Drift code after table changes:
flutter pub run build_runner build
```

A release build requires `private/key.properties` and the keystore in `private/`;
that directory is not tracked in Git. Debug builds work without it.

`flutter analyze` and `flutter test` also run on every push and pull request in
GitHub Actions ([.github/workflows/ci.yml](.github/workflows/ci.yml)).

The release procedure, [CHANGELOG.md](CHANGELOG.md) updates and building all
artifacts are described in [docs/release-process.md](docs/release-process.md).

## Prototype

A separate demo application lives in [`prototype/`](prototype/README.md). It
depends on the main package (`path: ..`), keeps its own screens, and does not change
the main `lib/`. It is built and run independently:

```powershell
cd prototype
flutter pub get
flutter run
```

## Localization

1. Strings are added to `lib/l10n/app_en.arb` (the template) and translated in all `app_<code>.arb` files.
2. Generation: `flutter gen-l10n` (or automatically on `flutter pub get`, because `pubspec.yaml` has `generate: true`).
3. New language: create `app_<code>.arb`, add it to `kAppLanguages` (`lib/core/app_languages.dart`), and run `flutter gen-l10n`.
4. Strings are read in code with `AppLocalizations.of(context).itemsTitle`. Text is never hardcoded in widgets.
5. "What's new" reads `CHANGELOG.<code>.md` (for Russian, `CHANGELOG.md`). In the new languages, the latest version and new entries are translated; documentation and READMEs stay in Russian and English. The privacy policy stays in Russian and English (new languages see the English version); the EULA stays in Russian.

## Brand

- Name — "Entresol" (Russian «Антресоль»).
- Icon: dark blue background `#1F2A44`, cream box, signal arcs `#5BB5FF`,
  `#FF9A3D`, `#FF5A4A`.
- Vector sources are in `assets/branding/`; Android and storefront PNG icons are
  regenerated by `powershell -ExecutionPolicy Bypass -File tool\generate_icons.ps1`
  (Chrome or Edge required).

## License and copyright

- Copyright holder: **Sergey Dolinin**, 2026 (`© 2026 Sergey Dolinin`).
- Privacy policy: [privacy.en.html](privacy.en.html) (English) and
  [privacy.html](privacy.html) (Russian).
- The source code is distributed under a proprietary license: [LICENSE](LICENSE).
- Terms of use of the application: [EULA.md](EULA.md).
- Third-party components: [NOTICE.md](NOTICE.md).
