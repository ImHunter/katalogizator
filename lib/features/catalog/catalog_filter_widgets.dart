import 'package:material_ui/material_ui.dart';

import '../../core/tag_colors.dart';
import '../../data/catalog_store.dart';
import '../../data/models/tag.dart';

/// Поле поиска по каталогу.
class CatalogSearchField extends StatefulWidget {
  const CatalogSearchField({
    super.key,
    required this.hint,
    required this.query,
    required this.onChanged,
  });

  final String hint;
  final String query;
  final ValueChanged<String> onChanged;

  @override
  State<CatalogSearchField> createState() => _CatalogSearchFieldState();
}

class _CatalogSearchFieldState extends State<CatalogSearchField> {
  late final TextEditingController _text = TextEditingController(
    text: widget.query,
  );

  @override
  void didUpdateWidget(covariant CatalogSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Внешний сброс фильтров (clearFilters) должен дойти до поля.
    if (widget.query != _text.text) {
      _text.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _text,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: widget.hint,
          prefixIcon: const Icon(Icons.search),
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

/// Горизонтальная полоса фильтра по тегам.
class CatalogTagFilter extends StatelessWidget {
  const CatalogTagFilter({
    super.key,
    required this.store,
    required this.selected,
    required this.onToggle,
  });

  final CatalogStore store;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final List<Tag> tags = store.tags;
    if (tags.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: tags.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final Tag tag = tags[index];
          final bool isSelected = selected.contains(tag.id);
          final int argb = store.colorOfTag(tag);
          final ColorScheme colors = Theme.of(context).colorScheme;
          final Color background = tagColorBackground(argb);
          return Center(
            child: FilterChip(
              label: Text(tag.name),
              selected: isSelected,
              onSelected: (_) => onToggle(tag.id),
              backgroundColor: isSelected
                  ? background
                  : tagFilterBackground(argb, colors.surface),
              selectedColor: background,
              side: BorderSide(color: background),
              labelStyle: TextStyle(
                color: isSelected ? tagColorForeground(argb) : colors.onSurface,
              ),
              checkmarkColor: tagColorForeground(argb),
            ),
          );
        },
      ),
    );
  }
}
