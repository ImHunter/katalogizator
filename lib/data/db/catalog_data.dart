import '../models/anchor.dart' as models;
import '../models/box.dart' as models;
import '../models/entity.dart' as models;
import '../models/item.dart' as models;
import '../models/tag.dart' as models;
import '../models/tag_type.dart' as models;

/// Снимок каталога — всё, что нужно сохранить и загрузить.
class CatalogData {
  const CatalogData({
    this.anchors = const <models.Anchor>[],
    this.boxes = const <models.Box>[],
    this.items = const <models.Item>[],
    this.tagTypes = const <models.TagType>[],
    this.tags = const <models.Tag>[],
  });

  final List<models.Anchor> anchors;
  final List<models.Box> boxes;
  final List<models.Item> items;
  final List<models.TagType> tagTypes;
  final List<models.Tag> tags;

  /// Сколько всего фотографий у якорей, коробок и вещей снимка.
  int get photoCount {
    int count = 0;
    for (final models.Entity entity in <models.Entity>[
      ...anchors,
      ...boxes,
      ...items,
    ]) {
      count += entity.photos.length;
    }
    return count;
  }
}
