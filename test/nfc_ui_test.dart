import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/app.dart';
import 'package:katalogizator/core/app_settings.dart';
import 'package:katalogizator/core/scan_log.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/anchor.dart';
import 'package:katalogizator/data/models/box.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/nfc/nfc_scanner.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/application/scan/scan_mode.dart';
import 'package:katalogizator/features/catalog/entity_contents_page.dart';
import 'package:katalogizator/features/catalog/entity_page.dart';
import 'package:katalogizator/features/catalog/neighbors_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

/// Каталог и NFC-окружение для виджет-тестов режимов.
class _Env {
  _Env() {
    store = CatalogStore();
    scanner = FakeNfcScanner();
    now = DateTime(2026, 12, 14, 12, 34, 56);
    anchorA = store.addAnchor(name: 'Left', nfcUid: 'G-A');
    anchorB = store.addAnchor(name: 'Right', nfcUid: 'G-B');
    anchorC = store.addAnchor(name: 'Far', nfcUid: 'G-C');
    store.setNeighbors(anchorA.id, <String>[anchorB.id]);
    boxTarget = store.addBox(
      name: 'Winter',
      nfcUid: 'B-1',
      anchorId: anchorA.id,
    );
    boxOther = store.addBox(
      name: 'Summer',
      nfcUid: 'B-2',
      anchorId: anchorA.id,
    );
    boxNoAnchor = store.addBox(name: 'Loose', nfcUid: 'B-3');
    item = store.addItem(name: 'Sneakers', boxId: boxTarget.id);
    scan = ScanController(scanner: scanner, store: store, now: () => now);
  }

  late final CatalogStore store;
  late final FakeNfcScanner scanner;
  late final ScanController scan;
  late DateTime now;
  late final Anchor anchorA;
  late final Anchor anchorB;
  late final Anchor anchorC;
  late final Box boxTarget;
  late final Box boxOther;
  late final Box boxNoAnchor;
  late final Item item;

  void dispose() {
    scan.dispose();
    scanner.close();
  }
}

Widget _wrap(CatalogStore store, ScanController scan, Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>.value(value: scan),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

/// Экран, открытый поверх кнопки, — чтобы работала системная «Назад».
Widget _wrapWithRoute(CatalogStore store, ScanController scan, Widget page) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CatalogStore>.value(value: store),
      ChangeNotifierProvider<ScanController>.value(value: scan),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context)
                  .push<void>(MaterialPageRoute<void>(builder: (_) => page)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('режим поиска: журнал, вердикты и «Бинго» завершает режим', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );
    expect(find.text('Find'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('item-find-button')));
    await tester.pumpAndSettle();
    expect(find.text('Finish search'), findsOneWidget);
    expect(find.text('Bind'), findsNothing);

    env.scanner.scan('B-2');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Hot'), findsOneWidget);
    expect(find.text('Summer'), findsOneWidget);
    expect(find.text('12:34:56'), findsOneWidget);

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Cold'), findsOneWidget);
    expect(find.text('Far'), findsOneWidget);

    env.scanner.scan('B-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Bingo'), findsOneWidget);
    expect(find.text('Finish search'), findsNothing);
    expect(find.text('Find'), findsOneWidget);
    expect(env.scan.mode, isA<NormalScanMode>());
    // Журнал остаётся видимым после завершения поиска.
    expect(find.text('Summer'), findsOneWidget);
  });

  testWidgets('уход с карточки во время поиска выключает режим без вопросов', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrapWithRoute(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-find-button')));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Finish search?'), findsNothing);
    expect(find.byType(EntityPage), findsNothing);
    expect(env.scan.mode, isA<NormalScanMode>());
  });

  testWidgets('журнал поиска ограничен по высоте и прокручивается', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-find-button')));
    await tester.pumpAndSettle();

    for (int i = 0; i < kScanLogMaxEntries + 5; i++) {
      env.scanner.scan('G-C');
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final Finder log = find.byKey(const ValueKey<String>('search-log'));
    expect(log, findsOneWidget);
    final ScanLogBox box = tester.widget<ScanLogBox>(log);
    expect(box.children, hasLength(kScanLogMaxEntries));
    expect(tester.getSize(log).height, lessThanOrEqualTo(kScanLogMaxHeight));
    final ScrollableState scroll = tester.state<ScrollableState>(
      find.descendant(of: log, matching: find.byType(Scrollable)),
    );
    expect(scroll.position.maxScrollExtent, greaterThan(0));
  });

  testWidgets('повтор в поиске показывает строку «повтор» и не меняет режим', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-find-button')));
    await tester.pumpAndSettle();

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Cold'), findsOneWidget);

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Cold'), findsOneWidget);
    expect(find.text('repeat'), findsOneWidget);
    expect(env.scan.mode, isA<SearchScanMode>());
  });

  testWidgets('поиск показывает вердикт поверх экрана на 1,5 секунды', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-find-button')));
    await tester.pumpAndSettle();

    final Finder overlay = find.byKey(
      const ValueKey<String>('search-heat-overlay'),
    );
    env.scanner.scan('B-2');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(overlay, findsOneWidget);
    expect(
      find.descendant(of: overlay, matching: find.text('Hot')),
      findsOneWidget,
    );
    final FadeTransition fade = tester.widget<FadeTransition>(
      find.byKey(const ValueKey<String>('search-heat-fade')),
    );
    expect(fade.opacity.value, greaterThan(0.5));

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();
    expect(overlay, findsNothing);

    env.scanner.scan('B-1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(env.scan.mode, isA<NormalScanMode>());
    expect(overlay, findsOneWidget);
    expect(
      find.descendant(of: overlay, matching: find.text('Bingo')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();
    expect(overlay, findsNothing);
  });

  testWidgets('быстрый выбор коробки ждёт коробку и принимает любую', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-box-scan')));
    await tester.pumpAndSettle();
    final QuickScanMode mode = QuickScanMode(
      QuickScanTarget.itemBox,
      env.item.id,
    );
    expect(env.scan.mode, mode);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('item-find-button')),
          )
          .onPressed,
      isNull,
    );

    env.scanner.scan('G-A');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('This is not a box. Tap a box tag.'), findsOneWidget);
    expect(env.scan.mode, mode);

    env.scanner.scan('B-3');
    await tester.pump();
    await tester.pumpAndSettle();
    final Item item = env.store.itemById(env.item.id)!;
    expect(item.boxId, env.boxNoAnchor.id);
    expect(item.anchorId, isNull);
    expect(env.scan.mode, isA<NormalScanMode>());

    expect(find.text('Binding changed'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final Item restored = env.store.itemById(env.item.id)!;
    expect(restored.boxId, env.boxTarget.id);
    expect(restored.anchorId, isNull);
  });

  testWidgets('быстрый выбор якоря: другой якорь снимает коробку', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('item-anchor-scan')));
    await tester.pumpAndSettle();
    expect(
      env.scan.mode,
      QuickScanMode(QuickScanTarget.itemAnchor, env.item.id),
    );

    env.scanner.scan('B-2');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      find.text('This is not an anchor. Tap an anchor tag.'),
      findsOneWidget,
    );

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    final Item item = env.store.itemById(env.item.id)!;
    expect(item.anchorId, env.anchorC.id);
    expect(item.boxId, isNull);
    expect(env.scan.mode, isA<NormalScanMode>());

    expect(find.text('Binding changed'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final Item restored = env.store.itemById(env.item.id)!;
    expect(restored.boxId, env.boxTarget.id);
    expect(restored.anchorId, isNull);
  });

  testWidgets('быстрый выбор якоря в карточке коробки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.boxTarget.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('box-anchor-scan')));
    await tester.pumpAndSettle();

    env.scanner.scan('G-B');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(env.store.boxById(env.boxTarget.id)!.anchorId, env.anchorB.id);
    expect(env.store.itemById(env.item.id)!.anchorId, isNull);
    expect(env.scan.mode, isA<NormalScanMode>());
  });

  testWidgets('без NFC быстрые действия недоступны, лупа работает', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    env.scanner.availability = NfcAvailability.disabled;
    await env.scan.refreshAvailability();

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    final IconButton scanButton = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('item-box-scan')),
    );
    final IconButton pickButton = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('item-box-pick')),
    );
    expect(scanButton.onPressed, isNull);
    expect(pickButton.onPressed, isNotNull);
  });

  testWidgets('определение соседей: статусы, лог и добавление', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
    );
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isTrue);
    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );
    Icon statusOf(String anchorId) => tester.widget<Icon>(
      find.byKey(ValueKey<String>('neighbor-status-$anchorId')),
    );
    expect(statusOf(env.anchorB.id).icon, Icons.help_outline);

    await tester.tap(
      find.byKey(const ValueKey<String>('neighbors-start-button')),
    );
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isFalse);
    expect(find.text('Finish defining neighbors'), findsOneWidget);

    env.scanner.scan('G-B');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(statusOf(env.anchorB.id).icon, Icons.check);
    expect(find.textContaining('confirmed'), findsOneWidget);

    env.scanner.scan('G-B');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('repeat'), findsOneWidget);

    env.scanner.scan('G-C');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(statusOf(env.anchorC.id).icon, Icons.add);
    expect(
      env.store.anchorById(env.anchorA.id)!.neighborIds,
      contains(env.anchorC.id),
    );
    expect(
      env.store.anchorById(env.anchorC.id)!.neighborIds,
      contains(env.anchorA.id),
    );

    env.scanner.scan('B-3');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('no anchor'), findsOneWidget);

    env.scanner.scan('UNKNOWN');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Create anchor and add as neighbor'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.textContaining('unknown tag'), findsOneWidget);

    env.scanner.scan('G-A');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('reading itself'), findsOneWidget);
    expect(
      env.store.anchorById(env.anchorA.id)!.neighborIds,
      isNot(contains(env.anchorA.id)),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('neighbors-finish-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Start defining neighbors'), findsOneWidget);
    expect(find.textContaining('confirmed'), findsOneWidget);
    expect(env.scan.isPaused, isTrue);
  });

  testWidgets('лог соседей ограничен по высоте и прокручивается', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('neighbors-start-button')),
    );
    await tester.pumpAndSettle();

    for (int i = 0; i < kScanLogMaxEntries + 5; i++) {
      env.scanner.scan('G-B');
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final Finder log = find.byKey(const ValueKey<String>('neighbors-log'));
    expect(log, findsOneWidget);
    final ScanLogBox box = tester.widget<ScanLogBox>(log);
    expect(box.children, hasLength(kScanLogMaxEntries));
    expect(tester.getSize(log).height, lessThanOrEqualTo(kScanLogMaxHeight));
    final ScrollableState scroll = tester.state<ScrollableState>(
      find.descendant(of: log, matching: find.byType(Scrollable)),
    );
    expect(scroll.position.maxScrollExtent, greaterThan(0));
  });

  testWidgets(
    'незнакомая метка в соседях создаёт якорь и добавляет его соседом',
    (WidgetTester tester) async {
      final _Env env = _Env();
      addTearDown(env.dispose);

      await tester.pumpWidget(
        _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('neighbors-start-button')),
      );
      await tester.pumpAndSettle();

      env.scanner.scan('UNKNOWN-NEW');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Create anchor and add as neighbor'), findsOneWidget);

      await tester.tap(find.text('Create anchor and add as neighbor'));
      await tester.pumpAndSettle();
      expect(find.text('New anchor'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Attic');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final Anchor created = env.store.anchorByNfcUid('UNKNOWN-NEW')!;
      expect(created.name, 'Attic');
      expect(
        env.store.anchorById(env.anchorA.id)!.neighborIds,
        contains(created.id),
      );
      expect(
        env.store.anchorById(created.id)!.neighborIds,
        contains(env.anchorA.id),
      );
      final Icon status = tester.widget<Icon>(
        find.byKey(ValueKey<String>('neighbor-status-${created.id}')),
      );
      expect(status.icon, Icons.add);
      expect(find.textContaining('added +'), findsOneWidget);
      expect(env.scan.mode, isA<NeighborsScanMode>());
      expect(env.scan.isPaused, isFalse);
    },
  );

  testWidgets(
    'статус соседа переключается вручную, скан возвращает подтверждение',
    (WidgetTester tester) async {
      final _Env env = _Env();
      addTearDown(env.dispose);

      await tester.pumpWidget(
        _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
      );
      await tester.pumpAndSettle();
      Finder statusOf(String anchorId) =>
          find.byKey(ValueKey<String>('neighbor-status-$anchorId'));
      Icon iconOf(String anchorId) => tester.widget<Icon>(statusOf(anchorId));

      expect(iconOf(env.anchorB.id).icon, Icons.help_outline);
      await tester.tap(statusOf(env.anchorB.id));
      await tester.pump();
      expect(iconOf(env.anchorB.id).icon, Icons.check);
      await tester.tap(statusOf(env.anchorB.id));
      await tester.pump();
      expect(iconOf(env.anchorB.id).icon, Icons.help_outline);

      await tester.tap(
        find.byKey(const ValueKey<String>('neighbors-start-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(statusOf(env.anchorB.id));
      await tester.pump();
      expect(iconOf(env.anchorB.id).icon, Icons.check);
      await tester.tap(statusOf(env.anchorB.id));
      await tester.pump();
      expect(iconOf(env.anchorB.id).icon, Icons.help_outline);

      env.scanner.scan('G-B');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(iconOf(env.anchorB.id).icon, Icons.check);
    },
  );

  testWidgets('сосед выбирается из списка, в том числе без NFC-метки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor untagged = env.store.addAnchor(name: 'Attic');

    await tester.pumpWidget(
      _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey<String>('neighbor-status-${untagged.id}')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('neighbors-add-fab')),
      findsOneWidget,
    );
    expect(find.text('Add neighbor'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('neighbors-add-fab')));
    await tester.pumpAndSettle();
    expect(find.text('Choose neighbor'), findsOneWidget);
    expect(find.text('Choose anchor'), findsNothing);
    expect(find.text('Neighbor for anchor "Left"'), findsOneWidget);
    expect(
      find.byKey(ValueKey<String>('picker-anchor-${untagged.id}')),
      findsOneWidget,
    );
    // Текущий якорь и уже выбранный сосед в списке не предлагаются.
    expect(
      find.byKey(ValueKey<String>('picker-anchor-${env.anchorA.id}')),
      findsNothing,
    );
    expect(
      find.byKey(ValueKey<String>('picker-anchor-${env.anchorB.id}')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('picker-clear-anchor')),
      findsNothing,
    );

    await tester.tap(
      find.byKey(ValueKey<String>('picker-anchor-${untagged.id}')),
    );
    await tester.pumpAndSettle();

    expect(
      env.store.anchorById(env.anchorA.id)!.neighborIds,
      contains(untagged.id),
    );
    expect(
      env.store.anchorById(untagged.id)!.neighborIds,
      contains(env.anchorA.id),
    );
    final Icon status = tester.widget<Icon>(
      find.byKey(ValueKey<String>('neighbor-status-${untagged.id}')),
    );
    expect(status.icon, Icons.add);
    await tester.tap(
      find.byKey(ValueKey<String>('neighbor-status-${untagged.id}')),
    );
    await tester.pump();
    expect(
      tester
          .widget<Icon>(
            find.byKey(ValueKey<String>('neighbor-status-${untagged.id}')),
          )
          .icon,
      Icons.check,
    );
    await tester.tap(
      find.byKey(ValueKey<String>('neighbor-status-${untagged.id}')),
    );
    await tester.pump();
    expect(
      tester
          .widget<Icon>(
            find.byKey(ValueKey<String>('neighbor-status-${untagged.id}')),
          )
          .icon,
      Icons.help_outline,
    );
    // Выбор из списка — не скан: строку в лог он не добавляет.
    expect(find.textContaining('added +'), findsNothing);
    expect(env.scan.isPaused, isTrue);
  });

  testWidgets('сосед без NFC-метки создаётся из выбора', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('neighbors-add-fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('picker-add-anchor')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Attic',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final Anchor created = env.store.anchors.firstWhere(
      (Anchor anchor) => anchor.name == 'Attic',
    );
    expect(created.nfcUid, isNull);
    expect(
      env.store.anchorById(env.anchorA.id)!.neighborIds,
      contains(created.id),
    );
    expect(
      env.store.anchorById(created.id)!.neighborIds,
      contains(env.anchorA.id),
    );
    final Icon status = tester.widget<Icon>(
      find.byKey(ValueKey<String>('neighbor-status-${created.id}')),
    );
    expect(status.icon, Icons.add);
  });

  testWidgets('длинное имя якоря в выборщике соседа видно целиком', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    const String longName =
        'Верхняя полка в спальне у окна, большой левый отсек для зимней обуви '
        'и головных уборов';
    env.store.updateAnchor(env.anchorA.copyWith(name: longName));

    await tester.pumpWidget(
      _wrap(env.store, env.scan, NeighborsPage(anchorId: env.anchorA.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('neighbors-add-fab')));
    await tester.pumpAndSettle();

    final Text context = tester.widget<Text>(
      find.text('Neighbor for anchor "$longName"'),
    );
    // Строка переносится по словам, а не обрезается многоточием.
    expect(context.maxLines, isNull);
    expect(context.overflow, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('существующая карточка не ставит NFC на паузу', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets(
    'уход с экрана соседей во время определения выключает режим без вопросов',
    (WidgetTester tester) async {
      final _Env env = _Env();
      addTearDown(env.dispose);

      await tester.pumpWidget(
        _wrapWithRoute(
          env.store,
          env.scan,
          NeighborsPage(anchorId: env.anchorA.id),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('neighbors-start-button')),
      );
      await tester.pumpAndSettle();
      expect(env.scan.mode, isA<NeighborsScanMode>());

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(NeighborsPage), findsNothing);
      expect(env.scan.mode, isA<NormalScanMode>());
    },
  );

  testWidgets('обычный скан открывает содержимое коробки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
          ChangeNotifierProvider<CatalogStore>.value(value: env.store),
          ChangeNotifierProvider<ScanController>.value(value: env.scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: const KatalogizatorApp(),
      ),
    );
    await tester.pumpAndSettle();

    env.scanner.scan('B-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(EntityContentsPage), findsOneWidget);
    expect(find.text('Box · 1 item'), findsOneWidget);
    expect(find.text('Sneakers'), findsOneWidget);
    expect(find.text('Winter'), findsNWidgets(2));
  });

  testWidgets(
    'скан на экране содержимого заменяет содержимое без нового экрана',
    (WidgetTester tester) async {
      final _Env env = _Env();
      addTearDown(env.dispose);
      env.store.addItem(name: 'Sandals', boxId: env.boxOther.id);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
            ChangeNotifierProvider<CatalogStore>.value(value: env.store),
            ChangeNotifierProvider<ScanController>.value(value: env.scan),
            Provider<AppStorage>.value(
              value: AppStorage(root: Directory.systemTemp.path, onSd: false),
            ),
          ],
          child: const KatalogizatorApp(),
        ),
      );
      await tester.pumpAndSettle();

      env.scanner.scan('B-1');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Sneakers'), findsOneWidget);

      env.scanner.scan('B-2');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Sandals'), findsOneWidget);
      expect(find.text('Sneakers'), findsNothing);
      expect(find.text('Box · 1 item'), findsOneWidget);
      expect(
        find.byType(EntityContentsPage, skipOffstage: false),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntityContentsPage), findsNothing);
    },
  );

  testWidgets('скан той же метки на экране содержимого ничего не меняет', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
          ChangeNotifierProvider<CatalogStore>.value(value: env.store),
          ChangeNotifierProvider<ScanController>.value(value: env.scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: const KatalogizatorApp(),
      ),
    );
    await tester.pumpAndSettle();

    env.scanner.scan('B-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Sneakers'), findsOneWidget);

    env.now = env.now.add(const Duration(seconds: 3));
    env.scanner.scan('B-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      find.byType(EntityContentsPage, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Sneakers'), findsOneWidget);
  });

  testWidgets('обычный скан незнакомой метки: меню и новая коробка', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
          ChangeNotifierProvider<CatalogStore>.value(value: env.store),
          ChangeNotifierProvider<ScanController>.value(value: env.scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: const KatalogizatorApp(),
      ),
    );
    await tester.pumpAndSettle();

    env.scanner.scan('UNKNOWN-1');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Box'), findsOneWidget);
    await tester.tap(find.text('Box'));
    await tester.pumpAndSettle();
    expect(find.text('New box'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Brand new',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(env.store.boxByNfcUid('UNKNOWN-1')?.name, 'Brand new');
  });

  testWidgets('незнакомая метка: «Выбрать» привязывает её к ручному якорю', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor manual = env.store.addAnchor(name: 'Manual anchor');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
          ChangeNotifierProvider<CatalogStore>.value(value: env.store),
          ChangeNotifierProvider<ScanController>.value(value: env.scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: const KatalogizatorApp(),
      ),
    );
    await tester.pumpAndSettle();

    env.scanner.scan('UNKNOWN-2');
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anchor'));
    await tester.pumpAndSettle();
    expect(find.text('New anchor'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Choose'));
    await tester.pumpAndSettle();
    expect(find.text('Choose anchor'), findsOneWidget);
    expect(find.text('Left'), findsNothing);
    await tester.tap(find.text('Manual anchor'));
    await tester.pumpAndSettle();

    expect(env.store.anchorByNfcUid('UNKNOWN-2')?.id, manual.id);
    expect(env.store.anchors, hasLength(4));
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets('незнакомая метка: «Выбрать» привязывает её к ручной коробке', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Box manual = env.store.addBox(name: 'Manual box');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettings>(create: (_) => AppSettings()),
          ChangeNotifierProvider<CatalogStore>.value(value: env.store),
          ChangeNotifierProvider<ScanController>.value(value: env.scan),
          Provider<AppStorage>.value(
            value: AppStorage(root: Directory.systemTemp.path, onSd: false),
          ),
        ],
        child: const KatalogizatorApp(),
      ),
    );
    await tester.pumpAndSettle();

    env.scanner.scan('UNKNOWN-3');
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Box'));
    await tester.pumpAndSettle();
    expect(find.text('New box'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Choose'));
    await tester.pumpAndSettle();
    expect(find.text('Choose box'), findsOneWidget);
    expect(find.text('Winter'), findsNothing);
    await tester.tap(find.text('Manual box'));
    await tester.pumpAndSettle();

    expect(env.store.boxByNfcUid('UNKNOWN-3')?.id, manual.id);
    expect(env.store.boxes, hasLength(4));
    expect(env.scan.isPaused, isFalse);
  });

  testWidgets('в карточке якоря: метка, установка и отмена', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor plain = env.store.addAnchor(name: 'Plain anchor');

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: plain.id)),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-tag-status')),
      findsOneWidget,
    );
    expect(find.text('No tag set'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('nfc-tag-action')));
    await tester.pumpAndSettle();
    expect(find.text('Hold a tag to the phone'), findsOneWidget);
    expect(env.scan.mode, SetTagScanMode(plain.id));

    env.scanner.scan('NEW-TAG');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(env.store.anchorById(plain.id)!.nfcUid, 'NEW-TAG');
    expect(find.text('Tag: NEW-TAG'), findsOneWidget);
    expect(env.scan.mode, isA<NormalScanMode>());
    expect(find.text('Tag set'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(env.store.anchorById(plain.id)!.nfcUid, isNull);
    expect(find.text('No tag set'), findsOneWidget);
  });

  testWidgets('в карточке коробки показывается состояние метки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Box plain = env.store.addBox(name: 'Plain box');

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: plain.id)),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-tag-status')),
      findsOneWidget,
    );
    expect(find.text('No tag set'), findsOneWidget);
  });

  testWidgets('без NFC кнопка установки метки неактивна', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    env.scanner.availability = NfcAvailability.disabled;
    await env.scan.refreshAvailability();
    final Anchor plain = env.store.addAnchor(name: 'Plain anchor');

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: plain.id)),
    );
    await tester.pumpAndSettle();

    final TextButton action = tester.widget<TextButton>(
      find.byKey(const ValueKey<String>('nfc-tag-action')),
    );
    expect(action.onPressed, isNull);
    expect(find.text('Set tag'), findsOneWidget);
  });

  testWidgets('метка другого якоря переносится после подтверждения', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor plain = env.store.addAnchor(name: 'Plain anchor');

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: plain.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('nfc-tag-action')));
    await tester.pumpAndSettle();

    env.scanner.scan('G-A');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Move tag?'), findsOneWidget);
    expect(
      find.text(
        'This tag is already bound to anchor "Left". '
        'Move the binding to this anchor "Plain anchor"?',
      ),
      findsOneWidget,
    );
    expect(env.store.anchorById(plain.id)!.nfcUid, isNull);
    expect(env.scan.mode, SetTagScanMode(plain.id));
    await tester.tap(
      find.byKey(const ValueKey<String>('nfc-tag-move-confirm')),
    );
    await tester.pumpAndSettle();

    expect(env.store.anchorById(plain.id)!.nfcUid, 'G-A');
    expect(env.store.anchorById(env.anchorA.id)!.nfcUid, isNull);
    expect(env.scan.mode, isA<NormalScanMode>());
    expect(find.text('Tag set'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(env.store.anchorById(plain.id)!.nfcUid, isNull);
    expect(env.store.anchorById(env.anchorA.id)!.nfcUid, 'G-A');
  });

  testWidgets('перенос метки предупреждает о снятии текущей метки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor plain = env.store.addAnchor(
      name: 'Plain anchor',
      nfcUid: 'OLD-TAG',
    );

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: plain.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('nfc-tag-action')));
    await tester.pumpAndSettle();
    env.scanner.scan('G-A');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Move tag?'), findsOneWidget);
    expect(
      find.text('The current tag "OLD-TAG" will be removed.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey<String>('nfc-tag-move-cancel')));
    await tester.pumpAndSettle();

    expect(env.store.anchorById(plain.id)!.nfcUid, 'OLD-TAG');
    expect(env.store.anchorById(env.anchorA.id)!.nfcUid, 'G-A');
    expect(env.scan.mode, SetTagScanMode(plain.id));
  });

  testWidgets('метка якоря не ставится на коробку', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Box plain = env.store.addBox(name: 'Plain box');

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: plain.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('nfc-tag-action')));
    await tester.pumpAndSettle();
    env.scanner.scan('G-A');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.text('A box cannot be assigned an anchor tag.'),
      findsOneWidget,
    );
    expect(find.byType(AlertDialog), findsNothing);
    expect(env.store.boxById(plain.id)!.nfcUid, isNull);
    expect(env.scan.mode, SetTagScanMode(plain.id));
  });

  testWidgets('тап по строке метки открывает выбор и переносит метку', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor plain = env.store.addAnchor(name: 'Plain anchor');

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: plain.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('No tag set'));
    await tester.pumpAndSettle();

    expect(find.text('Choose tag'), findsOneWidget);
    expect(find.text('No tag'), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey<String>('nfc-tag-option-${env.anchorA.id}')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Move tag?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('nfc-tag-move-confirm')),
    );
    await tester.pumpAndSettle();

    expect(env.store.anchorById(plain.id)!.nfcUid, 'G-A');
    expect(env.store.anchorById(env.anchorA.id)!.nfcUid, isNull);
  });

  testWidgets('«Без метки» в выборе метки снимает метку', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor tagged = env.store.addAnchor(
      name: 'Tagged anchor',
      nfcUid: 'TAG-X',
    );

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: tagged.id)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tag: TAG-X'), findsOneWidget);
    await tester.tap(find.text('Tag: TAG-X'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('nfc-tag-clear')));
    await tester.pumpAndSettle();

    expect(env.store.anchorById(tagged.id)!.nfcUid, isNull);
    expect(find.text('No tag set'), findsOneWidget);
    expect(find.text('Tag removed'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(env.store.anchorById(tagged.id)!.nfcUid, 'TAG-X');
  });

  testWidgets('установка своей же метки сообщает, что она уже стоит', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final Anchor tagged = env.store.addAnchor(
      name: 'Tagged anchor',
      nfcUid: 'TAG-X',
    );

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: tagged.id)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('nfc-tag-action')));
    await tester.pumpAndSettle();
    env.scanner.scan('TAG-X');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Tag already set'), findsOneWidget);
    expect(env.store.anchorById(tagged.id)!.nfcUid, 'TAG-X');
    expect(env.scan.mode, isA<NormalScanMode>());
  });

  testWidgets('в карточке вещи строки метки нет', (WidgetTester tester) async {
    final _Env env = _Env();
    addTearDown(env.dispose);

    await tester.pumpWidget(
      _wrap(env.store, env.scan, EntityPage(entityId: env.item.id)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('nfc-tag-status')), findsNothing);
  });
}
