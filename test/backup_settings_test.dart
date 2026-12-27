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

const BackupFolder _defaultFolder = BackupFolder(
  locationKind: BackupLocationKind.internalStorage,
  folder: 'Documents/antresol',
  isDefault: true,
);

const BackupFolder _customFolder = BackupFolder(
  uri: 'content://backup/tree/Documents%2FCustom',
  locationKind: BackupLocationKind.internalStorage,
  folder: 'Documents/Custom',
);

const BackupFileEntry _entry = BackupFileEntry(
  uri: 'content://media/external/file/42',
  name: 'antresol-2026-12-27_1520.asl',
  size: 19300000,
);

ExportRecord _record({
  String fileName = 'antresol-2026-12-27_1520.asl',
  int itemCount = 0,
  int skippedPhotos = 0,
}) {
  return ExportRecord(
    exportedAt: DateTime(2026, 12, 27, 15, 20),
    fileName: fileName,
    locationKind: BackupLocationKind.internalStorage,
    folder: 'Documents/antresol',
    anchorCount: 1,
    boxCount: 2,
    itemCount: itemCount,
    photoCount: 3,
    skippedPhotos: skippedPhotos,
    fileSize: 19300000,
    uri: 'content://media/external/file/42',
    tagCount: 4,
    nfcCount: 5,
    durationMs: 1200,
    appVersion: '1.3.0',
    formatVersion: kBackupFormatVersion,
  );
}

class _FakeBackupController extends BackupController {
  _FakeBackupController({required super.store})
    : super(
        service: CatalogBackupService(dataRoot: Directory.systemTemp.path),
        files: FakeBackupFileGateway(),
        backupStore: BackupStore(MemorySettingsStorage()),
        appVersion: '1.3.0',
      );

  BackupExportResult? exportResult;
  BackupException? exportError;
  BackupCatalog? pickedCatalog;
  BackupException? pickError;
  BackupFileEntry? pickedArchive;
  BackupException? pickArchiveError;
  BackupImportResult? importResult;
  BackupException? importError;
  List<BackupFileEntry> entries = <BackupFileEntry>[];
  ExportRecord? lastExportOverride;
  List<ExportRecord>? journalOverride;
  BackupFileEntry? resolvedLastEntry;
  BackupFolder? folderOverride = _defaultFolder;
  bool canResetOverride = false;
  int exportCalls = 0;
  int applyCalls = 0;
  PhotoStorageMode? appliedMode;

  @override
  BackupFolder? get backupFolder => folderOverride;

  @override
  bool get usesDefaultFolder => folderOverride?.isDefault == true;

  @override
  bool get canResetFolder => canResetOverride;

  @override
  ExportRecord? get lastExport => lastExportOverride ?? super.lastExport;

  @override
  List<ExportRecord> get journal => journalOverride ?? super.journal;

  @override
  Future<BackupFileEntry?> resolveExportEntry(ExportRecord record) async =>
      resolvedLastEntry;

  @override
  Future<bool> pickBackupFolder() async {
    folderOverride = _customFolder;
    notifyListeners();
    return true;
  }

  @override
  Future<void> resetBackupFolder() async {
    folderOverride = _defaultFolder;
    notifyListeners();
  }

  @override
  Future<BackupFileEntry?> pickArchiveFile() async {
    final BackupException? error = pickArchiveError;
    if (error != null) {
      throw error;
    }
    return pickedArchive;
  }

  @override
  Future<BackupExportResult> export({
    bool saveAs = false,
    void Function(BackupExportProgress progress)? onProgress,
  }) async {
    exportCalls++;
    final BackupException? error = exportError;
    if (error != null) {
      throw error;
    }
    final BackupExportResult? result = exportResult;
    if (result == null) {
      throw const BackupException(BackupErrorKind.writeFailed);
    }
    onProgress?.call(
      BackupExportProgress(
        done: result.record.photoCount,
        total: result.record.photoCount,
      ),
    );
    lastExportOverride = result.record;
    notifyListeners();
    return result;
  }

  @override
  Future<List<BackupFileEntry>> listArchives(BackupFolder folder) async =>
      entries;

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
    archivePath: 'archive.asl',
    exportedAt: moment,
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

Future<void> _scrollToResults(WidgetTester tester, String key) async {
  await tester.dragUntilVisible(
    find.byKey(ValueKey<String>(key)),
    find.byKey(const ValueKey<String>('backup-results')),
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

void main() {
  testWidgets('в настройках есть раздел «Резервная копия»', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(tester);

    await _scrollToBackup(tester, 'backup-no-exports');
    expect(
      find.text('No backups yet. Create the first one.'),
      findsOneWidget,
    );
    await _scrollToBackup(tester, 'backup-export');
    expect(find.text('Backup', skipOffstage: false), findsOneWidget);
    expect(find.text('Export data'), findsOneWidget);
    expect(find.text('To folder Documents/antresol'), findsOneWidget);

    await _scrollToBackup(tester, 'backup-import');
    expect(find.text('Import data'), findsOneWidget);

    await _scrollToBackup(tester, 'backup-clear');
    expect(find.text('Clear catalog'), findsOneWidget);
  });

  testWidgets('карточка последнего экспорта показывает подробности', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.lastExportOverride = _record(itemCount: 1);
    env.backup.resolvedLastEntry = _entry;
    env.backup.notifyListeners();
    await _scrollToBackup(tester, 'backup-last-export-details');

    expect(find.text('Last export'), findsOneWidget);
    expect(find.text(_record().fileName), findsOneWidget);
    expect(find.textContaining('Changed since then: -1 item'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('backup-last-export-details')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextButton>(
            find.byKey(const ValueKey<String>('backup-last-export-share')),
          )
          .onPressed,
      isNotNull,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('backup-last-export-details')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Export results'), findsOneWidget);
    expect(find.text('Export completed'), findsOneWidget);
    expect(find.text('File'), findsOneWidget);
    expect(find.text('File: ${_record().fileName}'), findsNothing);
    await _scrollToResults(tester, 'backup-results-done');
    expect(find.text('Close'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('backup-results-done')));
    await tester.pumpAndSettle();
    expect(find.text('Export results'), findsNothing);
  });

  testWidgets('карточка сообщает, если файл последнего экспорта пропал', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.lastExportOverride = _record();
    env.backup.resolvedLastEntry = null;
    env.backup.notifyListeners();
    await _scrollToBackup(tester, 'backup-last-export-share');
    await tester.pumpAndSettle();

    expect(
      find.text('The file was not found: it may have been moved or deleted.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextButton>(
            find.byKey(const ValueKey<String>('backup-last-export-share')),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('с экрана результатов открывается весь журнал', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    final ExportRecord newest = _record();
    final ExportRecord older = _record(
      fileName: 'antresol-2026-12-26_2110.asl',
    );
    env.backup.lastExportOverride = newest;
    env.backup.journalOverride = <ExportRecord>[newest, older];
    env.backup.resolvedLastEntry = _entry;
    env.backup.notifyListeners();
    await _scrollToBackup(tester, 'backup-last-export-details');
    await tester.tap(
      find.byKey(const ValueKey<String>('backup-last-export-details')),
    );
    await tester.pumpAndSettle();
    await _scrollToResults(tester, 'backup-results-journal');
    await tester.tap(find.byKey(const ValueKey<String>('backup-results-journal')));
    await tester.pumpAndSettle();

    expect(find.text('Export journal'), findsOneWidget);
    expect(find.text(newest.fileName), findsOneWidget);
    expect(find.text(older.fileName), findsOneWidget);
  });

  testWidgets('из журнала можно перейти к импорту выбранного файла', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    final ExportRecord newest = _record();
    final ExportRecord older = _record(
      fileName: 'antresol-2026-12-26_2110.asl',
    );
    env.backup.lastExportOverride = newest;
    env.backup.journalOverride = <ExportRecord>[newest, older];
    env.backup.resolvedLastEntry = _entry;
    env.backup.pickedCatalog = _archive(anchors: 1);
    env.backup.notifyListeners();
    await _scrollToBackup(tester, 'backup-export');
    await tester.tap(find.byKey(const ValueKey<String>('backup-export-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export journal'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(older.fileName));
    await tester.pumpAndSettle();
    await _scrollToResults(tester, 'backup-results-import');
    expect(find.text('Import from this file'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('backup-results-import')));
    await tester.pumpAndSettle();
    expect(find.text('Import confirmation'), findsOneWidget);
  });

  testWidgets('пустой каталог предупреждает перед экспортом', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    await _scrollToBackup(tester, 'backup-export');

    await tester.tap(find.byKey(const ValueKey<String>('backup-export')));
    await tester.pumpAndSettle();

    expect(find.text('Catalog is empty'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(env.backup.exportCalls, 0);
  });

  testWidgets('экспорт показывает экран результатов и возвращается', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.store.addItem(name: 'Вещь');
    await tester.pumpAndSettle();
    env.backup.exportResult = BackupExportResult(record: _record());
    env.backup.resolvedLastEntry = _entry;
    await _scrollToBackup(tester, 'backup-export');

    await tester.tap(find.byKey(const ValueKey<String>('backup-export')));
    await tester.pumpAndSettle();

    expect(env.backup.exportCalls, 1);
    expect(find.text('Export results'), findsOneWidget);
    expect(find.text('Export completed'), findsOneWidget);
    expect(find.text(_record().fileName), findsOneWidget);

    await _scrollToResults(tester, 'backup-results-done');
    expect(find.text('Close'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('backup-results-done')));
    await tester.pumpAndSettle();
    expect(find.text('Export results'), findsNothing);
    expect(find.text('Export data'), findsOneWidget);
  });

  testWidgets('импорт из последнего экспорта проходит подтверждение', (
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
    env.backup.lastExportOverride = _record(itemCount: 1);
    env.backup.resolvedLastEntry = _entry;
    env.backup.entries = <BackupFileEntry>[
      const BackupFileEntry(
        uri: 'content://media/external/file/41',
        name: 'antresol-2026-12-26_2110.asl',
      ),
    ];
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
    await tester.pumpAndSettle();
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();

    expect(find.text('Import data'), findsOneWidget);
    expect(
      find.text('Where should the data come from? The current catalog will be replaced.'),
      findsOneWidget,
    );
    expect(find.text('Last export'), findsOneWidget);
    expect(find.text('File found'), findsOneWidget);
    expect(find.text('Import from this file'), findsOneWidget);
    expect(find.text('Choose another file…'), findsOneWidget);
    expect(find.text('Recent copies'), findsOneWidget);
    expect(find.text('antresol-2026-12-26_2110.asl'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('backup-import-from-last')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Import confirmation'), findsOneWidget);
    expect(find.text('Now'), findsOneWidget);
    expect(find.text('In the file'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey<String>('backup-import-safety')),
          )
          .value,
      isFalse,
    );

    await tester.tap(find.byKey(const ValueKey<String>('backup-import-start')));
    await tester.pumpAndSettle();

    expect(env.backup.applyCalls, 1);
    expect(env.backup.appliedMode, PhotoStorageMode.database);
    expect(find.textContaining('Data imported'), findsOneWidget);
    expect(find.text('Fixed references: 2'), findsOneWidget);
    expect(find.text('To catalog'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('backup-import-to-catalog')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Import confirmation'), findsNothing);
    expect(find.text('Import data'), findsOneWidget);
  });

  testWidgets('страховочная копия включается в подтверждении импорта', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.store.addItem(name: 'Старая вещь');
    env.backup.lastExportOverride = _record(itemCount: 1);
    env.backup.resolvedLastEntry = _entry;
    env.backup.pickedCatalog = _archive(anchors: 1);
    env.backup.exportResult = BackupExportResult(record: _record());
    await tester.pumpAndSettle();
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('backup-import-from-last')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('backup-import-safety')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('backup-import-start')));
    await tester.pumpAndSettle();

    expect(env.backup.exportCalls, 1);
    expect(env.backup.applyCalls, 1);
    expect(find.textContaining('Data imported'), findsOneWidget);
  });

  testWidgets('сбой страховочной копии отменяет импорт', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.store.addItem(name: 'Старая вещь');
    env.backup.lastExportOverride = _record(itemCount: 1);
    env.backup.resolvedLastEntry = _entry;
    env.backup.pickedCatalog = _archive(anchors: 1);
    env.backup.exportError = const BackupException(
      BackupErrorKind.saveFailed,
    );
    await tester.pumpAndSettle();
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('backup-import-from-last')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('backup-import-safety')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('backup-import-start')));
    await tester.pumpAndSettle();

    expect(env.backup.applyCalls, 0);
    expect(
      find.textContaining('Could not save the current data. Import cancelled.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('другой файл импортируется через системный выбор', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.entries = <BackupFileEntry>[];
    env.backup.pickedArchive = _entry;
    env.backup.pickedCatalog = _archive(anchors: 1);
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('backup-import-other-file')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Import confirmation'), findsOneWidget);
    expect(env.backup.exportCalls, 0);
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
    expect(
      find.textContaining('Photo files on disk will remain'),
      findsOneWidget,
    );
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    expect(store.anchors, isEmpty);
    expect(store.boxes, isEmpty);
    expect(store.items, isEmpty);
    expect(store.tagTypes, isEmpty);
    expect(store.tags, isEmpty);
    expect(find.text('Catalog cleared'), findsOneWidget);
  });

  testWidgets('папку можно сменить и сбросить из меню экспорта', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.folderOverride = _customFolder;
    env.backup.canResetOverride = true;
    env.backup.notifyListeners();
    await _scrollToBackup(tester, 'backup-export');
    await tester.tap(find.byKey(const ValueKey<String>('backup-export-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Change folder…'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(env.backup.folderOverride, _defaultFolder);
    expect(find.text('Default folder selected'), findsOneWidget);
    await _scrollToBackup(tester, 'backup-export');
    expect(find.text('To folder Documents/antresol'), findsOneWidget);
  });
}
