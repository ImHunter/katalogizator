import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/backup/backup_format.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';
import 'package:katalogizator/data/backup/backup_service.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/features/settings/backup_controller.dart';

const SavedBackupFile _savedFile = SavedBackupFile(
  fileName: 'backup.asl',
  locationKind: BackupLocationKind.downloads,
  folder: 'Entresol',
);

Future<SavedBackupFile?> _saveSucceeded(String path, String name) async =>
    _savedFile;

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync(
      'katalogizator_controller_test_',
    );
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

  test('экспорт собирает архив, сохраняет его через «Сохранить как» и возвращает место', () async {
    final CatalogStore store = CatalogStore();
    store.addAnchor(name: 'Якорь', nfcUid: 'UID-1');
    final List<String> offeredPaths = <String>[];
    String? suggestedName;
    final BackupController controller = BackupController(
      service: CatalogBackupService(
        dataRoot: tempDir.path,
        encodePhoto: (bytes) async => bytes,
      ),
      store: store,
      pickArchive: () async => null,
      saveArchive: (String archivePath, String name) async {
        offeredPaths.add(archivePath);
        suggestedName = name;
        expect(File(archivePath).existsSync(), isTrue);
        return const SavedBackupFile(
          fileName: 'my-backup.asl',
          locationKind: BackupLocationKind.internalStorage,
          folder: 'Download/Entresol',
        );
      },
      temporaryDirectory: () async => tempDir,
      now: () => DateTime(2026, 12, 19, 18, 30),
    );

    final BackupExportResult result = await controller.export();

    expect(offeredPaths, hasLength(1));
    expect(offeredPaths.single, endsWith('entresol-2026-12-19_1830.asl'));
    expect(offeredPaths.single, contains('entresol-backup'));
    expect(suggestedName, 'entresol-2026-12-19_1830.asl');
    expect(result.saved.fileName, 'my-backup.asl');
    expect(result.saved.locationKind, BackupLocationKind.internalStorage);
    expect(result.saved.folder, 'Download/Entresol');
    expect(result.anchorCount, 1);
    expect(File(offeredPaths.single).existsSync(), isFalse);
  });

  test('старые временные архивы удаляются перед новым экспортом', () async {
    final Directory backupDir = Directory('${tempDir.path}/entresol-backup')
      ..createSync(recursive: true);
    final File old = File('${backupDir.path}/old.zip')
      ..writeAsBytesSync(<int>[1, 2, 3]);
    final BackupController controller = BackupController(
      service: CatalogBackupService(dataRoot: tempDir.path),
      store: CatalogStore(),
      pickArchive: () async => null,
      saveArchive: _saveSucceeded,
      temporaryDirectory: () async => tempDir,
      now: () => DateTime(2026, 12, 19, 18, 30),
    );

    await controller.export();

    expect(old.existsSync(), isFalse);
  });

  test(
    'отмена сохранения отменяет экспорт и убирает временный архив',
    () async {
      String? offeredPath;
      final BackupController controller = BackupController(
        service: CatalogBackupService(dataRoot: tempDir.path),
        store: CatalogStore(),
        pickArchive: () async => null,
        saveArchive: (String archivePath, String name) async {
          offeredPath = archivePath;
          return null;
        },
        temporaryDirectory: () async => tempDir,
        now: () => DateTime(2026, 12, 19, 18, 30),
      );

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
      expect(offeredPath, isNotNull);
      expect(File(offeredPath!).existsSync(), isFalse);
    },
  );

  test('ошибка сохранения сообщается как saveFailed', () async {
    String? offeredPath;
    final BackupController controller = BackupController(
      service: CatalogBackupService(dataRoot: tempDir.path),
      store: CatalogStore(),
      pickArchive: () async => null,
      saveArchive: (String archivePath, String name) async {
        offeredPath = archivePath;
        throw StateError('нет места');
      },
      temporaryDirectory: () async => tempDir,
      now: () => DateTime(2026, 12, 19, 18, 30),
    );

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
    expect(offeredPath, isNotNull);
    expect(File(offeredPath!).existsSync(), isFalse);
  });

  test('выбор файла можно отменить', () async {
    final BackupController controller = BackupController(
      service: CatalogBackupService(dataRoot: tempDir.path),
      store: CatalogStore(),
      pickArchive: () async => null,
      saveArchive: _saveSucceeded,
      temporaryDirectory: () async => tempDir,
    );

    expect(await controller.pickAndInspect(), isNull);
  });

  test(
    'выбранный архив проверяется и возвращается для подтверждения',
    () async {
      final CatalogStore source = CatalogStore();
      source.addAnchor(name: 'Якорь', nfcUid: 'UID-1');
      final CatalogBackupService service = CatalogBackupService(
        dataRoot: tempDir.path,
      );
      final String archivePath = '${tempDir.path}/backup.asl';
      await service.export(source.snapshot(), archivePath);
      final BackupController controller = BackupController(
        service: service,
        store: CatalogStore(),
        pickArchive: () async => archivePath,
        saveArchive: _saveSucceeded,
        temporaryDirectory: () async => tempDir,
      );

      final BackupCatalog? catalog = await controller.pickAndInspect();

      expect(catalog, isNotNull);
      expect(catalog!.anchorCount, 1);
    },
  );

  test('имя архива без минут с ведущим нулём', () {
    expect(
      backupFileName(DateTime(2026, 1, 2, 3, 4)),
      'entresol-2026-01-02_0304.asl',
    );
  });

  test('файл с расширением .zip отклоняется до чтения', () async {
    bool picked = false;
    final BackupController controller = BackupController(
      service: CatalogBackupService(dataRoot: tempDir.path),
      store: CatalogStore(),
      pickArchive: () async {
        picked = true;
        return '${tempDir.path}/backup.zip';
      },
      saveArchive: _saveSucceeded,
      temporaryDirectory: () async => tempDir,
    );

    await expectLater(
      controller.pickAndInspect(),
      throwsA(
        isA<BackupException>().having(
          (BackupException e) => e.kind,
          'kind',
          BackupErrorKind.wrongExtension,
        ),
      ),
    );
    expect(picked, isTrue);
  });
}
