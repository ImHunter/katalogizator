import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:katalogizator/core/storage/app_storage.dart';
import 'package:katalogizator/data/db/app_database.dart';

class _FakePlatform implements StoragePlatform {
  _FakePlatform(this.internalPath, {this.sdFilesDir, this.externalInstall = false});

  final String internalPath;
  final String? sdFilesDir;
  final bool externalInstall;

  @override
  Future<StorageInfo> info() async => StorageInfo(
        externalInstall: externalInstall,
        sdFilesDir: sdFilesDir,
      );

  @override
  Future<String> internalRoot() async => internalPath;
}

void main() {
  late Directory temp;
  late String internalRoot;
  late String sdRoot;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('katalogizator_storage_');
    internalRoot = '${temp.path}/internal';
    sdRoot = '${temp.path}/sd';
    Directory(internalRoot).createSync(recursive: true);
    Directory(sdRoot).createSync(recursive: true);
  });

  tearDown(() {
    if (temp.existsSync()) {
      temp.deleteSync(recursive: true);
    }
  });

  void createDb(String root, {String content = 'db'}) {
    File('$root/${StorageResolver.dbName}').writeAsStringSync(content);
  }

  test('обычный запуск: данные во внутренней памяти', () async {
    createDb(internalRoot);
    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(internalRoot, sdFilesDir: sdRoot),
    ).resolve();
    expect(res.storage.root, internalRoot);
    expect(res.storage.onSd, isFalse);
    expect(res.movedFromRoot, isNull);
  });

  test('приложение перенесли на карту: БД, WAL и фото переезжают на SD', () async {
    createDb(internalRoot, content: 'db-data');
    File('$internalRoot/${StorageResolver.dbName}-wal').writeAsStringSync('wal');
    Directory('$internalRoot/photos/sub').createSync(recursive: true);
    File('$internalRoot/photos/a.jpg').writeAsStringSync('photo');
    File('$internalRoot/photos/sub/b.jpg').writeAsStringSync('photo2');

    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(
        internalRoot,
        sdFilesDir: sdRoot,
        externalInstall: true,
      ),
    ).resolve();
    expect(res.storage.root, sdRoot);
    expect(res.storage.onSd, isTrue);
    expect(res.movedFromRoot, internalRoot);
    expect(
      File('$sdRoot/${StorageResolver.dbName}').readAsStringSync(),
      'db-data',
    );
    expect(
      File('$sdRoot/${StorageResolver.dbName}-wal').readAsStringSync(),
      'wal',
    );
    expect(File('$sdRoot/photos/a.jpg').readAsStringSync(), 'photo');
    expect(File('$sdRoot/photos/sub/b.jpg').readAsStringSync(), 'photo2');
    // Исходник ещё на месте до успешного открытия базы.
    expect(File('$internalRoot/${StorageResolver.dbName}').existsSync(), isTrue);

    await StorageResolver.removeData(internalRoot);
    expect(File('$internalRoot/${StorageResolver.dbName}').existsSync(), isFalse);
    expect(Directory('$internalRoot/photos').existsSync(), isFalse);
    expect(File('$sdRoot/${StorageResolver.dbName}').existsSync(), isTrue);
  });

  test('перенос обратно на внутреннюю память', () async {
    createDb(sdRoot);
    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(internalRoot, sdFilesDir: sdRoot),
    ).resolve();
    expect(res.storage.root, internalRoot);
    expect(res.storage.onSd, isFalse);
    expect(res.movedFromRoot, sdRoot);
    expect(File('$internalRoot/${StorageResolver.dbName}').existsSync(), isTrue);
  });

  test('данные уже на карте — повторного переноса нет', () async {
    createDb(sdRoot);
    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(
        internalRoot,
        sdFilesDir: sdRoot,
        externalInstall: true,
      ),
    ).resolve();
    expect(res.storage.root, sdRoot);
    expect(res.movedFromRoot, isNull);
  });

  test('ошибка переноса — остаёмся на старой папке', () async {
    createDb(internalRoot);
    final File notDir = File('${temp.path}/not-a-dir')..writeAsStringSync('x');
    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(
        internalRoot,
        sdFilesDir: notDir.path,
        externalInstall: true,
      ),
    ).resolve();
    expect(res.storage.root, internalRoot);
    expect(res.movedFromRoot, isNull);
    expect(res.error, isNotNull);
    expect(File('$internalRoot/${StorageResolver.dbName}').existsSync(), isTrue);
  });

  test('новая установка на карте — данные пойдут на карту', () async {
    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(
        internalRoot,
        sdFilesDir: sdRoot,
        externalInstall: true,
      ),
    ).resolve();
    expect(res.storage.root, sdRoot);
    expect(res.movedFromRoot, isNull);
  });

  test('новая установка без карты — внутренняя память', () async {
    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(internalRoot),
    ).resolve();
    expect(res.storage.root, internalRoot);
    expect(res.storage.onSd, isFalse);
  });

  test('покинутая копия удаляется, когда данные уже в нужном месте', () async {
    createDb(internalRoot);
    createDb(sdRoot);
    final StorageResolution res = await StorageResolver(
      platform: _FakePlatform(
        internalRoot,
        sdFilesDir: sdRoot,
        externalInstall: true,
      ),
    ).resolve();
    expect(res.storage.root, sdRoot);
    expect(File('$internalRoot/${StorageResolver.dbName}').existsSync(), isFalse);
    expect(File('$sdRoot/${StorageResolver.dbName}').existsSync(), isTrue);
  });

  test('пути фото переписываются после переноса', () async {
    final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.photos).insert(
          PhotosCompanion.insert(
            id: 'p1',
            ownerKind: 0,
            ownerId: 'i1',
            position: 0,
            path: const Value<String>('/old/photos/a.jpg'),
          ),
        );
    await db.into(db.photos).insert(
          PhotosCompanion.insert(
            id: 'p2',
            ownerKind: 0,
            ownerId: 'i1',
            position: 1,
            path: const Value<String>('/gallery/b.jpg'),
          ),
        );
    await db.rewritePhotoPaths('/old/photos', '/new/photos');
    final Map<String, Photo> rows = <String, Photo>{
      for (final Photo row in await db.select(db.photos).get()) row.id: row,
    };
    expect(rows['p1']!.path, '/new/photos/a.jpg');
    expect(rows['p2']!.path, '/gallery/b.jpg');
  });
}
