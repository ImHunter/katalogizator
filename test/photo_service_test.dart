import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:katalogizator/core/settings/settings_storage.dart';
import 'package:katalogizator/data/models/item_photo.dart';
import 'package:katalogizator/data/photo_service.dart';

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
      const PhotoDraft(
        path: '/tmp/a.jpg',
        origin: PhotoOrigin.camera,
      ),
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
}
