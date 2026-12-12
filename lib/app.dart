import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_settings.dart';
import 'core/theme.dart';
import 'features/catalog/catalog_page.dart';
import 'l10n/app_localizations.dart';

/// Корневой виджет приложения.
///
/// Здесь только склейка: тема, локаль, делегаты локализации и домашний экран.
class KatalogizatorApp extends StatelessWidget {
  const KatalogizatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = context.watch<AppSettings>();

    return MaterialApp(
      onGenerateTitle: (BuildContext context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      // null — значит "как в системе": Flutter сам выберет из supportedLocales.
      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const CatalogPage(),
    );
  }
}
