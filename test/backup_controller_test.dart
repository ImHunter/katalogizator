import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/data/backup/backup_files.dart';
import 'package:katalogizator/data/backup/backup_format.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';
import 'package:katalogizator/data/backup/backup_service.dart';
import 'package:katalogizator/data/backup/backup_store.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/features/settings/backup_controller.dart';

import 'support/fake_backup_files.dart';

const BackupFolder _folder = BackupFolder(
  uri: 'content://backup/tree/Documents%2FEntresol',
  locationKind: BackupLocationKind.internalStorage,
  folder: 'Documents/Entresol',
);

const BackupFolder _defaultFolder = BackupFolder(
  locationKind: BackupLocationKind.internalStorage,
  folder: 'Documents/antresol',
  isDefault: true,
);

const SavedBackupFile _savedFile = SavedBackupFile(
  fileName: 'backup.asl',
  locationKind: BackupLocationKind.internalStorage,
  folder: 'Documents/Entresol',
);

const SavedBackupFile _savedDefaultFile = SavedBackupFile(
  fileName: 'antresol-2026-12-19_1830.asl',
  locationKind: BackupLocationKind.internalStorage,
  folder: 'Documents/antresol',
  uri: 'content://media/external/file/1',
);

void main() {
  late Directory tempDir;
  late FakeBackupFileGateway files;
  late MemorySettingsStorage settings;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync(
      'katalogizator_controller_test_',
    );
    files = FakeBackupFileGateway();
    settings = MemorySettingsStorage();
  });

  tearDown(() async {
    for (int attempt = 0; attempt < 5; attempt++) {
      if (!tempDir.existsSync()) {
        break;
      }
      try {
        tempDir.deleteSync(recursive: true);
        break;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  BackupController buildController({
    CatalogStore? store,
    DateTime Function()? now,
    CatalogBackupService? service,
  }) {
    return BackupController(
      service:
          service ??
          CatalogBackupService(
            dataRoot: tempDir.path,
            encodePhoto: (bytes) async => bytes,
          ),
      store: store ?? CatalogStore(),
      files: files,
      backupStore: BackupStore(settings),
      appVersion: '1.3.0',
      temporaryDirectory: () async => tempDir,
      now: now ?? () => DateTime(2026, 12, 19, 18, 30),
    );
  }

  test(
    'экспорт сохраняет архив в выбранную папку, пишет журнал и убирает временный архив',
    () async {
      final CatalogStore store = CatalogStore();
      store.addAnchor(name: 'Якорь', nfcUid: 'UID-1');
      files.pickedFolder = _folder;
      final List<String> offeredPaths = <String>[];
      String? suggestedName;
      BackupFolder? savedFolder;
      files.onSaveToFolder = (
        String archivePath,
        String name,
        BackupFolder folder,
      ) async {
        offeredPaths.add(archivePath);
        suggestedName = name;
        savedFolder = folder;
        expect(File(archivePath).existsSync(), isTrue);
        return const SavedBackupFile(
          fileName: 'my-backup.asl',
          locationKind: BackupLocationKind.internalStorage,
          folder: 'Documents/Entresol',
        );
      };
      final BackupController controller = buildController(store: store);

      final BackupExportResult result = await controller.export();

      expect(files.pickFolderCalls, 1);
      expect(files.saveToFolderCalls, 1);
      expect(files.saveAsCalls, 0);
      expect(offeredPaths, hasLength(1));
      expect(offeredPaths.single, endsWith('antresol-2026-12-19_1830.asl'));
      expect(offeredPaths.single, contains('entresol-backup'));
      expect(suggestedName, 'antresol-2026-12-19_1830.asl');
      expect(savedFolder, _folder);
      expect(controller.backupFolder, _folder);
      expect(result.record.fileName, 'my-backup.asl');
      expect(result.record.anchorCount, 1);
      expect(result.record.photoCount, 0);
      expect(result.record.tagCount, 0);
      expect(result.record.nfcCount, 1);
      expect(result.record.appVersion, '1.3.0');
      expect(result.record.formatVersion, kBackupFormatVersion);
      expect(File(offeredPaths.single).existsSync(), isFalse);
      expect(controller.lastExport, isNotNull);
      expect(controller.lastExport!.fileName, 'my-backup.asl');
      expect(
        controller.lastExport!.exportedAt,
        DateTime(2026, 12, 19, 18, 30),
      );

      final BackupController reloaded = buildController();
      await reloaded.load();
      expect(reloaded.backupFolder?.uri, _folder.uri);
      expect(reloaded.lastExport?.fileName, 'my-backup.asl');
    },
  );

  test('экспорт в уже выбранную папку не открывает выбор папки', () async {
    files.pickedFolder = _folder;
    files.onSaveToFolder = (String path, String name, BackupFolder folder) async {
      return _savedFile;
    };
    final BackupController controller = buildController();
    expect(await controller.pickBackupFolder(), isTrue);
    files.onPickFolder = () => throw StateError('выбор папки не ожидался');

    final BackupExportResult result = await controller.export();

    expect(files.pickFolderCalls, 1);
    expect(files.saveToFolderCalls, 1);
    expect(result.record.fileName, 'backup.asl');
  });

  test('экспорт через «Сохранить как» использует системный диалог', () async {
    files.onSaveAs = (String path, String name) async => _savedFile;
    final BackupController controller = buildController();

    final BackupExportResult result = await controller.export(saveAs: true);

    expect(files.saveAsCalls, 1);
    expect(files.saveToFolderCalls, 0);
    expect(files.pickFolderCalls, 0);
    expect(controller.backupFolder, isNull);
    expect(controller.lastExport?.fileName, 'backup.asl');
    expect(result.record.fileName, 'backup.asl');
  });

  test('отмена выбора папки отменяет экспорт', () async {
    final BackupController controller = buildController();

    await expectLater(
      controller.export(),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.saveCancelled,
        ),
      ),
    );
    expect(files.saveToFolderCalls, 0);
    expect(controller.lastExport, isNull);
  });

  test('ошибка записи в папку сообщается как saveFailed', () async {
    files.pickedFolder = _folder;
    files.onSaveToFolder = (String path, String name, BackupFolder folder) {
      throw StateError('нет места');
    };
    final BackupController controller = buildController();

    await expectLater(
      controller.export(),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.saveFailed,
        ),
      ),
    );
    expect(controller.lastExport, isNull);
  });

  test('недоступная папка забывается, чтобы выбрать другую', () async {
    files.pickedFolder = _folder;
    final BackupController controller = buildController();
    expect(await controller.pickBackupFolder(), isTrue);
    files.onSaveToFolder = (String path, String name, BackupFolder folder) {
      throw const BackupException(BackupErrorKind.folderUnavailable);
    };

    await expectLater(
      controller.export(),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.folderUnavailable,
        ),
      ),
    );
    expect(controller.backupFolder, isNull);

    final BackupController reloaded = buildController();
    await reloaded.load();
    expect(reloaded.backupFolder, isNull);
  });

  test('архив без расширения .asl отклоняется до чтения', () async {
    final BackupController controller = buildController();
    final BackupFileEntry entry = BackupFileEntry(
      uri: 'content://backup/tree/1/document/2',
      name: 'backup.zip',
    );

    await expectLater(
      controller.inspectArchive(entry),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.wrongExtension,
        ),
      ),
    );
    expect(files.openArchiveCalls, 0);
  });

  test('список архивов фильтруется по .asl и сортируется по дате', () async {
    files.entries = <BackupFileEntry>[
      BackupFileEntry(
        uri: 'u-old',
        name: 'old.asl',
        modifiedAt: DateTime(2026, 12, 1),
      ),
      const BackupFileEntry(uri: 'u-note', name: 'note.txt'),
      BackupFileEntry(
        uri: 'u-new',
        name: 'new.ASL',
        modifiedAt: DateTime(2026, 12, 3),
      ),
      const BackupFileEntry(uri: 'u-none', name: 'no-date.asl'),
    ];
    final BackupController controller = buildController();

    final List<BackupFileEntry> entries = await controller.listArchives(
      _folder,
    );

    expect(
      entries.map((BackupFileEntry e) => e.name).toList(),
      <String>['new.ASL', 'old.asl', 'no-date.asl'],
    );
  });

  test(
    'выбранный архив проверяется, а временная копия удаляется после импорта',
    () async {
      final CatalogStore source = CatalogStore();
      source.addAnchor(name: 'Якорь', nfcUid: 'UID-1');
      final CatalogBackupService service = CatalogBackupService(
        dataRoot: tempDir.path,
      );
      final String archivePath = '${tempDir.path}/backup.asl';
      await service.export(source.snapshot(), archivePath);
      final BackupFileEntry entry = BackupFileEntry(
        uri: 'content://backup/tree/1/document/2',
        name: 'backup.asl',
      );
      files.onOpenArchive = (BackupFileEntry _) async => archivePath;
      final CatalogStore target = CatalogStore();
      final BackupController controller = buildController(
        store: target,
        service: service,
      );

      final BackupCatalog catalog = await controller.inspectArchive(entry);
      expect(catalog.anchorCount, 1);
      expect(File(archivePath).existsSync(), isTrue);

      await controller.applyImport(
        catalog,
        mode: PhotoStorageMode.database,
      );

      expect(target.anchors, hasLength(1));
      expect(File(archivePath).existsSync(), isFalse);
    },
  );

  test('отмена импорта удаляет временную копию файла', () async {
    final CatalogStore source = CatalogStore();
    source.addAnchor(name: 'Якорь');
    final CatalogBackupService service = CatalogBackupService(
      dataRoot: tempDir.path,
    );
    final String archivePath = '${tempDir.path}/backup.asl';
    await service.export(source.snapshot(), archivePath);
    files.onOpenArchive = (BackupFileEntry _) async => archivePath;
    final BackupController controller = buildController(service: service);
    await controller.inspectArchive(
      const BackupFileEntry(
        uri: 'content://backup/tree/1/document/2',
        name: 'backup.asl',
      ),
    );
    expect(File(archivePath).existsSync(), isTrue);

    await controller.discardPendingImport();

    expect(File(archivePath).existsSync(), isFalse);
  });

  test('старые временные архивы удаляются перед новым экспортом', () async {
    final Directory backupDir = Directory('${tempDir.path}/entresol-backup')
      ..createSync(recursive: true);
    final File old = File('${backupDir.path}/old.zip')
      ..writeAsBytesSync(<int>[1, 2, 3]);
    files.pickedFolder = _folder;
    files.onSaveToFolder = (String path, String name, BackupFolder folder) async {
      return _savedFile;
    };
    final BackupController controller = buildController();

    await controller.export();

    expect(old.existsSync(), isFalse);
  });

  test('имя архива без минут с ведущим нулём', () {
    expect(
      backupFileName(DateTime(2026, 1, 2, 3, 4)),
      'antresol-2026-01-02_0304.asl',
    );
  });

  test('на Android 10+ экспорт сам пишет в папку по умолчанию', () async {
    files.defaultFolderValue = _defaultFolder;
    files.savedDefault = _savedDefaultFile;
    final CatalogStore store = CatalogStore();
    store.addAnchor(name: 'Якорь');
    final BackupController controller = buildController(store: store);
    await controller.load();

    final BackupExportResult result = await controller.export();

    expect(files.pickFolderCalls, 0);
    expect(files.saveToFolderCalls, 0);
    expect(files.saveToDefaultCalls, 1);
    expect(controller.usesDefaultFolder, isTrue);
    expect(result.record.folder, 'Documents/antresol');
    expect(result.record.uri, 'content://media/external/file/1');
    expect(result.folderFallback, isFalse);
  });

  test('недоступная выбранная папка откатывает экспорт в папку по умолчанию', () async {
    files.defaultFolderValue = _defaultFolder;
    files.pickedFolder = _folder;
    files.onSaveToFolder = (String path, String name, BackupFolder folder) {
      throw const BackupException(BackupErrorKind.folderUnavailable);
    };
    files.savedDefault = _savedDefaultFile;
    final BackupController controller = buildController();
    await controller.load();
    expect(await controller.pickBackupFolder(), isTrue);

    final BackupExportResult result = await controller.export();

    expect(files.saveToDefaultCalls, 1);
    expect(controller.chosenFolder, isNull);
    expect(controller.usesDefaultFolder, isTrue);
    expect(result.folderFallback, isTrue);
    expect(result.record.folder, 'Documents/antresol');
  });

  test('файл последнего экспорта проверяется по URI', () async {
    files.defaultFolderValue = _defaultFolder;
    files.savedDefault = _savedDefaultFile;
    files.onFileInfo = (String uri) async => uri == _savedDefaultFile.uri
        ? const BackupFileInfo(name: 'antresol.asl', size: 123)
        : null;
    final BackupController controller = buildController();
    await controller.load();
    final BackupExportResult result = await controller.export();

    final BackupFileEntry? entry = await controller.resolveExportEntry(
      result.record,
    );

    expect(entry, isNotNull);
    expect(entry!.uri, _savedDefaultFile.uri);
    expect(entry.name, 'antresol.asl');
    expect(entry.size, 123);

    await controller.shareExport(result.record);
    expect(files.shareCalls, 1);
  });
}
