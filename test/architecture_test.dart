import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Запрещённые направления импортов из `docs/architecture.md`.
const Map<String, List<String>> _forbidden = <String, List<String>>{
  'core': <String>['application', 'data', 'features'],
  'data': <String>['application', 'features'],
  'application': <String>['features'],
};

final RegExp _directive = RegExp(
  r'''^\s*(?:import|export|part(?:\s+of)?)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

List<File> _dartFiles(String relativeDir) {
  final Directory directory = Directory('lib/$relativeDir');
  if (!directory.existsSync()) {
    return const <File>[];
  }
  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((File file) => file.path.endsWith('.dart'))
      .toList();
}

String _relativeToLib(File file) {
  return file.path.replaceAll('\\', '/').replaceFirst(RegExp(r'^lib/'), '');
}

/// Переводит директиву файла [fromRelative] в путь относительно `lib/`.
String _resolve(String fromRelative, String directive) {
  if (directive.startsWith('package:katalogizator/')) {
    return directive.substring('package:katalogizator/'.length);
  }
  final List<String> parts = fromRelative.split('/')..removeLast();
  for (final String segment in directive.split('/')) {
    if (segment.isEmpty || segment == '.') {
      continue;
    }
    if (segment == '..') {
      if (parts.isNotEmpty) {
        parts.removeLast();
      }
    } else {
      parts.add(segment);
    }
  }
  return parts.join('/');
}

void main() {
  test('слои не импортируют верхние слои', () {
    final List<String> violations = <String>[];
    for (final MapEntry<String, List<String>> layer in _forbidden.entries) {
      for (final File file in _dartFiles(layer.key)) {
        final String relative = _relativeToLib(file);
        final String source = file.readAsStringSync();
        for (final Match match in _directive.allMatches(source)) {
          final String target = match.group(1)!;
          if (target.startsWith('dart:') ||
              (target.startsWith('package:') &&
                  !target.startsWith('package:katalogizator/'))) {
            continue;
          }
          final String resolved = _resolve(relative, target);
          for (final String forbidden in layer.value) {
            if (resolved == forbidden || resolved.startsWith('$forbidden/')) {
              violations.add('$relative → $resolved');
            }
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Направление зависимостей описано в docs/architecture.md: '
          'features → application → data → core',
    );
  });

  test('фичи не импортируют CatalogPersistence напрямую', () {
    final List<String> violations = <String>[];
    for (final File file in _dartFiles('features')) {
      final String relative = _relativeToLib(file);
      final String source = file.readAsStringSync();
      for (final Match match in _directive.allMatches(source)) {
        final String target = match.group(1)!;
        if (target.startsWith('dart:') ||
            (target.startsWith('package:') &&
                !target.startsWith('package:katalogizator/'))) {
          continue;
        }
        final String resolved = _resolve(relative, target);
        if (resolved == 'data/db/catalog_persistence.dart') {
          violations.add(relative);
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Экраны работают со снимком CatalogData и CatalogStore, '
          'запись в SQLite скрыта за ними',
    );
  });
}
