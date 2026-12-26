import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/data/backup/backup_save_info.dart';

void main() {
  test('отмена сохранения — null', () {
    expect(
      savedBackupFileFromPlatform(null, fallbackName: 'fallback.asl'),
      isNull,
    );
  });

  test('внутреннее хранилище разбирается с папкой', () {
    final SavedBackupFile? saved = savedBackupFileFromPlatform(
      <Object?, Object?>{
        'name': 'entresol-2026-12-19_1830.asl',
        'kind': 'internal',
        'folder': 'Download/Entresol',
        'provider': null,
      },
      fallbackName: 'fallback.asl',
    );

    expect(saved, isNotNull);
    expect(saved!.fileName, 'entresol-2026-12-19_1830.asl');
    expect(saved.locationKind, BackupLocationKind.internalStorage);
    expect(saved.folder, 'Download/Entresol');
    expect(saved.providerName, isNull);
  });

  test('загрузки и SD-карта различаются', () {
    final SavedBackupFile? downloads = savedBackupFileFromPlatform(
      <Object?, Object?>{'kind': 'downloads'},
      fallbackName: 'fallback.asl',
    );
    final SavedBackupFile? sd = savedBackupFileFromPlatform(<Object?, Object?>{
      'kind': 'sd',
      'folder': 'Backups',
    }, fallbackName: 'fallback.asl');

    expect(downloads!.locationKind, BackupLocationKind.downloads);
    expect(downloads.fileName, 'fallback.asl');
    expect(sd!.locationKind, BackupLocationKind.sdCard);
    expect(sd.folder, 'Backups');
  });

  test('сторонний поставщик сохраняет имя для показа', () {
    final SavedBackupFile? saved = savedBackupFileFromPlatform(
      <Object?, Object?>{
        'name': '  my-backup.asl  ',
        'kind': 'other',
        'provider': ' Google Drive ',
      },
      fallbackName: 'fallback.asl',
    );

    expect(saved!.fileName, 'my-backup.asl');
    expect(saved.locationKind, BackupLocationKind.other);
    expect(saved.providerName, 'Google Drive');
    expect(saved.folder, isNull);
  });
}
