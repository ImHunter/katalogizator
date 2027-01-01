import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:katalogizator/core/section_header.dart';
import 'package:katalogizator/data/catalog_store.dart';
import 'package:katalogizator/data/models/entity.dart';
import 'package:katalogizator/features/catalog/catalog_view.dart';
import 'package:katalogizator/l10n/app_localizations.dart';

Widget _wrap(CatalogStore store, {EntityKind depth = EntityKind.item}) {
  return ChangeNotifierProvider<CatalogStore>.value(
    value: store,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: CatalogView(depth: depth, showCreateButton: false)),
    ),
  );
}

({CatalogStore store, String anchorId, String boxId}) _fixture() {
  final CatalogStore store = CatalogStore();
  final anchor = store.addAnchor(name: 'Левый отсек', description: 'Верхний');
  final box = store.addBox(
    name: 'Зимняя обувь',
    description: 'В коробке',
    anchorId: anchor.id,
  );
  final item = store.addItem(name: 'Кроссовки', boxId: box.id);
  final type = store.addTagType('Пора');
  final tag = store.addTag(tagTypeId: type.id, name: 'Летняя');
  store.setItemTags(item.id, <String>[tag.id]);
  return (store: store, anchorId: anchor.id, boxId: box.id);
}

void main() {
  testWidgets('уровни каталога различаются шрифтом, иконками и линиями', (
    WidgetTester tester,
  ) async {
    final fixture = _fixture();
    await tester.pumpWidget(_wrap(fixture.store));
    await tester.pumpAndSettle();

    final ThemeData theme = Theme.of(tester.element(find.text('Кроссовки')));
    final ColorScheme colors = theme.colorScheme;
    final TextTheme text = theme.textTheme;

    expect(find.byType(SectionHeader), findsOneWidget);

    final Text anchorTitle = tester.widget<Text>(find.text('Левый отсек'));
    expect(anchorTitle.style?.fontSize, text.titleSmall?.fontSize);
    expect(anchorTitle.style?.fontWeight, text.titleSmall?.fontWeight);
    expect(anchorTitle.style?.color, colors.primary);

    final Text anchorSubtitle = tester.widget<Text>(find.text('Верхний'));
    expect(anchorSubtitle.style?.fontSize, text.bodySmall?.fontSize);
    expect(anchorSubtitle.style?.color, colors.onSurfaceVariant);

    final Icon anchorIcon = tester.widget<Icon>(
      find.byIcon(Icons.anchor_outlined),
    );
    expect(anchorIcon.color, colors.primary);
    expect(anchorIcon.size, 20);

    final ExpansionTile anchorTile = tester.widget<ExpansionTile>(
      find.byKey(PageStorageKey<String>('anchor-${fixture.anchorId}-')),
    );
    expect(anchorTile.backgroundColor, isNull);
    expect(anchorTile.collapsedBackgroundColor, isNull);
    expect(anchorTile.iconColor, isNull);
    expect(anchorTile.collapsedIconColor, isNull);

    final Text boxTitle = tester.widget<Text>(find.text('Зимняя обувь'));
    expect(boxTitle.style, text.titleMedium);

    final Text boxSubtitle = tester.widget<Text>(find.text('В коробке'));
    expect(boxSubtitle.style?.fontSize, text.bodyMedium?.fontSize);
    expect(boxSubtitle.style?.color, colors.onSurfaceVariant);

    final Icon boxIcon = tester.widget<Icon>(
      find.byIcon(Icons.inventory_2_outlined),
    );
    expect(boxIcon.color, colors.onSurfaceVariant);
    expect(boxIcon.size, 24);

    final ExpansionTile boxTile = tester.widget<ExpansionTile>(
      find.byKey(PageStorageKey<String>('box-${fixture.boxId}')),
    );
    expect(boxTile.shape, const Border());
    expect(boxTile.collapsedShape, const Border());

    final Text itemTitle = tester.widget<Text>(find.text('Кроссовки'));
    expect(itemTitle.style?.fontSize, text.bodyLarge?.fontSize);
    expect(itemTitle.style?.fontWeight, text.bodyLarge?.fontWeight);

    final Finder itemTile = find.ancestor(
      of: find.text('Кроссовки'),
      matching: find.byType(ListTile),
    );
    final Text tags = tester.widget<Text>(
      find.descendant(of: itemTile, matching: find.text('Летняя')),
    );
    expect(tags.style?.fontSize, text.bodySmall?.fontSize);
    expect(tags.style?.color, colors.onSurfaceVariant);
  });

  testWidgets('на глубине Якорь строка якоря сохраняет свой стиль', (
    WidgetTester tester,
  ) async {
    final fixture = _fixture();
    await tester.pumpWidget(_wrap(fixture.store, depth: EntityKind.anchor));
    await tester.pumpAndSettle();

    final ThemeData theme = Theme.of(tester.element(find.text('Левый отсек')));
    final ListTile tile = tester.widget<ListTile>(
      find.ancestor(
        of: find.text('Левый отсек'),
        matching: find.byType(ListTile),
      ),
    );
    final Text title = tester.widget<Text>(find.text('Левый отсек'));
    final Icon icon = tester.widget<Icon>(find.byIcon(Icons.anchor_outlined));

    expect(tile.tileColor, isNull);
    expect(title.style?.fontSize, theme.textTheme.titleSmall?.fontSize);
    expect(title.style?.fontWeight, theme.textTheme.titleSmall?.fontWeight);
    expect(title.style?.color, theme.colorScheme.primary);
    expect(icon.color, theme.colorScheme.primary);
  });

  testWidgets('на глубине Коробка строки коробок остаются без линий', (
    WidgetTester tester,
  ) async {
    final fixture = _fixture();
    await tester.pumpWidget(_wrap(fixture.store, depth: EntityKind.box));
    await tester.pumpAndSettle();

    final ThemeData theme = Theme.of(tester.element(find.text('Зимняя обувь')));
    final Text title = tester.widget<Text>(find.text('Зимняя обувь'));
    final Icon icon = tester.widget<Icon>(
      find.byIcon(Icons.inventory_2_outlined),
    );
    final ListTile tile = tester.widget<ListTile>(
      find.ancestor(
        of: find.text('Зимняя обувь'),
        matching: find.byType(ListTile),
      ),
    );

    expect(title.style, theme.textTheme.titleMedium);
    expect(icon.color, theme.colorScheme.onSurfaceVariant);
    expect(icon.size, 24);
    expect(tile.tileColor, isNull);
  });

  testWidgets('группы «Без якоря» и «Без коробки» следуют тем же уровням', (
    WidgetTester tester,
  ) async {
    final CatalogStore store = CatalogStore()..addItem(name: 'Сапоги');
    await tester.pumpWidget(_wrap(store));
    await tester.pumpAndSettle();

    final BuildContext context = tester.element(find.text('Сапоги'));
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);

    final Text noAnchor = tester.widget<Text>(
      find.text(l10n.catalogWithoutAnchor),
    );
    expect(noAnchor.style?.fontSize, theme.textTheme.titleSmall?.fontSize);
    expect(noAnchor.style?.fontWeight, theme.textTheme.titleSmall?.fontWeight);
    expect(noAnchor.style?.color, theme.colorScheme.primary);

    final Text noBox = tester.widget<Text>(find.text(l10n.catalogWithoutBox));
    expect(noBox.style, theme.textTheme.titleMedium);
  });
}
