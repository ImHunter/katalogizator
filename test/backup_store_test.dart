import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/core/settings/memory_settings_storage.dart';
import 'package:katalogizator/data/backup/backup_files.dart';
import 'package:katalogizator/data/backup/backup_save_info.dart';
import 'package:katalogizator/data/backup/backup_store.dart';

ExportRecord _record(int day, {String? fileName}) {
  final String paddedDay = day.toString().padLeft(2, '0');
  return ExportRecord(
    exportedAt: DateTime(2026, 12, day, 15, 20),
    fileName: fileName ?? 'entresol-2026-12-$paddedDay.asl',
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
    expect(loaded.first.fileName, 'entresol-2026-12-20.asl');
    expect(loaded.last.fileName, 'entresol-2026-12-01.asl');
    expect(loaded.first.folder, 'Documents/Entresol');
    expect(loaded.first.anchorCount, 1);
    expect(loaded.first.photoCount, 4);
  });

  test('запись журнала переживает цикл сохранения и чтения', () async {
    final BackupStore store = BackupStore(MemorySettingsStorage());
    final ExportRecord record = _record(27, fileName: 'my-backup.asl');

    await store.saveJournal(<ExportRecord>[record]);
    final List<ExportRecord> loaded = await store.loadJournal();

    expect(loaded, hasLength(1));
    expect(loaded.single.fileName, 'my-backup.asl');
    expect(loaded.single.exportedAt, record.exportedAt);
    expect(loaded.single.locationKind, record.locationKind);
    expect(loaded.single.skippedPhotos, 0);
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
