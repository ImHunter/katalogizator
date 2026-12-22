import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/features/catalog/catalog_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'support/fake_nfc_scanner.dart';

void main() {
  testWidgets('каталог коробки открывается экраном и возвращает назад', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Отсек', nfcUid: 'A-1');
    final Box box = store.addBox(
      name: 'Зимнее',
      nfcUid: 'B-1',
      anchorId: anchor.id,
    );
    store.addItem(name: 'Кроссовки', boxId: box.id);
    final ScanController scan = ScanController(
      scanner: FakeNfcScanner(),
      store: store,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CatalogStore>.value(value: store),
          ChangeNotifierProvider<ScanController>.value(value: scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CatalogPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );

    await tester.longPress(find.text('Зимнее'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open catalog'));
    await tester.pumpAndSettle();

    expect(find.text('Box catalog'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Box catalog'), findsNothing);
    expect(find.text('Catalog'), findsOneWidget);
  });
}
