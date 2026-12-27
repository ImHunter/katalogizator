import 'dart:convert';

import '../../core/settings/settings_storage.dart';
import 'backup_files.dart';
import 'backup_save_info.dart';

/// Одна успешная запись журнала экспортов.
class ExportRecord {
  const ExportRecord({
    required this.exportedAt,
    required this.fileName,
    required this.locationKind,
    this.folder,
    this.providerName,
    required this.anchorCount,
    required this.boxCount,
    required this.itemCount,
    required this.photoCount,
    required this.skippedPhotos,
    this.fileSize,
    this.uri,
    this.tagCount,
    this.nfcCount,
    this.durationMs,
    this.appVersion,
    this.formatVersion,
  });

  final DateTime exportedAt;
  final String fileName;
  final BackupLocationKind locationKind;
  final String? folder;
  final String? providerName;
  final int anchorCount;
  final int boxCount;
  final int itemCount;
  final int photoCount;
  final int skippedPhotos;
  final int? fileSize;
  final String? uri;
  final int? tagCount;
  final int? nfcCount;
  final int? durationMs;
  final String? appVersion;
  final int? formatVersion;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'exportedAt': exportedAt.toUtc().toIso8601String(),
      'fileName': fileName,
      'locationKind': locationKind.name,
      'folder': folder,
      'providerName': providerName,
      'anchorCount': anchorCount,
      'boxCount': boxCount,
      'itemCount': itemCount,
      'photoCount': photoCount,
      'skippedPhotos': skippedPhotos,
      'fileSize': fileSize,
      'uri': uri,
      'tagCount': tagCount,
      'nfcCount': nfcCount,
      'durationMs': durationMs,
      'appVersion': appVersion,
      'formatVersion': formatVersion,
    };
  }

  static ExportRecord? tryFromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final Object? exportedAtRaw = raw['exportedAt'];
    final Object? fileNameRaw = raw['fileName'];
    if (exportedAtRaw is! String ||
        fileNameRaw is! String ||
        fileNameRaw.isEmpty) {
      return null;
    }
    final DateTime? exportedAt = DateTime.tryParse(exportedAtRaw);
    if (exportedAt == null) {
      return null;
    }
    String? text(Object? value) {
      if (value is! String) {
        return null;
      }
      final String trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    int count(String key) {
      final Object? value = raw[key];
      return value is int ? value : 0;
    }

    int? nullableCount(String key) {
      final Object? value = raw[key];
      return value is int && value >= 0 ? value : null;
    }

    final Object? kindRaw = raw['locationKind'];
    final BackupLocationKind kind = kindRaw is String
        ? backupLocationKindFromName(kindRaw)
        : BackupLocationKind.other;
    return ExportRecord(
      exportedAt: exportedAt.toLocal(),
      fileName: fileNameRaw,
      locationKind: kind,
      folder: text(raw['folder']),
      providerName: text(raw['providerName']),
      anchorCount: count('anchorCount'),
      boxCount: count('boxCount'),
      itemCount: count('itemCount'),
      photoCount: count('photoCount'),
      skippedPhotos: count('skippedPhotos'),
      fileSize: nullableCount('fileSize'),
      uri: text(raw['uri']),
      tagCount: nullableCount('tagCount'),
      nfcCount: nullableCount('nfcCount'),
      durationMs: nullableCount('durationMs'),
      appVersion: text(raw['appVersion']),
      formatVersion: nullableCount('formatVersion'),
    );
  }
}

/// Настройки резервного копирования, которые не должны пропадать вместе с
/// каталогом: выбранная папка и журнал экспортов.
class BackupStore {
  BackupStore(this._storage);

  static const String _folderKey = 'backup.folder';
  static const String _journalKey = 'backup.exportJournal';
  static const int maxJournalEntries = 20;

  final SettingsStorage _storage;

  Future<BackupFolder?> loadFolder() async {
    final String? raw = await _storage.readValue(_folderKey);
    if (raw == null) {
      return null;
    }
    try {
      final Object? json = jsonDecode(raw);
      if (json is! Map) {
        return null;
      }
      final Object? uri = json['uri'];
      final bool isDefault = json['default'] == true;
      if (!isDefault && (uri is! String || uri.trim().isEmpty)) {
        return null;
      }
      final Object? kind = json['kind'];
      return BackupFolder(
        uri: uri is String && uri.trim().isNotEmpty ? uri.trim() : null,
        isDefault: isDefault,
        locationKind: kind is String
            ? backupLocationKindFromName(kind)
            : BackupLocationKind.other,
        folder: _text(json['folder']),
        providerName: _text(json['providerName']),
      );
    } on Object {
      return null;
    }
  }

  Future<void> saveFolder(BackupFolder? folder) async {
    if (folder == null) {
      await _storage.writeValue(_folderKey, null);
      return;
    }
    await _storage.writeValue(
      _folderKey,
      jsonEncode(<String, Object?>{
        'uri': folder.uri,
        'default': folder.isDefault,
        'kind': folder.locationKind.name,
        'folder': folder.folder,
        'providerName': folder.providerName,
      }),
    );
  }

  Future<List<ExportRecord>> loadJournal() async {
    final String? raw = await _storage.readValue(_journalKey);
    if (raw == null) {
      return const <ExportRecord>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      final Object? entriesRaw = decoded is Map
          ? decoded['entries']
          : decoded;
      if (entriesRaw is! List) {
        return const <ExportRecord>[];
      }
      final List<ExportRecord> entries = <ExportRecord>[];
      for (final Object? item in entriesRaw) {
        final ExportRecord? record = ExportRecord.tryFromJson(item);
        if (record != null) {
          entries.add(record);
        }
      }
      entries.sort(
        (ExportRecord a, ExportRecord b) =>
            b.exportedAt.compareTo(a.exportedAt),
      );
      return entries.take(maxJournalEntries).toList(growable: false);
    } on Object {
      return const <ExportRecord>[];
    }
  }

  Future<void> saveJournal(List<ExportRecord> entries) async {
    final Map<String, Object?> payload = <String, Object?>{
      'version': 2,
      'entries': <Map<String, Object?>>[
        for (final ExportRecord entry
            in entries.take(maxJournalEntries))
          entry.toJson(),
      ],
    };
    await _storage.writeValue(_journalKey, jsonEncode(payload));
  }

  static String? _text(Object? value) {
    if (value is! String) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
