// © 2026 Sergey Dolinin. Все права защищены.
// Условия использования: EULA.md. Лицензия: LICENSE.

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/app_settings.dart';
import 'core/settings/prefs_settings_storage.dart';
import 'core/storage/app_storage.dart';
import 'data/backup/backup_format.dart';
import 'data/backup/backup_save_info.dart';
import 'data/backup/backup_service.dart';
import 'data/catalog_store.dart';
import 'data/db/app_database.dart';
import 'data/db/catalog_persistence.dart';
import 'data/nfc/flutter_nfc_kit_scanner.dart';
import 'application/scan/scan_controller.dart';
import 'features/settings/backup_controller.dart';

/// Слушатель жизненного цикла живёт всё приложение.
// ignore: unused_element
AppLifecycleListener? _lifecycle;

const MethodChannel _storageChannel = MethodChannel('katalogizator/storage');

/// Даёт выбрать файл резервной копии через системный проводник.
Future<String?> _pickBackupArchive() async {
  final PlatformFile? file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: <String>[kBackupFileExtension],
  );
  return file?.path;
}

/// Сохраняет архив через системный диалог «Сохранить как».
Future<SavedBackupFile?> _saveBackupArchive(
  String archivePath,
  String suggestedName,
) async {
  final Map<Object?, Object?>? saved = await _storageChannel
      .invokeMethod<Map<Object?, Object?>>('saveBackup', <String, Object>{
        'sourcePath': archivePath,
        'fileName': suggestedName,
      });
  return savedBackupFileFromPlatform(saved, fallbackName: suggestedName);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // EULA доступна на экране лицензий вместе с лицензиями зависимостей.
  LicenseRegistry.addLicense(() async* {
    final String eula = await rootBundle.loadString('EULA.md');
    yield LicenseEntryWithLineBreaks(<String>['EULA'], eula);
  });

  // Данные живут в том же месте, что и приложение: после системного переноса
  // на карту памяти БД и фото переезжают туда же.
  final StorageResolution resolution = await StorageResolver(
    platform: const PlatformStoragePlatform(),
  ).resolve();
  final AppStorage storage = resolution.storage;
  final AppDatabase database = AppDatabase.atPath(
    '${storage.root}/${StorageResolver.dbName}',
  );
  final String? movedFrom = resolution.movedFromRoot;
  if (movedFrom != null) {
    await database.rewritePhotoPaths(
      '$movedFrom/photos',
      '${storage.root}/photos',
    );
  }
  final CatalogStore store = CatalogStore(
    persistence: CatalogPersistence(database),
  );
  await store.load();
  if (movedFrom != null) {
    await StorageResolver.removeData(movedFrom);
  }

  final AppSettings settings = AppSettings(storage: PrefsSettingsStorage());
  await settings.load();

  // Сканер работает с момента запуска приложения (FR-82).
  final ScanController scanController = ScanController(
    scanner: const FlutterNfcKitScanner(),
    store: store,
  );
  await scanController.refreshAvailability();

  final BackupController backupController = BackupController(
    service: CatalogBackupService(dataRoot: storage.root),
    store: store,
    pickArchive: _pickBackupArchive,
    saveArchive: _saveBackupArchive,
  );

  // Перед уходом в фон дописываем то, что ещё в очереди.
  _lifecycle = AppLifecycleListener(
    onPause: () => unawaited(store.flush()),
    onResume: () => unawaited(scanController.refreshAvailability()),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppSettings>.value(value: settings),
        ChangeNotifierProvider<CatalogStore>.value(value: store),
        ChangeNotifierProvider<ScanController>.value(value: scanController),
        Provider<BackupController>.value(value: backupController),
        Provider<AppStorage>.value(value: storage),
      ],
      child: const KatalogizatorApp(),
    ),
  );
}
