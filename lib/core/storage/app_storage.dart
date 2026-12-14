import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Сведения о носителях: где установлено приложение и где лежит его папка на SD.
class StorageInfo {
  const StorageInfo({required this.externalInstall, this.sdFilesDir});

  /// Приложение установлено на внешний носитель (карту памяти).
  final bool externalInstall;

  /// Папка приложения на съёмной карте; `null` — карты нет.
  final String? sdFilesDir;
}

/// Платформенные сведения о хранилище. Отдельный интерфейс — ради тестов.
abstract class StoragePlatform {
  Future<StorageInfo> info();

  /// Внутренняя папка данных приложения (как `getApplicationDocumentsDirectory`).
  Future<String> internalRoot();
}

/// Нативная реализация: MethodChannel + path_provider.
class PlatformStoragePlatform implements StoragePlatform {
  const PlatformStoragePlatform();

  static const MethodChannel _channel = MethodChannel('katalogizator/storage');

  @override
  Future<StorageInfo> info() async {
    try {
      final Map<Object?, Object?>? raw =
          await _channel.invokeMapMethod<Object?, Object?>('getStorageInfo');
      return StorageInfo(
        externalInstall: raw?['externalInstall'] == true,
        sdFilesDir: raw?['sdFilesDir'] as String?,
      );
    } on MissingPluginException {
      return const StorageInfo(externalInstall: false);
    }
  }

  @override
  Future<String> internalRoot() async =>
      (await getApplicationDocumentsDirectory()).path;
}

/// Где лежат данные приложения (БД и `photos/`).
class AppStorage {
  const AppStorage({required this.root, required this.onSd});

  /// Папка с БД `katalogizator.sqlite` и фотографиями `photos/`.
  final String root;

  /// Данные лежат на съёмной карте.
  final bool onSd;
}

/// Результат выбора места данных при запуске.
class StorageResolution {
  const StorageResolution({
    required this.storage,
    this.movedFromRoot,
    this.error,
  });

  final AppStorage storage;

  /// Старая папка, откуда перенесли данные; нужна, чтобы переписать пути фото
  /// в БД. `null` — переноса не было.
  final String? movedFromRoot;

  /// Ошибка переноса; при ней работаем со старой папкой, данные не потеряны.
  final String? error;
}

/// Выбирает папку данных и переносит их вслед за системным переносом приложения.
///
/// Android переносит на карту только APK; приватные данные остаются внутри.
/// Поэтому, если приложение теперь установлено на карте, переносим сюда БД и
/// фотографии, а при переносе приложения обратно — возвращаем их.
class StorageResolver {
  StorageResolver({required this.platform});

  /// Имя файла БД (должно совпадать с `driftDatabase`).
  static const String dbName = 'katalogizator.sqlite';

  /// Хвосты SQLite рядом с БД.
  static const List<String> _sidecars = <String>['-wal', '-shm', '-journal'];

  final StoragePlatform platform;

  Future<StorageResolution> resolve() async {
    final StorageInfo info = await platform.info();
    final String internalRoot = await platform.internalRoot();
    final String? sdRoot = info.sdFilesDir;
    final bool useSd =
        info.externalInstall && sdRoot != null && sdRoot.isNotEmpty;
    final String desiredRoot = useSd ? sdRoot : internalRoot;
    final String? otherRoot = sdRoot == null || sdRoot.isEmpty
        ? null
        : (useSd ? internalRoot : sdRoot);

    final bool desiredHasDb = File(_dbPath(desiredRoot)).existsSync();
    final bool otherHasDb =
        otherRoot != null && File(_dbPath(otherRoot)).existsSync();

    String finalRoot = desiredRoot;
    String? movedFrom;
    String? error;
    if (!desiredHasDb && otherHasDb) {
      try {
        _migrate(otherRoot, desiredRoot);
        movedFrom = otherRoot;
      } on Object catch (e) {
        // Не удалось перенести — работаем со старой папкой, чтобы не потерять
        // данные.
        finalRoot = otherRoot;
        error = e.toString();
      }
    } else if (desiredHasDb && otherHasDb) {
      // Старая копия осталась после прерванного удаления: актуальные данные
      // уже в нужном месте.
      await removeData(otherRoot);
    }

    return StorageResolution(
      storage: AppStorage(
        root: finalRoot,
        onSd: sdRoot != null && sdRoot.isNotEmpty && finalRoot == sdRoot,
      ),
      movedFromRoot: movedFrom,
      error: error,
    );
  }

  /// Удаляет копию данных в папке [root] после успешного переноса.
  static Future<void> removeData(String root) async {
    for (final String name in <String>[
      dbName,
      for (final String sidecar in _sidecars) '$dbName$sidecar',
    ]) {
      final File file = File('$root/$name');
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
    final Directory photos = Directory('$root/photos');
    if (photos.existsSync()) {
      photos.deleteSync(recursive: true);
    }
  }

  static String _dbPath(String root) => '$root/$dbName';

  static String _baseName(String path) =>
      path.split(RegExp(r'[\\/]')).last;

  /// Копирует БД и `photos/` из [fromRoot] в [toRoot].
  ///
  /// Сначала всё копируется во временные имена, и только потом переименовывается:
  /// БД — последней. Так при обрыве в целевой папке не появится «главный» файл
  /// БД без боковых файлов.
  void _migrate(String fromRoot, String toRoot) {
    if (!File('$fromRoot/$dbName').existsSync()) {
      throw StateError('Нет базы данных в $fromRoot');
    }
    Directory(toRoot).createSync(recursive: true);

    final Directory photosFrom = Directory('$fromRoot/photos');
    final Directory photosTo = Directory('$toRoot/photos');
    final Directory photosPart = Directory('$toRoot/photos.part');
    bool photosStaged = false;
    final List<MapEntry<File, File>> parts = <MapEntry<File, File>>[];

    try {
      if (photosFrom.existsSync()) {
        if (photosPart.existsSync()) {
          photosPart.deleteSync(recursive: true);
        }
        _copyDirectory(photosFrom, photosPart);
        photosStaged = true;
      }

      final List<String> names = <String>[
        for (final String sidecar in _sidecars) '$dbName$sidecar',
        dbName,
      ];
      for (final String name in names) {
        final File source = File('$fromRoot/$name');
        if (!source.existsSync()) {
          continue;
        }
        final File destination = File('$toRoot/$name');
        final File part = File('${destination.path}.part');
        source.copySync(part.path);
        if (part.lengthSync() != source.lengthSync()) {
          throw StateError('Копия $name не совпала по размеру');
        }
        parts.add(MapEntry<File, File>(part, destination));
      }

      if (photosStaged) {
        if (photosTo.existsSync()) {
          photosTo.deleteSync(recursive: true);
        }
        photosPart.renameSync(photosTo.path);
      }
      // Боковые файлы SQLite переименовываем раньше самой БД.
      for (final MapEntry<File, File> pair in parts) {
        pair.key.renameSync(pair.value.path);
      }
    } on Object {
      for (final MapEntry<File, File> pair in parts) {
        if (pair.key.existsSync()) {
          pair.key.deleteSync();
        }
      }
      if (photosPart.existsSync()) {
        photosPart.deleteSync(recursive: true);
      }
      rethrow;
    }
  }

  static void _copyDirectory(Directory from, Directory to) {
    to.createSync(recursive: true);
    for (final FileSystemEntity entity in from.listSync()) {
      final String name = _baseName(entity.path);
      if (entity is Directory) {
        _copyDirectory(entity, Directory('${to.path}/$name'));
      } else if (entity is File) {
        entity.copySync('${to.path}/$name');
      }
    }
  }
}
