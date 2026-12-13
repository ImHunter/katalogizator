import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/app_settings.dart';
import 'core/settings/prefs_settings_storage.dart';
import 'data/catalog_store.dart';
import 'data/db/app_database.dart';
import 'data/db/catalog_persistence.dart';

/// Слушатель жизненного цикла живёт всё приложение.
// ignore: unused_element
AppLifecycleListener? _lifecycle;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AppDatabase database = AppDatabase();
  final CatalogStore store = CatalogStore(
    persistence: CatalogPersistence(database),
  );
  await store.load();

  final AppSettings settings = AppSettings(
    storage: PrefsSettingsStorage(),
  );
  await settings.load();

  // Перед уходом в фон дописываем то, что ещё в очереди.
  _lifecycle = AppLifecycleListener(
    onPause: () => unawaited(store.flush()),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppSettings>.value(value: settings),
        ChangeNotifierProvider<CatalogStore>.value(value: store),
      ],
      child: const KatalogizatorApp(),
    ),
  );
}
