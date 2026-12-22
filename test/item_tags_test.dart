import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/core/tag_colors.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/item.dart';
import 'package:katalogizator/data/models/tag.dart';
import 'package:katalogizator/data/models/tag_type.dart';
import 'package:katalogizator/application/scan/scan_controller.dart';
import 'package:katalogizator/features/catalog/item_tags.dart';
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
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('в карточке вещи тег выбирается и снимается', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final TagType type = store.addTagType('Сезон');
    final Tag winter = store.addTag(tagTypeId: type.id, name: 'Зимняя');
    store.addTag(tagTypeId: type.id, name: 'Летняя');
    final Item item = store.addItem(name: 'Сапоги');

    await tester.pumpWidget(
      _wrap(store, ItemTags(item: store.itemById(item.id)!)),
    );
    await tester.pumpAndSettle();

    expect(find.text('No tags'), findsOneWidget);

    await tester.tap(find.text('Choose tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Зимняя'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.tagsOfItem(item.id).single.id, winter.id);
    expect(find.text('Зимняя'), findsOneWidget);

    await tester.tap(find.text('Choose tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Летняя'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Один тег на вид: «Зимняя» заменена на «Летнюю».
    expect(store.tagsOfItem(item.id).single.name, 'Летняя');
  });

  testWidgets('без тегов в системе область «Теги» открывает экран тегов', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final Item item = store.addItem(name: 'Сапоги');

    await tester.pumpWidget(
      _wrap(store, ItemTags(item: store.itemById(item.id)!)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose tags'));
    await tester.pumpAndSettle();
    expect(find.byType(TagsPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ItemTags), findsOneWidget);
  });

  testWidgets('вид без значений: область «Теги» открывает экран тегов', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    store.addTagType('Сезон');
    final Item item = store.addItem(name: 'Сапоги');

    await tester.pumpWidget(
      _wrap(store, ItemTags(item: store.itemById(item.id)!)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    expect(find.byType(TagsPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ItemTags), findsOneWidget);
  });

  testWidgets('тег в карточке окрашен в цвет своего вида', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore();
    final int color = kTagTypeColors[2];
    final TagType type = store.addTagType('Сезон', color: color);
    final Tag winter = store.addTag(tagTypeId: type.id, name: 'Зимняя');
    final Item item = store.addItem(
      name: 'Сапоги',
      tagIds: <String>[winter.id],
    );

    await tester.pumpWidget(
      _wrap(store, ItemTags(item: store.itemById(item.id)!)),
    );
    await tester.pumpAndSettle();

    Chip chip() => tester.widget<Chip>(find.widgetWithText(Chip, 'Зимняя'));
    expect(chip().backgroundColor, tagColorBackground(color));
    expect(chip().labelStyle?.color, tagColorForeground(color));

    final int next = kTagTypeColors[3];
    store.updateTagType(type.copyWith(color: next));
    await tester.pump();
    expect(chip().backgroundColor, tagColorBackground(next));
  });
}
