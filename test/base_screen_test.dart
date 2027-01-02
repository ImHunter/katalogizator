import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/features/shared/base_screen.dart';
import 'package:katalogizator/core/theme.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/nfc/nfc_scanner.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/application/scan/scan_mode.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

Widget _wrap(ScanController scan, {Locale? locale, bool nfcActive = true}) {
  return ChangeNotifierProvider<ScanController>.value(
    value: scan,
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BaseScreen(
        title: const Text('Screen'),
        body: const Text('Content'),
        nfcActive: nfcActive,
      ),
    ),
  );
}

Color? _dotColor(WidgetTester tester) {
  final Container dot = tester.widget<Container>(
    find.byKey(const ValueKey<String>('nfc-status-dot')),
  );
  return (dot.decoration! as BoxDecoration).color;
}

void main() {
  testWidgets('nfcActive: false ставит паузу, уход её снимает', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);

    await tester.pumpWidget(_wrap(scan, nfcActive: false));
    await tester.pumpAndSettle();
    expect(scan.isPaused, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(scan.isPaused, isFalse);
  });

  testWidgets('в шапке виден активный NFC и обычный режим', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);
    await scan.refreshAvailability();

    await tester.pumpWidget(_wrap(scan));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );
    expect(find.text('Scanning'), findsOneWidget);
    expect(find.text('Active'), findsNothing);
    expect(_dotColor(tester), kNfcActiveColor);
  });

  testWidgets('пауза красит кружок жёлтым и не прячет режим', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'A', nfcUid: 'A-1');
    final Item item = store.addItem(name: 'Sneakers', anchorId: anchor.id);
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);
    await scan.refreshAvailability();
    expect(scan.startSearch(item.id), isTrue);

    await tester.pumpWidget(_wrap(scan));
    await tester.pumpAndSettle();
    expect(find.text('Bingo'), findsOneWidget);
    expect(_dotColor(tester), kNfcActiveColor);

    scan.pause();
    await tester.pump();
    expect(find.text('Bingo'), findsOneWidget);
    expect(find.text('Paused'), findsNothing);
    expect(_dotColor(tester), kNfcPausedColor);

    scan.resume();
    await tester.pump();
    expect(find.text('Bingo'), findsOneWidget);
    expect(_dotColor(tester), kNfcActiveColor);
  });

  testWidgets('недоступный NFC показывается красным и словом «Недоступен»', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);

    await tester.pumpWidget(_wrap(scan, locale: const Locale('ru')));
    await tester.pump();
    // До первой проверки состояние неизвестно — показываем «Недоступен».
    expect(find.text('Недоступен'), findsOneWidget);
    expect(find.text('Сканирование'), findsNothing);
    expect(_dotColor(tester), kNfcUnavailableColor);

    scanner.availability = NfcAvailability.disabled;
    await scan.refreshAvailability();
    await tester.pump();
    expect(find.text('Недоступен'), findsOneWidget);
    expect(find.text('Сканирование'), findsNothing);
    expect(_dotColor(tester), kNfcUnavailableColor);

    scanner.availability = NfcAvailability.available;
    await scan.refreshAvailability();
    await tester.pump();
    expect(find.text('Недоступен'), findsNothing);
    expect(find.text('Сканирование'), findsOneWidget);
    expect(_dotColor(tester), kNfcActiveColor);
  });

  testWidgets('в шапке перечислены все режимы сканирования', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'A', nfcUid: 'A-1');
    final Item item = store.addItem(name: 'Sneakers', anchorId: anchor.id);
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);
    await scan.refreshAvailability();

    await tester.pumpWidget(_wrap(scan));
    await tester.pumpAndSettle();
    expect(find.text('Scanning'), findsOneWidget);

    expect(
      scan.startQuickScan(QuickScanMode(QuickScanTarget.itemBox, item.id)),
      isTrue,
    );
    await tester.pump();
    expect(find.text('Binding'), findsOneWidget);
    scan.stopMode();
    await tester.pump();

    expect(scan.startSetTag(anchor.id), isTrue);
    await tester.pump();
    expect(find.text('Setting tag'), findsOneWidget);
    scan.stopMode();
    await tester.pump();

    expect(scan.startNeighbors(anchor.id), isTrue);
    await tester.pump();
    expect(find.text('Defining neighbors'), findsOneWidget);
    scan.stopMode();
    await tester.pump();

    expect(scan.startSearch(item.id), isTrue);
    await tester.pump();
    expect(find.text('Bingo'), findsOneWidget);
    scan.stopMode();
    await tester.pump();
    expect(find.text('Scanning'), findsOneWidget);
  });

  testWidgets('русские подписи режимов и недоступности', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    final Item item = store.addItem(name: 'Кроссовки', anchorId: anchor.id);
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);
    await scan.refreshAvailability();

    await tester.pumpWidget(_wrap(scan, locale: const Locale('ru')));
    await tester.pumpAndSettle();
    expect(find.text('Сканирование'), findsOneWidget);

    scan.startQuickScan(QuickScanMode(QuickScanTarget.itemBox, item.id));
    await tester.pump();
    expect(find.text('Привязка'), findsOneWidget);
    scan.stopMode();
    await tester.pump();

    expect(scan.startSetTag(anchor.id), isTrue);
    await tester.pump();
    expect(find.text('Установка метки'), findsOneWidget);
    scan.stopMode();
    await tester.pump();

    scan.startNeighbors(anchor.id);
    await tester.pump();
    expect(find.text('Определение соседей'), findsOneWidget);
    scan.stopMode();
    await tester.pump();

    scan.startSearch(item.id);
    await tester.pump();
    expect(find.text('Бинго'), findsOneWidget);
    scan.stopMode();
    await tester.pump();

    scan.pause();
    await tester.pump();
    expect(find.text('Сканирование'), findsOneWidget);
    expect(_dotColor(tester), kNfcPausedColor);

    scanner.availability = NfcAvailability.disabled;
    await scan.refreshAvailability();
    await tester.pump();
    expect(find.text('Недоступен'), findsOneWidget);
    expect(find.text('Сканирование'), findsNothing);
    expect(_dotColor(tester), kNfcUnavailableColor);
  });

  testWidgets('длинные подписи помещаются на узком экране', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final CatalogStore store = CatalogStore();
    final Anchor anchor = store.addAnchor(name: 'Якорь', nfcUid: 'A-1');
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    addTearDown(scan.dispose);
    addTearDown(scanner.close);
    await scan.refreshAvailability();
    expect(scan.startNeighbors(anchor.id), isTrue);

    await tester.pumpWidget(_wrap(scan, locale: const Locale('ru')));
    await tester.pumpAndSettle();

    expect(find.text('Определение соседей'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
