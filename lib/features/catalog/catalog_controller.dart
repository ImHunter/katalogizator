import 'package:flutter/foundation.dart';

import '../../data/models/entity.dart';

/// Что показывает виджет каталога.
@immutable
class CatalogScope {
  const CatalogScope.all() : anchorId = null, boxId = null;

  const CatalogScope.anchor(String this.anchorId) : boxId = null;

  const CatalogScope.box(String this.boxId) : anchorId = null;

  final String? anchorId;
  final String? boxId;

  bool get isAll => anchorId == null && boxId == null;
}

/// Что подставить новой сущности, если виджет открыт не «Показать всё».
@immutable
class CatalogPreset {
  const CatalogPreset({this.anchorId, this.boxId});

  final String? anchorId;
  final String? boxId;

  bool get isEmpty => anchorId == null && boxId == null;
}

/// Запрос «+»: сущность какого вида создать и с какой предустановкой.
@immutable
class CatalogCreateRequest {
  const CatalogCreateRequest({required this.kind, required this.preset});

  final EntityKind kind;
  final CatalogPreset preset;
}

/// Состояние виджета каталога: что показать и какие фильтры включены.
///
/// Хозяин экрана может держать контроллер у себя и командовать виджетом:
/// `showAll()`, `showAnchor(id)`, `showBox(id)`.
class CatalogController extends ChangeNotifier {
  factory CatalogController({CatalogScope scope = const CatalogScope.all()}) =>
      CatalogController._(scope);

  CatalogController._(this._scope);

  CatalogScope _scope;
  String _query = '';
  final Set<String> _tagIds = <String>{};

  CatalogScope get scope => _scope;
  String get query => _query;
  Set<String> get tagIds => Set<String>.unmodifiable(_tagIds);

  /// Что предустановить новой сущности: якорь, коробку или ничего.
  CatalogPreset get preset =>
      CatalogPreset(anchorId: _scope.anchorId, boxId: _scope.boxId);

  void showAll() {
    _scope = const CatalogScope.all();
    notifyListeners();
  }

  void showAnchor(String anchorId) {
    _scope = CatalogScope.anchor(anchorId);
    notifyListeners();
  }

  void showBox(String boxId) {
    _scope = CatalogScope.box(boxId);
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) {
      return;
    }
    _query = value;
    notifyListeners();
  }

  void toggleTag(String tagId) {
    if (!_tagIds.remove(tagId)) {
      _tagIds.add(tagId);
    }
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _tagIds.clear();
    notifyListeners();
  }
}
