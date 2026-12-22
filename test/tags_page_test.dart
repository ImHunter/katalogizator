import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/core/tag_colors.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/application/scan/scan_outcome.dart';
import 'package:katalogizator/features/catalog/tags_page.dart';
import 'package:katalogizator/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'support/fake_nfc_scanner.dart';

Widget _wrap(CatalogStore store, Widget child) {
  final ScanController scan = ScanController(
    scanner: FakeNfcScanner(),
    store: store,
  );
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

void main() {
  testWidgets('вид тегов и значение добавляются и удаляются', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    await tester.pumpWidget(_wrap(store, const TagsPage()));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('nfc-status-strip')),
      findsOneWidget,
    );
    expect(find.text('No tag types yet'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    final TextField typeName = tester.widget<TextField>(find.byType(TextField));
    expect(typeName.textCapitalization, TextCapitalization.sentences);
    await tester.enterText(find.byType(TextField), 'Сезон');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagTypes.single.name, 'Сезон');
    expect(find.text('Сезон'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Зима');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final TagType type = store.tagTypes.single;
    expect(store.tagsOfType(type.id).single.name, 'Зима');

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(store.tags, isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.tags.single.name, 'Зима');
  });

  testWidgets('вид и тег переименовываются', (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    final TagType type = store.addTagType('Сезон');
    store.addTag(tagTypeId: type.id, name: 'Зима');

    await tester.pumpWidget(_wrap(store, const TagsPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Пора года');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagTypes.single.name, 'Пора года');

    await tester.tap(find.byIcon(Icons.edit_outlined).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Холод');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tags.single.name, 'Холод');
  });

  testWidgets('удаление вида снимает его теги', (WidgetTester tester) async {
    final CatalogStore store = CatalogStore();
    final TagType type = store.addTagType('Сезон');
    final Tag tag = store.addTag(tagTypeId: type.id, name: 'Зима');

    await tester.pumpWidget(_wrap(store, const TagsPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(store.tagTypes, isEmpty);
    expect(store.tags, isEmpty);
    expect(store.catalogTagById(tag.id), isNull);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.tagTypes.single.id, type.id);
    expect(store.catalogTagById(tag.id), isNotNull);
  });

  testWidgets('цвет вида тегов выбирается по нажатию на кружок', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final TagType type = store.addTagType('Сезон');
    await tester.pumpWidget(_wrap(store, const TagsPage()));
    await tester.pumpAndSettle();

    expect(type.color, kDefaultTagTypeColor);
    await tester.tap(find.byKey(ValueKey<String>('tag-type-color-${type.id}')));
    await tester.pumpAndSettle();
    final int changed = kTagTypeColors.last;
    await tester.tap(
      find.byKey(
        ValueKey<String>('tag-type-color-${changed.toRadixString(16)}'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagTypes.single.color, changed);
    final IconButton button = tester.widget<IconButton>(
      find.byKey(ValueKey<String>('tag-type-color-${type.id}')),
    );
    final Container dot = button.icon as Container;
    expect((dot.decoration! as BoxDecoration).color, Color(changed));

    // Палитра не попадает в диалог переименования вида.
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.byKey(
        ValueKey<String>(
          'tag-type-color-${kTagTypeColors[0].toRadixString(16)}',
        ),
      ),
      findsNothing,
    );
  });

  testWidgets('кружок цвета только у вида тегов и стоит после названия', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final TagType type = store.addTagType('Сезон');
    final Tag tag = store.addTag(tagTypeId: type.id, name: 'Зимняя');
    await tester.pumpWidget(_wrap(store, const TagsPage()));
    await tester.pumpAndSettle();

    final Finder typeButton = find.byKey(
      ValueKey<String>('tag-type-color-${type.id}'),
    );
    expect(typeButton, findsOneWidget);
    expect(find.byKey(ValueKey<String>('tag-color-${tag.id}')), findsNothing);
    expect(
      tester.getCenter(typeButton).dx,
      greaterThan(tester.getCenter(find.text('Сезон')).dx),
    );
  });

  test('в палитре есть светлые цвета', () {
    final int light = kTagTypeColors
        .where((int color) => tagColorForeground(color) == Colors.black)
        .length;

    expect(light, greaterThanOrEqualTo(2));
  });

  testWidgets('на экране тегов NFC на паузе и возобновляется после ухода', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final FakeNfcScanner scanner = FakeNfcScanner();
    final ScanController scan = ScanController(scanner: scanner, store: store);
    final List<ScanOutcome> outcomes = <ScanOutcome>[];
    final StreamSubscription<ScanOutcome> subscription = scan.outcomes.listen(
      outcomes.add,
    );
    addTearDown(subscription.cancel);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CatalogStore>.value(value: store),
          ChangeNotifierProvider<ScanController>.value(value: scan),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const TagsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(scan.isPaused, isTrue);
    scanner.scan('A-1');
    await tester.pump();
    expect(outcomes, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(scan.isPaused, isFalse);

    scanner.scan('A-2');
    await tester.pump();
    expect(outcomes, hasLength(1));
    expect(outcomes.single, isA<NewTagOutcome>());
  });
}
