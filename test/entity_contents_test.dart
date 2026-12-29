import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/features/catalog/entity_contents_page.dart';
import 'package:katalogizator/features/catalog/entity_icons.dart';
import 'package:katalogizator/features/catalog/entity_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

import 'support/fake_nfc_scanner.dart';

class _Env {
  _Env() {
    store = CatalogStore();
    scanner = FakeNfcScanner();
    scan = ScanController(
      scanner: scanner,
      store: store,
      now: () => DateTime(2026, 12, 14, 12),
    );
  }

  late final CatalogStore store;
  late final FakeNfcScanner scanner;
  late final ScanController scan;

  Future<void> dispose() async {
    scan.dispose();
    await scanner.close();
  }
}

Widget _wrap(_Env env, Widget home) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CatalogStore>.value(value: env.store),
      ChangeNotifierProvider<ScanController>.value(value: env.scan),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

Future<void> _pumpContents(
  WidgetTester tester,
  _Env env,
  String entityId,
) async {
  final ValueNotifier<String> target = ValueNotifier<String>(entityId);
  addTearDown(target.dispose);
  await tester.pumpWidget(
    _wrap(env, EntityContentsPage(entityId: target)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('содержимое коробки: плоский список, контейнер и счётчик', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final box = env.store.addBox(name: 'Winter');
    final other = env.store.addBox(name: 'Other');
    final boots = env.store.addItem(name: 'boots', boxId: box.id);
    final cap = env.store.addItem(name: 'Cap', boxId: box.id);
    final sneakers = env.store.addItem(name: 'Sneakers', boxId: box.id);
    final crocs = env.store.addItem(name: 'Crocs', boxId: other.id);
    final type = env.store.addTagType('Season');
    final winter = env.store.addTag(tagTypeId: type.id, name: 'Winter tag');
    env.store.setItemTags(boots.id, [winter.id]);

    await _pumpContents(tester, env, box.id);

    expect(find.text('Box · 3 items'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    for (final item in [boots, cap, sneakers]) {
      expect(
        find.byKey(ValueKey<String>('contents-item-${item.id}')),
        findsOneWidget,
      );
    }
    expect(
      find.byKey(ValueKey<String>('contents-item-${crocs.id}')),
      findsNothing,
    );

    final Finder bootsTile = find.byKey(
      ValueKey<String>('contents-item-${boots.id}'),
    );
    expect(
      find.descendant(of: bootsTile, matching: find.text('Winter')),
      findsOneWidget,
    );
    // Теги вещи в строке не показываются, только чипсы фильтра.
    expect(
      find.descendant(of: bootsTile, matching: find.text('Winter tag')),
      findsNothing,
    );
    expect(find.widgetWithText(FilterChip, 'Winter tag'), findsOneWidget);

    final double first = tester
        .getTopLeft(
          find.byKey(ValueKey<String>('contents-item-${boots.id}')),
        )
        .dy;
    final double second = tester
        .getTopLeft(find.byKey(ValueKey<String>('contents-item-${cap.id}')))
        .dy;
    final double third = tester
        .getTopLeft(
          find.byKey(ValueKey<String>('contents-item-${sneakers.id}')),
        )
        .dy;
    expect(first, lessThan(second));
    expect(second, lessThan(third));
  });

  testWidgets('фильтр тегов сужает список и показывает пустую заглушку', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final box = env.store.addBox(name: 'Winter');
    final boots = env.store.addItem(name: 'Boots', boxId: box.id);
    final type = env.store.addTagType('Season');
    final used = env.store.addTag(tagTypeId: type.id, name: 'Used tag');
    env.store.addTag(tagTypeId: type.id, name: 'Unused tag');
    env.store.setItemTags(boots.id, [used.id]);

    await _pumpContents(tester, env, box.id);

    await tester.tap(find.widgetWithText(FilterChip, 'Used tag'));
    await tester.pumpAndSettle();
    expect(find.text('Boots'), findsOneWidget);
    expect(find.text('Box · 1 item'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Used tag'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Unused tag'));
    await tester.pumpAndSettle();
    expect(find.text('Boots'), findsNothing);
    expect(find.text('No items match the selected tags'), findsOneWidget);
    expect(find.text('Box · 1 item'), findsOneWidget);
  });

  testWidgets('описание вещи выводится между названием и контейнером', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final box = env.store.addBox(name: 'Winter');
    final boots = env.store.addItem(
      name: 'Boots',
      description: 'Black leather, size 42',
      boxId: box.id,
    );
    final cap = env.store.addItem(name: 'Cap', boxId: box.id);

    await _pumpContents(tester, env, box.id);

    final Finder bootsTile = find.byKey(
      ValueKey<String>('contents-item-${boots.id}'),
    );
    final Finder capTile = find.byKey(
      ValueKey<String>('contents-item-${cap.id}'),
    );
    expect(
      find.descendant(
        of: bootsTile,
        matching: find.text('Black leather, size 42'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: capTile,
        matching: find.text('Black leather, size 42'),
      ),
      findsNothing,
    );

    final double titleY = tester
        .getTopLeft(
          find.descendant(of: bootsTile, matching: find.text('Boots')),
        )
        .dy;
    final double descriptionY = tester
        .getTopLeft(
          find.descendant(
            of: bootsTile,
            matching: find.text('Black leather, size 42'),
          ),
        )
        .dy;
    final double containerY = tester
        .getTopLeft(
          find.descendant(of: bootsTile, matching: find.text('Winter')),
        )
        .dy;
    expect(titleY, lessThan(descriptionY));
    expect(descriptionY, lessThan(containerY));
  });

  testWidgets('пустые коробка и якорь показывают заглушки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final box = env.store.addBox(name: 'Empty box');
    final anchor = env.store.addAnchor(name: 'Empty anchor');

    await _pumpContents(tester, env, box.id);
    expect(find.text('No items in this box yet'), findsOneWidget);

    await _pumpContents(tester, env, anchor.id);
    expect(find.text('No items at this anchor yet'), findsOneWidget);
  });

  testWidgets('содержимое якоря: его коробки и вещи прямо на якоре', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final anchor = env.store.addAnchor(name: 'Left');
    final neighbor = env.store.addAnchor(name: 'Right');
    final box1 = env.store.addBox(name: 'Box 1', anchorId: anchor.id);
    env.store.addBox(name: 'Empty box', anchorId: anchor.id);
    final neighborBox = env.store.addBox(
      name: 'Other box',
      anchorId: neighbor.id,
    );
    final apple = env.store.addItem(name: 'Apple', boxId: box1.id);
    final peach = env.store.addItem(name: 'Peach', anchorId: anchor.id);
    final plum = env.store.addItem(name: 'Plum', boxId: neighborBox.id);
    final loose = env.store.addItem(name: 'Loose');

    await _pumpContents(tester, env, anchor.id);

    expect(find.text('Anchor · 2 boxes, 2 items'), findsOneWidget);
    final Finder appleTile = find.byKey(
      ValueKey<String>('contents-item-${apple.id}'),
    );
    final Finder peachTile = find.byKey(
      ValueKey<String>('contents-item-${peach.id}'),
    );
    expect(appleTile, findsOneWidget);
    expect(peachTile, findsOneWidget);
    expect(
      find.byKey(ValueKey<String>('contents-item-${plum.id}')),
      findsNothing,
    );
    expect(
      find.byKey(ValueKey<String>('contents-item-${loose.id}')),
      findsNothing,
    );
    expect(find.text('Empty box'), findsNothing);

    expect(
      find.descendant(of: appleTile, matching: find.text('Box 1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: peachTile, matching: find.text('Left')),
      findsOneWidget,
    );
    final EntityKindIcon appleIcon = tester.widget<EntityKindIcon>(
      find.descendant(of: appleTile, matching: find.byType(EntityKindIcon)),
    );
    final EntityKindIcon peachIcon = tester.widget<EntityKindIcon>(
      find.descendant(of: peachTile, matching: find.byType(EntityKindIcon)),
    );
    expect(appleIcon.kind, EntityKind.box);
    expect(peachIcon.kind, EntityKind.anchor);
  });

  testWidgets('тап по вещи и кнопка карточки открывают карточки', (
    WidgetTester tester,
  ) async {
    final _Env env = _Env();
    addTearDown(env.dispose);
    final box = env.store.addBox(name: 'Winter');
    final boots = env.store.addItem(name: 'Boots', boxId: box.id);

    await _pumpContents(tester, env, box.id);

    await tester.tap(
      find.byKey(ValueKey<String>('contents-item-${boots.id}')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EntityPage), findsOneWidget);
    expect(find.text('Boots'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('contents-open-card')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EntityPage), findsOneWidget);
    expect(find.text('Winter'), findsWidgets);
  });
}
