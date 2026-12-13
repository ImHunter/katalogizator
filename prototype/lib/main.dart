import 'package:material_ui/material_ui.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/db/app_database.dart';
import 'package:katalogizator/data/db/catalog_persistence.dart';
import 'package:katalogizator/data/photo_service.dart';

import 'app.dart';
import 'seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AppDatabase database = AppDatabase();
  final CatalogStore store = CatalogStore(
    persistence: CatalogPersistence(database),
  );
  await store.load();
  await seedIfEmpty(store);

  runApp(
    PrototypeApp(
      store: store,
      photoService: PhotoService(),
    ),
  );
}
