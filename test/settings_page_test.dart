import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/backup/backup_service.dart';
import 'package:katalogizator/data/backup/backup_store.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/features/settings/backup_controller.dart';
import 'package:katalogizator/features/settings/settings_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';
import 'support/fake_backup_files.dart';

Widget _wrap({
  required AppSettings settings,
  required CatalogStore store,
  required String root,
  ScanController? scan,
  Locale? locale,
}) {
  final ScanController effective =
      scan ?? ScanController(scanner: FakeNfcScanner(), store: store);
  final BackupController backup = BackupController(
    service: CatalogBackupService(dataRoot: root),
    store: store,
    files: FakeBackupFileGateway(),
    backupStore: BackupStore(MemorySettingsStorage()),
    appVersion: '1.3.0',
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppSettings>.value(value: settings),
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>.value(value: effective),
      ChangeNotifierProvider<BackupController>.value(value: backup),
      Provider<AppStorage>.value(value: AppStorage(root: root, onSd: false)),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsPage(),
    ),
  );
}

void main() {
  testWidgets('на экране настроек NFC на паузе', (WidgetTester tester) async {
    final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
    await settings.load();
    final CatalogStore store = CatalogStore();
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);

    await tester.pumpWidget(
      _wrap(
        settings: settings,
        store: store,
        root: Directory.systemTemp.path,
        scan: scan,
      ),
    );
    await tester.pumpAndSettle();
    expect(scan.isPaused, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(scan.isPaused, isFalse);
  });

  testWidgets('у каждого раздела настроек есть своя пиктограмма', (
    WidgetTester tester,
  ) async {
    final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(settings: settings, store: store, root: Directory.systemTemp.path),
    );
    await tester.pumpAndSettle();

    const Map<String, IconData> sections = <String, IconData>{
      'Language': Icons.language,
      'Appearance': Icons.palette_outlined,
      'Scanning': Icons.nfc_outlined,
      'Photos': Icons.photo_library_outlined,
      'Backup': Icons.backup_outlined,
      'About': Icons.info_outline,
    };
    for (final MapEntry<String, IconData> section in sections.entries) {
      await tester.dragUntilVisible(
        find.text(section.key),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      final Finder header = find
          .ancestor(of: find.text(section.key), matching: find.byType(Row))
          .first;
      expect(
        find.descendant(of: header, matching: find.byIcon(section.value)),
        findsOneWidget,
      );
    }
  });

  testWidgets('режим хранения фото переключается и сохраняется', (
    WidgetTester tester,
  ) async {
    final MemorySettingsStorage storage = MemorySettingsStorage();
    final AppSettings settings = AppSettings(storage: storage);
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(settings: settings, store: store, root: Directory.systemTemp.path),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );

    // Раздел с фото ниже первого экрана — прокручиваем.
    await tester.dragUntilVisible(
      find.text('In files'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(find.text('In files'), findsOneWidget);
    expect(
      find.text(
        'When you change the mode, all photos are converted to the new storage.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('In files'));
    await tester.pumpAndSettle();
    // Сохранение идёт без ожидания; даём микротаскам выполниться.
    await tester.pump();

    expect(settings.photoStorage, PhotoStorageMode.fileSystem);
    expect(
      storage.values[SettingsStorage.photoStorageKey],
      PhotoStorageMode.fileSystem.name,
    );
  });

  testWidgets('отклик сканов переключается и сохраняется', (
    WidgetTester tester,
  ) async {
    final MemorySettingsStorage storage = MemorySettingsStorage();
    final AppSettings settings = AppSettings(storage: storage);
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(settings: settings, store: store, root: Directory.systemTemp.path),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Scan feedback'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(settings.scanFeedbackEnabled, isTrue);
    await tester.tap(
      find.byKey(const ValueKey<String>('scan-feedback-switch')),
    );
    await tester.pump();

    expect(settings.scanFeedbackEnabled, isFalse);
    expect(storage.values[SettingsStorage.scanFeedbackKey], 'false');
  });

  testWidgets('раздел отклика сканов переведён на русский', (
    WidgetTester tester,
  ) async {
    final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(
        settings: settings,
        store: store,
        root: Directory.systemTemp.path,
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Сканирование'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('Сканирование'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Отклик сканов'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    expect(find.text('Отклик сканов'), findsOneWidget);
  });

  testWidgets('язык выбирается из выпадающего списка и сохраняется', (
    WidgetTester tester,
  ) async {
    final MemorySettingsStorage storage = MemorySettingsStorage();
    final AppSettings settings = AppSettings(storage: storage);
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(settings: settings, store: store, root: Directory.systemTemp.path),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('language-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Українська').last);
    await tester.pumpAndSettle();

    expect(settings.locale, const Locale('uk'));
    expect(storage.values[SettingsStorage.localeKey], 'uk');

    await tester.tap(find.byKey(const ValueKey<String>('language-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System language').last);
    await tester.pumpAndSettle();

    expect(settings.locale, isNull);
    expect(storage.values[SettingsStorage.localeKey], isNull);
  });

  testWidgets('смена режима конвертирует фото и показывает отчёт', (
    WidgetTester tester,
  ) async {
    final MemorySettingsStorage storage = MemorySettingsStorage();
    final AppSettings settings = AppSettings(storage: storage);
    await settings.load();
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Куртка');
    final ItemPhoto photo = store.addPhoto(
      item.id,
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      origin: PhotoOrigin.camera,
    );
    final Directory temp = Directory.systemTemp.createTempSync(
      'katalogizator_settings_',
    );
    addTearDown(() {
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });

    await tester.pumpWidget(
      _wrap(settings: settings, store: store, root: temp.path),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('In files'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('In files'));
    await tester.pumpAndSettle();

    expect(find.text('Photos conversion'), findsOneWidget);
    expect(find.text('Converted: 1 of 1. Errors: 0.'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
    // Режим меняется только после отчёта.
    expect(settings.photoStorage, PhotoStorageMode.database);
    expect(store.itemById(item.id)!.photos.single.path, isNotNull);
    expect(store.itemById(item.id)!.photos.single.path, contains(photo.id));
    expect(store.itemById(item.id)!.photos.single.bytes, isNull);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(settings.photoStorage, PhotoStorageMode.fileSystem);
    expect(
      storage.values[SettingsStorage.photoStorageKey],
      PhotoStorageMode.fileSystem.name,
    );
  });

  testWidgets('политика конфиденциальности открывается из настроек', (
    WidgetTester tester,
  ) async {
    final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(
        settings: settings,
        store: store,
        root: Directory.systemTemp.path,
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Политика конфиденциальности'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Политика конфиденциальности'));
    await tester.pumpAndSettle();

    final SelectableText policy = tester.widget<SelectableText>(
      find.byType(SelectableText),
    );
    expect(policy.data, contains('ПОЛИТИКА КОНФИДЕНЦИАЛЬНОСТИ'));
    expect(policy.data, contains('imhunter22@yandex.ru'));
  });

  testWidgets('пункт «Что нового» показывает историю версий', (
    WidgetTester tester,
  ) async {
    final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(
        settings: settings,
        store: store,
        root: Directory.systemTemp.path,
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Что нового'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Что нового'));
    await tester.pumpAndSettle();

    expect(find.textContaining('1.0.0+1'), findsOneWidget);
    expect(find.textContaining('Первый релиз'), findsOneWidget);
  });

  testWidgets('«Что нового» на английском показывает английскую историю', (
    WidgetTester tester,
  ) async {
    final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(
        settings: settings,
        store: store,
        root: Directory.systemTemp.path,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text("What's new"),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("What's new"));
    await tester.pumpAndSettle();

    expect(find.textContaining('1.0.0+1'), findsOneWidget);
    expect(find.textContaining('First release'), findsOneWidget);
    expect(find.textContaining('Первый релиз'), findsNothing);
  });

  testWidgets('«Что нового» на немецком показывает немецкую историю', (
    WidgetTester tester,
  ) async {
    final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
    await settings.load();
    final CatalogStore store = CatalogStore();

    await tester.pumpWidget(
      _wrap(
        settings: settings,
        store: store,
        root: Directory.systemTemp.path,
        locale: const Locale('de'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Neuigkeiten'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Neuigkeiten'));
    await tester.pumpAndSettle();

    expect(find.textContaining('1.3.0+6'), findsOneWidget);
    expect(find.textContaining('Einstellungen → Über'), findsOneWidget);
    expect(find.textContaining('Первый релиз'), findsNothing);
  });
}
