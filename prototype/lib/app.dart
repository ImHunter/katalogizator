import 'package:material_ui/material_ui.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import 'l10n/proto_localizations.dart';
import 'screens/catalog_screen.dart';
import 'theme.dart';

/// Приложение прототипа: без NFC и без настроек.
class PrototypeApp extends StatelessWidget {
  const PrototypeApp({
    super.key,
    required this.store,
    required this.photoService,
  });

  final CatalogStore store;
  final PhotoService photoService;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CatalogStore>.value(
      value: store,
      child: MaterialApp(
        onGenerateTitle: (BuildContext context) =>
            ProtoLocalizations.of(context).protoTitle,
        debugShowCheckedModeBanner: false,
        theme: buildPrototypeTheme(Brightness.light),
        darkTheme: buildPrototypeTheme(Brightness.dark),
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          ...ProtoLocalizations.localizationsDelegates,
          AppLocalizations.delegate,
        ],
        supportedLocales: ProtoLocalizations.supportedLocales,
        home: CatalogScreen(photoService: photoService),
      ),
    );
  }
}
