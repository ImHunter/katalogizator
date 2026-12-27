import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/backup/backup_files.dart';
import 'package:katalogizator/data/backup/backup_format.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';
import 'package:katalogizator/data/backup/backup_service.dart';
import 'package:katalogizator/data/backup/backup_store.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/features/settings/backup_controller.dart';
import 'package:katalogizator/features/settings/settings_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_backup_files.dart';
import 'support/fake_nfc_scanner.dart';

const BackupFolder _folder = BackupFolder(
  uri: 'content://backup/tree/Documents%2FEntresol',
  locationKind: BackupLocationKind.internalStorage,
  folder: 'Documents/Entresol',
);

class _FakeBackupController extends BackupController {
  _FakeBackupController({required super.store})
    : super(
        service: CatalogBackupService(dataRoot: Directory.systemTemp.path),
        files: FakeBackupFileGateway(),
        backupStore: BackupStore(MemorySettingsStorage()),
      );

  BackupExportResult? exportResult;
  BackupException? exportError;
  BackupCatalog? pickedCatalog;
  BackupException? pickError;
  BackupImportResult? importResult;
  BackupException? importError;
  List<BackupFileEntry> entries = <BackupFileEntry>[];
  ExportRecord? lastExportOverride;
  BackupFolder? folderOverride = _folder;
  int applyCalls = 0;
  PhotoStorageMode? appliedMode;

  @override
  BackupFolder? get backupFolder => folderOverride;

  @override
  ExportRecord? get lastExport => lastExportOverride ?? super.lastExport;

  @override
  Future<bool> pickBackupFolder() async {
    folderOverride = _folder;
    notifyListeners();
    return true;
  }

  @override
  Future<BackupExportResult> export({
    bool saveAs = false,
    void Function(BackupExportProgress progress)? onProgress,
  }) async {
    final BackupException? error = exportError;
    if (error != null) {
      throw error;
    }
    final BackupExportResult? result = exportResult;
    if (result == null) {
      throw const BackupException(BackupErrorKind.writeFailed);
    }
    onProgress?.call(
      BackupExportProgress(done: result.photoCount, total: result.photoCount),
    );
    return result;
  }

  @override
  Future<List<BackupFileEntry>> listArchives(BackupFolder folder) async =>
      entries;

  @override
  Future<BackupFolder?> pickFolderForImport() async => null;

  @override
  Future<BackupCatalog> inspectArchive(BackupFileEntry entry) async {
    final BackupException? error = pickError;
    if (error != null) {
      throw error;
    }
    final BackupCatalog? catalog = pickedCatalog;
    if (catalog == null) {
      throw const BackupException(BackupErrorKind.unknown);
    }
    return catalog;
  }

  @override
  Future<void> discardPendingImport() async {}

  @override
  Future<BackupImportResult> applyImport(
    BackupCatalog catalog, {
    required PhotoStorageMode mode,
    void Function(BackupImportProgress progress)? onProgress,
  }) async {
    applyCalls++;
    appliedMode = mode;
    final BackupException? error = importError;
    if (error != null) {
      throw error;
    }
    final BackupImportResult result =
        importResult ??
        const BackupImportResult(
          anchorCount: 0,
          boxCount: 0,
          itemCount: 0,
          photoCount: 0,
          repairs: 0,
        );
    onProgress?.call(
      BackupImportProgress(done: catalog.photoCount, total: catalog.photoCount),
    );
    return result;
  }
}

BackupCatalog _archive({
  int anchors = 0,
  int boxes = 0,
  int items = 0,
  int photos = 0,
}) {
  final DateTime moment = DateTime.utc(2026, 12, 19);
  BackupPhoto photo(int index) => BackupPhoto(
    id: 'photo-$index',
    file: 'photos/photo-$index.webp',
    caption: '',
    origin: PhotoOrigin.camera,
    createdAt: moment,
    modifiedAt: moment,
  );
  final List<BackupPhoto> photosForFirst = <BackupPhoto>[
    for (int i = 0; i < photos; i++) photo(i),
  ];
  final List<BackupAnchor> anchorList = <BackupAnchor>[
    for (int i = 0; i < anchors; i++)
      BackupAnchor(
        id: 'anchor-$i',
        name: 'Якорь $i',
        description: '',
        nfcUid: null,
        neighborIds: const <String>[],
        photos: i == 0 ? photosForFirst : const <BackupPhoto>[],
        createdAt: moment,
        updatedAt: moment,
      ),
  ];
  return BackupCatalog(
    archivePath: 'archive.zip',
    anchors: anchorList,
    boxes: <BackupBox>[
      for (int i = 0; i < boxes; i++)
        BackupBox(
          id: 'box-$i',
          name: 'Коробка $i',
          description: '',
          nfcUid: null,
          anchorId: null,
          photos: const <BackupPhoto>[],
          createdAt: moment,
          updatedAt: moment,
        ),
    ],
    items: <BackupItem>[
      for (int i = 0; i < items; i++)
        BackupItem(
          id: 'item-$i',
          name: 'Вещь $i',
          description: '',
          boxId: null,
          anchorId: null,
          tagIds: const <String>[],
          photos: const <BackupPhoto>[],
          createdAt: moment,
          updatedAt: moment,
        ),
    ],
    tagTypes: const <BackupTagType>[],
    tags: const <BackupTag>[],
  );
}

Widget _wrap({
  required AppSettings settings,
  required CatalogStore store,
  required BackupController controller,
}) {
  final ScanController scan = ScanController(
    scanner: FakeNfcScanner(),
    store: store,
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppSettings>.value(value: settings),
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>.value(value: scan),
      ChangeNotifierProvider<BackupController>.value(value: controller),
      Provider<AppStorage>.value(
        value: AppStorage(root: Directory.systemTemp.path, onSd: false),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsPage(),
    ),
  );
}

Future<void> _scrollToBackup(WidgetTester tester, String key) async {
  await tester.dragUntilVisible(
    find.byKey(ValueKey<String>(key)),
    find.byType(ListView).first,
    const Offset(0, -300),
  );
  await tester.pumpAndSettle();
}

Future<
  ({AppSettings settings, CatalogStore store, _FakeBackupController backup})
>
_pumpSettings(WidgetTester tester) async {
  final AppSettings settings = AppSettings(storage: MemorySettingsStorage());
  await settings.load();
  final CatalogStore store = CatalogStore();
  final _FakeBackupController backup = _FakeBackupController(store: store);
  await tester.pumpWidget(
    _wrap(settings: settings, store: store, controller: backup),
  );
  await tester.pumpAndSettle();
  return (settings: settings, store: store, backup: backup);
}

const BackupFileEntry _entry = BackupFileEntry(
  uri: 'content://backup/tree/1/document/2',
  name: 'entresol-2026-12-19_1830.asl',
);

void main() {
  testWidgets('в настройках есть раздел «Резервная копия»', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(tester);

    await _scrollToBackup(tester, 'backup-export');
    expect(find.text('Backup', skipOffstage: false), findsOneWidget);
    expect(find.text('Export data'), findsOneWidget);
    expect(find.text('Backup folder'), findsOneWidget);

    await _scrollToBackup(tester, 'backup-import');
    expect(find.text('Import data'), findsOneWidget);

    await _scrollToBackup(tester, 'backup-clear');

    expect(find.text('Clear catalog'), findsOneWidget);
  });

  testWidgets('пункт экспорта показывает последний экспорт', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    await _scrollToBackup(tester, 'backup-export');
    expect(
      find.text('Save data and photos to an archive'),
      findsOneWidget,
    );

    env.backup.lastExportOverride = ExportRecord(
      exportedAt: DateTime(2026, 12, 27, 15, 20),
      fileName: 'entresol-2026-12-27_1520.asl',
      locationKind: BackupLocationKind.internalStorage,
      folder: 'Documents/Entresol',
      anchorCount: 1,
      boxCount: 2,
      itemCount: 3,
      photoCount: 4,
      skippedPhotos: 0,
    );
    env.backup.notifyListeners();
    await tester.pumpAndSettle();

    expect(find.textContaining('Last export:'), findsOneWidget);
    expect(
      find.textContaining('entresol-2026-12-27_1520.asl'),
      findsOneWidget,
    );
  });

  testWidgets('экспорт показывает итог и закрывается', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.exportResult = const BackupExportResult(
      saved: SavedBackupFile(
        fileName: 'entresol-2026-12-19_1830.asl',
        locationKind: BackupLocationKind.internalStorage,
        folder: 'Documents/Entresol',
      ),
      anchorCount: 1,
      boxCount: 2,
      itemCount: 3,
      photoCount: 4,
      skippedPhotos: 1,
    );
    await _scrollToBackup(tester, 'backup-export');

    await tester.tap(find.byKey(const ValueKey<String>('backup-export')));
    await tester.pumpAndSettle();

    expect(find.text('Export results'), findsOneWidget);
    expect(find.textContaining('Archive ready'), findsOneWidget);
    expect(find.text('File: entresol-2026-12-19_1830.asl'), findsOneWidget);
    expect(
      find.text('Location: Internal storage/Documents/Entresol'),
      findsOneWidget,
    );
    expect(find.text('Photos that could not be included: 1'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Archive ready'), findsNothing);
  });

  testWidgets('импорт показывает список .asl, спрашивает подтверждение', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    final CatalogStore store = env.store;
    store.addAnchor(name: 'Старый якорь', nfcUid: 'OLD-1');
    store.addBox(name: 'Старая коробка', nfcUid: 'OLD-2');
    store.addItem(name: 'Старая вещь');
    env.backup.entries = <BackupFileEntry>[_entry];
    env.backup.pickedCatalog = _archive(
      anchors: 2,
      boxes: 3,
      items: 4,
      photos: 5,
    );
    env.backup.importResult = const BackupImportResult(
      anchorCount: 2,
      boxCount: 3,
      itemCount: 4,
      photoCount: 5,
      repairs: 2,
    );
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();

    expect(find.text('Choose a backup file'), findsOneWidget);
    expect(find.text(_entry.name), findsOneWidget);
    expect(find.text('Another folder…'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey<String>('backup-import-file-${_entry.name}')));
    await tester.pumpAndSettle();

    expect(find.text('Replace data?'), findsOneWidget);
    expect(
      find.text('Current data: anchors 1, boxes 1, items 1, photos 0.'),
      findsOneWidget,
    );
    expect(
      find.text('Archive: anchors 2, boxes 3, items 4, photos 5.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(env.backup.applyCalls, 0);

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey<String>('backup-import-file-${_entry.name}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();

    expect(env.backup.applyCalls, 1);
    expect(env.backup.appliedMode, PhotoStorageMode.database);
    expect(find.textContaining('Data imported'), findsOneWidget);
    expect(find.text('Fixed references: 2'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('отмена «Сохранить как» показывает отмену экспорта', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.exportError = const BackupException(
      BackupErrorKind.saveCancelled,
    );
    await _scrollToBackup(tester, 'backup-export');

    await tester.tap(find.byKey(const ValueKey<String>('backup-export')));
    await tester.pumpAndSettle();

    expect(find.text('Export cancelled'), findsOneWidget);
    expect(
      find.text('Saving was cancelled. The file was not saved.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('ошибка сохранения показывает ошибку экспорта', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.exportError = const BackupException(BackupErrorKind.saveFailed);
    await _scrollToBackup(tester, 'backup-export');

    await tester.tap(find.byKey(const ValueKey<String>('backup-export')));
    await tester.pumpAndSettle();

    expect(find.text('Export failed'), findsOneWidget);
    expect(find.text('Could not save the backup file.'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('битый архив показывает ошибку импорта', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.entries = <BackupFileEntry>[_entry];
    env.backup.pickError = const BackupException(
      BackupErrorKind.damagedArchive,
    );
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey<String>('backup-import-file-${_entry.name}')));
    await tester.pumpAndSettle();

    expect(find.text('Import failed'), findsOneWidget);
    expect(
      find.text('The file is not a valid backup file or is damaged.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('полная очистка каталога удаляет сущности и теги', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    final CatalogStore store = env.store;
    store.addAnchor(name: 'Якорь', nfcUid: 'UID-1');
    store.addBox(name: 'Коробка', nfcUid: 'UID-2');
    store.addItem(name: 'Вещь');
    store.addTagType('Цвет');
    await tester.pumpAndSettle();
    await _scrollToBackup(tester, 'backup-clear');

    await tester.tap(find.byKey(const ValueKey<String>('backup-clear')));
    await tester.pumpAndSettle();

    expect(find.text('Clear the catalog?'), findsOneWidget);
    expect(find.textContaining('anchors — 1'), findsOneWidget);
    expect(find.textContaining('Photo files on disk will remain'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    expect(store.anchors, isEmpty);
    expect(store.boxes, isEmpty);
    expect(store.items, isEmpty);
    expect(store.tagTypes, isEmpty);
    expect(store.tags, isEmpty);
    expect(find.text('Catalog cleared'), findsOneWidget);
  });
}
