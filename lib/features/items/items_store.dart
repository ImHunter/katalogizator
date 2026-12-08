import 'package:flutter/foundation.dart';

import 'catalog_item.dart';

/// Хранилище записей каталога.
///
/// Сейчас данные живут в памяти процесса. Когда появится постоянное хранилище
/// (sqlite, drift, файл), меняется только этот класс — экраны останутся прежними.
class ItemsStore extends ChangeNotifier {
  ItemsStore({List<CatalogItem>? initialItems})
      : _items = List<CatalogItem>.of(initialItems ?? const <CatalogItem>[]);

  /// Пример наполнения, чтобы список не был пустым при первом запуске.
  factory ItemsStore.seeded() {
    return ItemsStore(
      initialItems: const <CatalogItem>[
        CatalogItem(id: 'seed-1', name: 'The Hobbit', note: 'J. R. R. Tolkien'),
        CatalogItem(id: 'seed-2', name: 'Хоббит', note: 'Дж. Р. Р. Толкин'),
      ],
    );
  }

  final List<CatalogItem> _items;
  int _idCounter = 0;

  List<CatalogItem> get items => List<CatalogItem>.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;

  /// Фильтр по названию и заметке. Пустая строка возвращает всё.
  List<CatalogItem> search(String query) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return items;
    }
    return _items
        .where((CatalogItem item) {
          return item.name.toLowerCase().contains(normalized) ||
              item.note.toLowerCase().contains(normalized);
        })
        .toList(growable: false);
  }

  CatalogItem? findById(String id) {
    for (final CatalogItem item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  void add(String name, {String note = ''}) {
    _items.insert(
      0,
      CatalogItem(id: _newId(), name: name.trim(), note: note.trim()),
    );
    notifyListeners();
  }

  void update(String id, {required String name, String note = ''}) {
    final int index = _items.indexWhere((CatalogItem item) => item.id == id);
    if (index == -1) {
      return;
    }
    _items[index] = _items[index].copyWith(
      name: name.trim(),
      note: note.trim(),
    );
    notifyListeners();
  }

  void remove(String id) {
    final int before = _items.length;
    _items.removeWhere((CatalogItem item) => item.id == id);
    if (_items.length != before) {
      notifyListeners();
    }
  }

  String _newId() {
    _idCounter += 1;
    return '${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }
}
