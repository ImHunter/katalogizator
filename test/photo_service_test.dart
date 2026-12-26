import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/photo_service.dart';
import 'package:katalogizator/data/webp_info.dart';

class _FakePicker implements PhotoPicker {
  _FakePicker(this.path);

  final String? path;

  @override
  Future<String?> pick(PhotoSource source) async => path;
}

class _FakeProcessor implements PhotoProcessor {
  _FakeProcessor(this.draft);

  final PhotoDraft draft;
  PhotoSource? lastSource;
  PhotoStorageMode? lastMode;

  @override
  Future<PhotoDraft> process(
    String sourcePath, {
    required PhotoSource source,
    required PhotoStorageMode mode,
  }) async {
    lastSource = source;
    lastMode = mode;
    return draft;
  }
}

Uint8List _webpHeader(String chunk, {required int width, required int height}) {
  final Uint8List bytes = Uint8List(30);
  void put(int offset, List<int> values) {
    for (int i = 0; i < values.length; i++) {
      bytes[offset + i] = values[i];
    }
  }

  put(0, const <int>[0x52, 0x49, 0x46, 0x46]);
  put(8, const <int>[0x57, 0x45, 0x42, 0x50]);
  put(12, chunk.codeUnits);
  switch (chunk) {
    case 'VP8 ':
      put(23, const <int>[0x9D, 0x01, 0x2A]);
      put(26, <int>[width & 0xFF, (width >> 8) & 0x3F]);
      put(28, <int>[height & 0xFF, (height >> 8) & 0x3F]);
    case 'VP8L':
      bytes[20] = 0x2F;
      final int bits = (width - 1) | ((height - 1) << 14);
      put(21, <int>[
        bits & 0xFF,
        (bits >> 8) & 0xFF,
        (bits >> 16) & 0xFF,
        (bits >> 24) & 0xFF,
      ]);
    case 'VP8X':
      put(24, <int>[
        (width - 1) & 0xFF,
        ((width - 1) >> 8) & 0xFF,
        ((width - 1) >> 16) & 0xFF,
      ]);
      put(27, <int>[
        (height - 1) & 0xFF,
        ((height - 1) >> 8) & 0xFF,
        ((height - 1) >> 16) & 0xFF,
      ]);
  }
  return bytes;
}

void main() {
  test('выбранный файл проходит через обработчик', () async {
    final PhotoDraft draft = PhotoDraft(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      origin: PhotoOrigin.gallery,
      sourcePath: '/tmp/a.jpg',
    );
    final _FakeProcessor processor = _FakeProcessor(draft);
    final PhotoService service = PhotoService(
      picker: _FakePicker('/tmp/a.jpg'),
      processor: processor,
    );

    final PhotoDraft? result = await service.pick(
      PhotoSource.gallery,
      mode: PhotoStorageMode.database,
    );

    expect(result, same(draft));
    expect(processor.lastSource, PhotoSource.gallery);
    expect(processor.lastMode, PhotoStorageMode.database);
  });

  test('отмена выбора не доходит до обработчика', () async {
    final _FakeProcessor processor = _FakeProcessor(
      const PhotoDraft(path: '/tmp/a.jpg', origin: PhotoOrigin.camera),
    );
    final PhotoService service = PhotoService(
      picker: _FakePicker(null),
      processor: processor,
    );

    final PhotoDraft? result = await service.pick(
      PhotoSource.camera,
      mode: PhotoStorageMode.fileSystem,
    );

    expect(result, isNull);
    expect(processor.lastSource, isNull);
  });

  test('размер WebP читается из всех видов заголовка', () {
    for (final String chunk in <String>['VP8 ', 'VP8L', 'VP8X']) {
      final Uint8List bytes = _webpHeader(chunk, width: 1024, height: 768);
      final ({int width, int height})? size = webpSize(bytes);
      expect(size, isNotNull, reason: chunk);
      expect(size!.width, 1024, reason: chunk);
      expect(size.height, 768, reason: chunk);
      expect(isDatabaseReadyWebp(bytes), isTrue, reason: chunk);
    }
  });

  test('не-WebP и обрезанный заголовок не считаются готовым фото', () {
    final Uint8List jpeg = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 1, 2, 3]);
    expect(webpSize(jpeg), isNull);
    expect(isDatabaseReadyWebp(jpeg), isFalse);
    final Uint8List truncated = Uint8List.fromList(
      _webpHeader('VP8X', width: 10, height: 10).sublist(0, 20),
    );
    expect(webpSize(truncated), isNull);
  });

  test('WebP больше 1024 px не считается готовым для базы', () {
    final Uint8List bytes = _webpHeader('VP8X', width: 1025, height: 768);
    expect(webpSize(bytes), (width: 1025, height: 768));
    expect(isDatabaseReadyWebp(bytes), isFalse);
  });

  test('готовый WebP при импорте в базу не перекодируется', () async {
    final Uint8List ready = _webpHeader('VP8X', width: 1024, height: 768);
    int calls = 0;

    final Uint8List result = await encodePhotoBytesForDatabase(
      ready,
      compress: (Uint8List bytes) async {
        calls++;
        return Uint8List.fromList(<int>[9, 9]);
      },
    );

    expect(result, same(ready));
    expect(calls, 0);
  });

  test('не-WebP сжимается и возвращается результат сжатия', () async {
    final Uint8List source = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 1]);
    final Uint8List compressed = Uint8List.fromList(<int>[1, 2, 3]);

    final Uint8List result = await encodePhotoBytesForDatabase(
      source,
      compress: (Uint8List bytes) async => compressed,
    );

    expect(result, same(compressed));
  });

  test(
    'при ошибке или пустом результате сжатия остаются исходные байты',
    () async {
      final Uint8List source = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 1]);

      final Uint8List afterError = await encodePhotoBytesForDatabase(
        source,
        compress: (Uint8List bytes) async => throw StateError('нет кодека'),
      );
      final Uint8List afterEmpty = await encodePhotoBytesForDatabase(
        source,
        compress: (Uint8List bytes) async => Uint8List(0),
      );

      expect(afterError, same(source));
      expect(afterEmpty, same(source));
    },
  );
}
