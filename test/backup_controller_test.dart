import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/backup/backup_format.dart';
import 'package:katalogizator/data/backup/backup_service.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/features/settings/backup_controller.dart';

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

  test(
    'экспорт кладёт архив во временную папку и отдаёт его на «Поделиться»',
    () async {
      final CatalogStore store = CatalogStore();
      store.addAnchor(name: 'Якорь', nfcUid: 'UID-1');
      final List<String> shared = <String>[];
      final BackupController controller = BackupController(
        service: CatalogBackupService(
          dataRoot: tempDir.path,
          encodePhoto: (bytes) async => bytes,
        ),
        store: store,
        pickArchive: () async => null,
        shareArchive: (String path) async => shared.add(path),
        temporaryDirectory: () async => tempDir,
        now: () => DateTime(2026, 12, 19, 18, 30),
      );

      final BackupExportResult result = await controller.export();

      expect(shared, <String>[result.filePath]);
      expect(File(result.filePath).existsSync(), isTrue);
      expect(result.filePath, endsWith('katalogizator-2026-12-19_1830.zip'));
      expect(result.filePath, contains('katalogizator-backup'));
      expect(result.anchorCount, 1);
    },
  );

  test('старые временные архивы удаляются перед новым экспортом', () async {
    final Directory backupDir = Directory(
      '${tempDir.path}/katalogizator-backup',
    )..createSync(recursive: true);
    final File old = File('${backupDir.path}/old.zip')
      ..writeAsBytesSync(<int>[1, 2, 3]);
    final BackupController controller = BackupController(
      service: CatalogBackupService(dataRoot: tempDir.path),
      store: CatalogStore(),
      pickArchive: () async => null,
      shareArchive: (_) async {},
      temporaryDirectory: () async => tempDir,
      now: () => DateTime(2026, 12, 19, 18, 30),
    );

    await controller.export();

    expect(old.existsSync(), isFalse);
  });

  test('выбор файла можно отменить', () async {
    final BackupController controller = BackupController(
      service: CatalogBackupService(dataRoot: tempDir.path),
      store: CatalogStore(),
      pickArchive: () async => null,
      shareArchive: (_) async {},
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
      final String zipPath = '${tempDir.path}/backup.zip';
      await service.export(source.snapshot(), zipPath);
      final BackupController controller = BackupController(
        service: service,
        store: CatalogStore(),
        pickArchive: () async => zipPath,
        shareArchive: (_) async {},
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
      'katalogizator-2026-01-02_0304.zip',
    );
  });
}
