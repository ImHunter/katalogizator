import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/backup/backup_format.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';
import 'package:katalogizator/data/backup/backup_service.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/features/settings/backup_controller.dart';
import 'package:katalogizator/features/settings/settings_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

class _FakeBackupController extends BackupController {
  _FakeBackupController({required super.store})
    : super(
        service: CatalogBackupService(dataRoot: Directory.systemTemp.path),
        pickArchive: () async => null,
        saveArchive: (_, _) async => null,
      );

  BackupExportResult? exportResult;
  BackupException? exportError;
  BackupCatalog? pickedCatalog;
  BackupException? pickError;
  BackupImportResult? importResult;
  BackupException? importError;
  int applyCalls = 0;
  PhotoStorageMode? appliedMode;

  @override
  Future<BackupExportResult> export({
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
  Future<BackupCatalog?> pickAndInspect() async {
    final BackupException? error = pickError;
    if (error != null) {
      throw error;
    }
    return pickedCatalog;
  }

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
      Provider<BackupController>.value(value: controller),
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
    find.byType(ListView),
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

    await _scrollToBackup(tester, 'backup-import');

    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Export catalog'), findsOneWidget);
    expect(find.text('Import catalog'), findsOneWidget);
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
        folder: 'Download/Entresol',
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
      find.text('Location: Internal storage/Download/Entresol'),
      findsOneWidget,
    );
    expect(find.text('Photos that could not be included: 1'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Archive ready'), findsNothing);
  });

  testWidgets('импорт спрашивает подтверждение и показывает объём замены', (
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

    expect(find.text('Replace catalog?'), findsOneWidget);
    expect(
      find.text('Current catalog: anchors 1, boxes 1, items 1, photos 0.'),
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
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();

    expect(env.backup.applyCalls, 1);
    expect(env.backup.appliedMode, PhotoStorageMode.database);
    expect(find.textContaining('Catalog imported'), findsOneWidget);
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
    env.backup.pickError = const BackupException(
      BackupErrorKind.damagedArchive,
    );
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();

    expect(find.text('Import failed'), findsOneWidget);
    expect(
      find.text('The file is not a valid backup file or is damaged.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('файл без расширения резервной копии не принимается', (
    WidgetTester tester,
  ) async {
    final ({
      AppSettings settings,
      CatalogStore store,
      _FakeBackupController backup,
    })
    env = await _pumpSettings(tester);
    env.backup.pickError = const BackupException(
      BackupErrorKind.wrongExtension,
    );
    await _scrollToBackup(tester, 'backup-import');

    await tester.tap(find.byKey(const ValueKey<String>('backup-import')));
    await tester.pumpAndSettle();

    expect(find.text('Import failed'), findsOneWidget);
    expect(
      find.text('Select a backup file with the .asl extension.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });
}
