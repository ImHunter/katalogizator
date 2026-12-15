import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/core/tag_colors.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';
import 'package:katalogizator/data/nfc/scan_controller.dart';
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
    await tester.enterText(find.byType(TextField), 'Сезон');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagTypes.single.name, 'Сезон');
    expect(find.text('Сезон'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Зима');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final TagType type = store.tagTypes.single;
    expect(store.tagsOfType(type.id).single.name, 'Зима');

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(store.tags, isEmpty);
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
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagTypes.single.name, 'Пора года');

    await tester.tap(find.byIcon(Icons.edit_outlined).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Холод');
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
    final int changed = kTagTypeColors[2];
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

  testWidgets('кружок в строке тега открывает выбор цвета вида', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final TagType type = store.addTagType('Сезон');
    final Tag tag = store.addTag(tagTypeId: type.id, name: 'Зимняя');
    await tester.pumpWidget(_wrap(store, const TagsPage()));
    await tester.pumpAndSettle();

    final Finder tagButton = find.byKey(
      ValueKey<String>('tag-color-${tag.id}'),
    );
    expect(tagButton, findsOneWidget);
    await tester.tap(tagButton);
    await tester.pumpAndSettle();
    final int changed = kTagTypeColors[4];
    await tester.tap(
      find.byKey(
        ValueKey<String>('tag-type-color-${changed.toRadixString(16)}'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagTypes.single.color, changed);
    final IconButton tagCircle = tester.widget<IconButton>(
      find.byKey(ValueKey<String>('tag-color-${tag.id}')),
    );
    final Container tagDot = tagCircle.icon as Container;
    expect((tagDot.decoration! as BoxDecoration).color, Color(changed));
  });
}
