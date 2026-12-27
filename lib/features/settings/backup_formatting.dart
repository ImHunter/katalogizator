import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/backup/backup_files.dart';
import '../../data/backup/backup_save_info.dart';
import '../../data/backup/backup_store.dart';
import '../../l10n/app_localizations.dart';

/// Понятное описание места, где лежит резервная копия.
String backupLocationLabel(
  AppLocalizations l10n, {
  required BackupLocationKind kind,
  String? folder,
  String? providerName,
}) {
  final String clean = folder?.trim() ?? '';
  return switch (kind) {
    BackupLocationKind.internalStorage =>
      clean.isEmpty ? l10n.backupLocationInternal : clean,
    BackupLocationKind.sdCard =>
      clean.isEmpty ? l10n.backupLocationSdCard : '${l10n.backupLocationSdCard}/$clean',
    BackupLocationKind.downloads =>
      clean.isEmpty ? l10n.backupLocationDownloads : '${l10n.backupLocationDownloads}/$clean',
    BackupLocationKind.other =>
      providerName?.trim().isNotEmpty == true
          ? providerName!.trim()
          : l10n.backupLocationChosen,
  };
}

/// Подпись папки резервных копий.
String backupFolderLabel(AppLocalizations l10n, BackupFolder folder) {
  return backupLocationLabel(
    l10n,
    kind: folder.locationKind,
    folder: folder.folder,
    providerName: folder.providerName,
  );
}

/// Место сохранения записи журнала.
String backupRecordLocation(AppLocalizations l10n, ExportRecord record) {
  return backupLocationLabel(
    l10n,
    kind: record.locationKind,
    folder: record.folder,
    providerName: record.providerName,
  );
}

/// Дата и время в локальном формате; [withYear] — с годом.
String formatBackupDate(
  BuildContext context,
  DateTime moment, {
  bool withYear = true,
}) {
  final String locale = Localizations.localeOf(context).toLanguageTag();
  final DateTime local = moment.toLocal();
  final String date = DateFormat(
    withYear ? 'd MMMM y' : 'd MMMM',
    locale,
  ).format(local);
  final String time = DateFormat.Hm(locale).format(local);
  return '$date, $time';
}

/// Размер файла в человекочитаемом виде.
String? formatBackupFileSize(
  BuildContext context,
  AppLocalizations l10n,
  int? bytes,
) {
  if (bytes == null || bytes < 0) {
    return null;
  }
  final String locale = Localizations.localeOf(context).toLanguageTag();
  final NumberFormat format = NumberFormat('#,##0.#', locale);
  if (bytes < 1024) {
    return l10n.backupFileSize('$bytes', l10n.backupSizeBytes);
  }
  final double kb = bytes / 1024;
  if (kb < 1024) {
    return l10n.backupFileSize(format.format(kb), l10n.backupSizeKb);
  }
  final double mb = kb / 1024;
  if (mb < 1024) {
    return l10n.backupFileSize(format.format(mb), l10n.backupSizeMb);
  }
  return l10n.backupFileSize(format.format(mb / 1024), l10n.backupSizeGb);
}

/// Относительное время вида «2 часа назад».
String? formatBackupRelativeTime(
  BuildContext context,
  DateTime moment, {
  DateTime? now,
}) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final Duration diff = (now ?? DateTime.now()).difference(moment.toLocal());
  if (diff.isNegative || diff.inMinutes < 1) {
    return l10n.backupTimeJustNow;
  }
  if (diff.inMinutes < 60) {
    return l10n.backupTimeMinutesAgo(diff.inMinutes);
  }
  if (diff.inHours < 24) {
    return l10n.backupTimeHoursAgo(diff.inHours);
  }
  return l10n.backupTimeDaysAgo(diff.inDays);
}

/// Сводка того, что вошло в архив.
String backupRecordSummary(AppLocalizations l10n, ExportRecord record) {
  final List<String> parts = <String>[
    '${record.anchorCount} ${l10n.backupAnchorsLabel(record.anchorCount)}',
    '${record.boxCount} ${l10n.backupBoxesLabel(record.boxCount)}',
    '${record.itemCount} ${l10n.backupItemsLabel(record.itemCount)}',
    '${record.photoCount} ${l10n.backupPhotosLabel(record.photoCount)}',
  ];
  final int? tagCount = record.tagCount;
  if (tagCount != null) {
    parts.add('$tagCount ${l10n.backupTagsLabel(tagCount)}');
  }
  final int? nfcCount = record.nfcCount;
  if (nfcCount != null) {
    parts.add('$nfcCount ${l10n.backupNfcLabel(nfcCount)}');
  }
  return parts.join(' · ');
}

/// Предупреждение об изменении каталога после экспорта.
String? backupSinceChangedLabel(
  BuildContext context,
  ExportRecord record,
  int currentItemCount,
) {
  final int delta = currentItemCount - record.itemCount;
  if (delta == 0) {
    return null;
  }
  final String signed = delta > 0 ? '+$delta' : '$delta';
  return AppLocalizations.of(
    context,
  ).backupStaleSinceChanged(delta.abs(), signed);
}

/// Строка версии и формата для экрана результатов.
String? backupVersionValue(AppLocalizations l10n, ExportRecord record) {
  final String? appVersion = record.appVersion;
  final int? formatVersion = record.formatVersion;
  if (appVersion == null || appVersion.isEmpty || formatVersion == null) {
    return null;
  }
  return l10n.backupVersionValue(l10n.appTitle, appVersion, formatVersion);
}
