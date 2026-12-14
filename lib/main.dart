import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/app_settings.dart';
import 'core/settings/prefs_settings_storage.dart';
import 'core/storage/app_storage.dart';
import 'data/catalog_store.dart';
import 'data/db/app_database.dart';
import 'data/db/catalog_persistence.dart';
import 'data/nfc/flutter_nfc_kit_scanner.dart';
import 'data/nfc/scan_controller.dart';

/// Слушатель жизненного цикла живёт всё приложение.
// ignore: unused_element
AppLifecycleListener? _lifecycle;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  final AppSettings settings = AppSettings(
    storage: PrefsSettingsStorage(),
  );
  await settings.load();

  // Сканер работает с момента запуска приложения (FR-82).
  final ScanController scanController = ScanController(
    scanner: const FlutterNfcKitScanner(),
    store: store,
  );
  await scanController.refreshAvailability();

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
        Provider<AppStorage>.value(value: storage),
      ],
      child: const KatalogizatorApp(),
    ),
  );
}
