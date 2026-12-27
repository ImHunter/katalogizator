import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/data/backup/backup_files.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';
import 'package:katalogizator/data/backup/backup_store.dart';

ExportRecord _record(int day, {String? fileName}) {
  final String paddedDay = day.toString().padLeft(2, '0');
  return ExportRecord(
    exportedAt: DateTime(2026, 12, day, 15, 20),
    fileName: fileName ?? 'antresol-2026-12-$paddedDay.asl',
    locationKind: BackupLocationKind.internalStorage,
    folder: 'Documents/Entresol',
    anchorCount: 1,
    boxCount: 2,
    itemCount: 3,
    photoCount: 4,
    skippedPhotos: 0,
  );
}

void main() {
  test('папка резервных копий сохраняется и читается', () async {
    final MemorySettingsStorage storage = MemorySettingsStorage();
    final BackupStore store = BackupStore(storage);
    const BackupFolder folder = BackupFolder(
      uri: 'content://backup/tree/Documents%2FEntresol',
      locationKind: BackupLocationKind.internalStorage,
      folder: 'Documents/Entresol',
    );

    await store.saveFolder(folder);
    final BackupFolder? loaded = await store.loadFolder();

    expect(loaded, isNotNull);
    expect(loaded!.uri, folder.uri);
    expect(loaded.locationKind, BackupLocationKind.internalStorage);
    expect(loaded.folder, 'Documents/Entresol');

    await store.saveFolder(null);
    expect(await store.loadFolder(), isNull);
  });

  test('журнал хранит последние 20 экспортов, новые первыми', () async {
    final BackupStore store = BackupStore(MemorySettingsStorage());
    final List<ExportRecord> records = <ExportRecord>[
      for (int day = 20; day >= 1; day--) _record(day),
    ];

    await store.saveJournal(records);
    final List<ExportRecord> loaded = await store.loadJournal();

    expect(loaded, hasLength(BackupStore.maxJournalEntries));
    expect(loaded.first.fileName, 'antresol-2026-12-20.asl');
    expect(loaded.last.fileName, 'antresol-2026-12-01.asl');
    expect(loaded.first.folder, 'Documents/Entresol');
    expect(loaded.first.anchorCount, 1);
    expect(loaded.first.photoCount, 4);
  });

  test('запись журнала переживает цикл сохранения и чтения', () async {
    final BackupStore store = BackupStore(MemorySettingsStorage());
    final ExportRecord record = ExportRecord(
      exportedAt: DateTime(2026, 12, 27, 15, 20),
      fileName: 'my-backup.asl',
      locationKind: BackupLocationKind.internalStorage,
      folder: 'Documents/antresol',
      anchorCount: 12,
      boxCount: 40,
      itemCount: 215,
      photoCount: 180,
      skippedPhotos: 2,
      fileSize: 19300000,
      uri: 'content://media/external/file/42',
      tagCount: 9,
      nfcCount: 52,
      durationMs: 1234,
      appVersion: '1.3.0',
      formatVersion: 1,
    );

    await store.saveJournal(<ExportRecord>[record]);
    final List<ExportRecord> loaded = await store.loadJournal();

    expect(loaded, hasLength(1));
    expect(loaded.single.fileName, 'my-backup.asl');
    expect(loaded.single.exportedAt, record.exportedAt);
    expect(loaded.single.locationKind, record.locationKind);
    expect(loaded.single.skippedPhotos, 2);
    expect(loaded.single.fileSize, 19300000);
    expect(loaded.single.uri, 'content://media/external/file/42');
    expect(loaded.single.tagCount, 9);
    expect(loaded.single.nfcCount, 52);
    expect(loaded.single.durationMs, 1234);
    expect(loaded.single.appVersion, '1.3.0');
    expect(loaded.single.formatVersion, 1);
  });

  test('журнал версии 1 читается без новых полей', () async {
    final BackupStore store = BackupStore(
      MemorySettingsStorage(<String, String>{
        'backup.exportJournal':
            '{"version":1,"entries":[{"exportedAt":"2026-12-20T10:20:00.000Z",'
            '"fileName":"entresol-2026-12-20_1020.asl","locationKind":"internalStorage",'
            '"folder":"Documents/Entresol","anchorCount":2,"boxCount":3,'
            '"itemCount":4,"photoCount":5,"skippedPhotos":0}]}',
      }),
    );

    final List<ExportRecord> loaded = await store.loadJournal();

    expect(loaded, hasLength(1));
    expect(loaded.single.fileName, 'entresol-2026-12-20_1020.asl');
    expect(loaded.single.anchorCount, 2);
    expect(loaded.single.fileSize, isNull);
    expect(loaded.single.uri, isNull);
    expect(loaded.single.tagCount, isNull);
    expect(loaded.single.appVersion, isNull);
  });

  test('испорченный журнал не ломает загрузку', () async {
    final BackupStore store = BackupStore(
      MemorySettingsStorage(<String, String>{
        'backup.exportJournal': 'не json',
      }),
    );

    expect(await store.loadJournal(), isEmpty);
  });
}
