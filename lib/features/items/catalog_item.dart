/// Одна запись каталога.
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    this.note = '',
  });

  /// Уникальный идентификатор записи.
  final String id;

  /// Название — единственное обязательное поле.
  final String name;

  /// Произвольная заметка.
  final String note;

  CatalogItem copyWith({String? name, String? note}) {
    return CatalogItem(
      id: id,
      name: name ?? this.name,
      note: note ?? this.note,
    );
  }
}
