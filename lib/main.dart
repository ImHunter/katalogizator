import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/app_settings.dart';
import 'features/items/items_store.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
        ChangeNotifierProvider<ItemsStore>(create: (_) => ItemsStore.seeded()),
      ],
      child: const KatalogizatorApp(),
    ),
  );
}
