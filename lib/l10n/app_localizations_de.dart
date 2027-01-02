// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Entresol';

  @override
  String get addItem => 'Gegenstand hinzufügen';

  @override
  String get addBox => 'Box hinzufügen';

  @override
  String get addAnchor => 'Anker hinzufügen';

  @override
  String get save => 'Speichern';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get nameLabel => 'Name';

  @override
  String get choose => 'Auswählen';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get languageSection => 'Sprache';

  @override
  String get languageSystem => 'Systemsprache';

  @override
  String get themeSection => 'Darstellung';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get scanSection => 'Scannen';

  @override
  String get scanFeedbackTitle => 'Scan-Feedback';

  @override
  String get scanFeedbackNote =>
      'Eine kurze Vibration bestätigt das Lesen von Tags. Visuelle Hinweise bleiben erhalten.';

  @override
  String get scanRepeat => 'Wiederholung';

  @override
  String get aboutSection => 'Über';

  @override
  String get whatsNewTitle => 'Neuigkeiten';

  @override
  String get whatsNewLoadError =>
      'Die Änderungshistorie konnte nicht geladen werden';

  @override
  String get privacyPolicyTitle => 'Datenschutzerklärung';

  @override
  String get privacyPolicyLoadError =>
      'Die Datenschutzerklärung konnte nicht geladen werden';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get catalogSearchHint => 'Katalog durchsuchen';

  @override
  String get catalogWithoutAnchor => 'Ohne Anker';

  @override
  String get catalogWithoutBox => 'Ohne Box';

  @override
  String get catalogEmpty => 'Der Katalog ist leer';

  @override
  String get catalogEmptyHint => 'Gegenstand hinzufügen – er erscheint hier.';

  @override
  String get catalogEmptyHintBox => 'Box hinzufügen – sie erscheint hier.';

  @override
  String get catalogEmptyHintAnchor => 'Anker hinzufügen – er erscheint hier.';

  @override
  String get catalogNoResults => 'Nichts gefunden';

  @override
  String get catalogTitle => 'Katalog';

  @override
  String get itemNewTitle => 'Neuer Gegenstand';

  @override
  String get itemDescriptionLabel => 'Beschreibung';

  @override
  String get itemNoBox => 'Gegenstand ohne Box';

  @override
  String get itemBoxField => 'Box';

  @override
  String get itemAnchorField => 'Anker';

  @override
  String get entityAddDescription => 'Beschreibung hinzufügen';

  @override
  String get entityKindItem => 'Gegenstand';

  @override
  String get entityKindBox => 'Box';

  @override
  String get entityKindAnchor => 'Anker';

  @override
  String get entityDeleteItem => 'Gegenstand löschen';

  @override
  String get entityDeleteBox => 'Box löschen';

  @override
  String get entityDeleteAnchor => 'Anker löschen';

  @override
  String get entityNoPhoto => 'Kein Foto';

  @override
  String get photoMakeDefault => 'Als Hauptfoto festlegen';

  @override
  String get photoReplace => 'Ersetzen';

  @override
  String get photoComingSoon => 'Die Fotobearbeitung folgt später';

  @override
  String get photoDelete => 'Foto löschen';

  @override
  String get photoDeleteTitle => 'Foto löschen?';

  @override
  String get photoDeleteMessage => 'Das Foto wird gelöscht.';

  @override
  String get entityOpenCard => 'Karte öffnen';

  @override
  String get entityOpenCatalog => 'Katalog öffnen';

  @override
  String get entityDeleted => 'Gelöscht';

  @override
  String get quickScanBound => 'Verknüpfung geändert';

  @override
  String get undo => 'Rückgängig';

  @override
  String get entityNoAnchor => 'Ohne Anker';

  @override
  String anchorNeighbors(int count) {
    return 'Nachbarn: $count';
  }

  @override
  String get entityToBox => 'In eine Box umwandeln';

  @override
  String get entityToBoxTitle => 'In eine Box umwandeln?';

  @override
  String get entityToBoxMessage =>
      'Der Anker ist danach kein Anker mehr: Fotos werden gelöscht, Nachbarn verlieren ihre Verknüpfung, Boxen bleiben ohne Anker, und Gegenstände am Anker verlieren ihre Zuordnung.';

  @override
  String get entityToBoxDone => 'Jetzt ist es eine Box';

  @override
  String get entityToAnchor => 'In einen Anker umwandeln';

  @override
  String get entityToAnchorTitle => 'In einen Anker umwandeln?';

  @override
  String get entityToAnchorMessage =>
      'Die Box ist danach keine Box mehr: Fotos werden gelöscht, es gibt keine Nachbarn, und ihre Gegenstände verlieren ihre Zuordnung.';

  @override
  String get entityToAnchorDone => 'Jetzt ist es ein Anker';

  @override
  String get entityNeighbors => 'Nachbarn';

  @override
  String get neighborsEmpty => 'Noch keine Nachbarn';

  @override
  String get newBoxTitle => 'Neue Box';

  @override
  String get newAnchorTitle => 'Neuer Anker';

  @override
  String get tagIsBox => 'Das ist eine Box';

  @override
  String get tagIsAnchor => 'Das ist ein Anker';

  @override
  String get tagSkip => 'Überspringen';

  @override
  String get tagUnknownTitle => 'Unbekanntes Tag';

  @override
  String get tagUnknownHint =>
      'Dieses Tag ist noch nirgends zugeordnet. Wählen Sie, wie das neue Tag behandelt werden soll.';

  @override
  String get tagKindBoxSubtitle =>
      'Neue Box erstellen oder mit einer vorhandenen verknüpfen';

  @override
  String get tagKindAnchorSubtitle =>
      'Neuen Anker erstellen oder mit einem vorhandenen verknüpfen';

  @override
  String get deleteTitle => 'Löschen?';

  @override
  String deleteMessage(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get deleteConfirm => 'Löschen';

  @override
  String get photoCaption => 'Bildunterschrift';

  @override
  String get photoStorageSection => 'Fotos';

  @override
  String get photoStorageDatabase => 'In der Datenbank';

  @override
  String get photoStorageFileSystem => 'In Dateien';

  @override
  String get photoStorageNote =>
      'Beim Wechsel des Modus werden alle Fotos in den neuen Speicher umgewandelt.';

  @override
  String get photoConversionTitle => 'Fotos konvertieren';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Foto $done von $total wird konvertiert…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Konvertiert: $converted von $total. Fehler: $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'Der Katalog konnte nicht gespeichert werden. Die konvertierten Fotos wurden noch nicht geschrieben; die Quelldateien blieben erhalten.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity: $reason';
  }

  @override
  String get photoConversionErrorMissing => 'Datei nicht gefunden';

  @override
  String get photoConversionErrorEncode =>
      'Datei konnte nicht gelesen oder komprimiert werden';

  @override
  String get photoConversionErrorWrite =>
      'Datei konnte nicht geschrieben werden';

  @override
  String get photoConversionErrorOther => 'Konvertierungsfehler';

  @override
  String get close => 'Schließen';

  @override
  String get photoSourceCamera => 'Kamera';

  @override
  String get photoSourceGallery => 'Galerie';

  @override
  String get photoAdd => 'Foto hinzufügen';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos: $count',
      one: 'Foto: 1',
      zero: 'Fotos: (keine)',
    );
    return '$_temp0';
  }

  @override
  String get photoPickFailed => 'Das Foto konnte nicht hinzugefügt werden';

  @override
  String get catalogOfBox => 'Box-Katalog';

  @override
  String get catalogOfAnchor => 'Anker-Katalog';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get tagsEmpty => 'Noch keine Tag-Typen';

  @override
  String get addTagType => 'Neuer Tag-Typ';

  @override
  String get tagTypeColor => 'Farbe';

  @override
  String get addTag => 'Neuer Tag';

  @override
  String get tagsSection => 'Tags';

  @override
  String get editTags => 'Tags auswählen';

  @override
  String get noTags => 'Keine Tags';

  @override
  String get deleteTagTypeTitle => 'Tag-Typ löschen?';

  @override
  String get deleteTagTypeMessage =>
      'Seine Tags werden von allen Gegenständen entfernt.';

  @override
  String get deleteTagTitle => 'Tag löschen?';

  @override
  String get deleteTagMessage =>
      'Der Tag wird von allen Gegenständen entfernt.';

  @override
  String get rename => 'Umbenennen';

  @override
  String get nameTaken => 'Dieser Name ist bereits vergeben';

  @override
  String get itemFind => 'Suchen';

  @override
  String get pickBoxTitle => 'Box auswählen';

  @override
  String get pickAnchorTitle => 'Anker auswählen';

  @override
  String get pickNeighborTitle => 'Nachbarn auswählen';

  @override
  String pickNeighborFor(String name) {
    return 'Nachbar für Anker „$name“';
  }

  @override
  String get pickBoxSearchHint => 'Boxen nach Namen suchen';

  @override
  String get pickAnchorSearchHint => 'Anker nach Namen suchen';

  @override
  String get quickScanBoxTooltip => 'Box-Tag scannen';

  @override
  String get quickScanAnchorTooltip => 'Anker-Tag scannen';

  @override
  String get quickScanNeedBox =>
      'Das ist keine Box. Bitte ein Box-Tag scannen.';

  @override
  String get quickScanNeedAnchor =>
      'Das ist kein Anker. Bitte ein Anker-Tag scannen.';

  @override
  String get searchFinish => 'Suche beenden';

  @override
  String get searchUnknownTag => 'Unbekanntes Tag';

  @override
  String get searchBingo => 'Bingo';

  @override
  String get searchHot => 'Heiß';

  @override
  String get searchWarm => 'Warm';

  @override
  String get searchCold => 'Kalt';

  @override
  String get searchMiss => 'Daneben';

  @override
  String get nfcDisabled =>
      'NFC ist ausgeschaltet. Bitte in den Telefon-Einstellungen einschalten.';

  @override
  String get nfcStatusUnavailable => 'Nicht verfügbar';

  @override
  String get nfcModeScanning => 'Scannen';

  @override
  String get nfcModeBingo => 'Bingo';

  @override
  String get nfcModeNeighbors => 'Nachbarn festlegen';

  @override
  String get nfcModeBinding => 'Verknüpfung';

  @override
  String nfcTagValue(String uid) {
    return 'Tag: $uid';
  }

  @override
  String get nfcTagAbsent => 'Kein Tag zugewiesen';

  @override
  String get nfcTagInstall => 'Tag zuweisen';

  @override
  String get nfcTagInstallMode => 'Tag wird zugewiesen';

  @override
  String get nfcTagInstallPrompt => 'Tag an das Telefon halten';

  @override
  String get nfcTagInstalled => 'Tag zugewiesen';

  @override
  String get nfcTagAlreadyInstalled => 'Tag bereits zugewiesen';

  @override
  String get nfcTagRemoved => 'Tag entfernt';

  @override
  String get nfcTagMoveTitle => 'Tag verschieben?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'Dieses Tag ist bereits mit der Box „$owner“ verknüpft. Die Verknüpfung auf diese Box „$target“ verschieben?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'Dieses Tag ist bereits mit dem Anker „$owner“ verknüpft. Die Verknüpfung auf diesen Anker „$target“ verschieben?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'Das aktuelle Tag „$uid“ wird entfernt.';
  }

  @override
  String get nfcTagMoveConfirm => 'Verschieben';

  @override
  String get nfcTagWrongTypeBox =>
      'Einer Box kann kein Anker-Tag zugewiesen werden.';

  @override
  String get nfcTagWrongTypeAnchor =>
      'Einem Anker kann kein Box-Tag zugewiesen werden.';

  @override
  String get pickTagTitle => 'Tag auswählen';

  @override
  String get nfcTagNone => 'Kein Tag';

  @override
  String get nfcTagPickerEmpty =>
      'Keine gespeicherten Tags. Ein neues Tag durch Scannen zuweisen.';

  @override
  String get neighborsStart => 'Nachbarn festlegen';

  @override
  String get neighborsFinish => 'Nachbarn festlegen beenden';

  @override
  String get neighborsAdd => 'Nachbarn hinzufügen';

  @override
  String get neighborsCreateAnchor =>
      'Anker erstellen und als Nachbarn hinzufügen';

  @override
  String get neighborsToggleStatus => 'Markierung ändern';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return 'Anker „$name“ – bestätigt ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return 'Anker „$name“ – hinzugefügt +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return 'Box „$box“ → Anker „$anchor“ – bestätigt ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return 'Box „$box“ → Anker „$anchor“ – hinzugefügt +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return 'Box „$name“ – kein Anker';
  }

  @override
  String get neighborsLogUnknown => 'Unbekanntes Tag – (nicht anwendbar)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return 'Anker „$name“ – liest sich selbst (nicht anwendbar)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return 'Box „$box“ → Anker „$anchor“ – liest sich selbst (nicht anwendbar)';
  }

  @override
  String get neighborsDeleteTitle => 'Nachbarn entfernen?';

  @override
  String neighborsDeleteMessage(String name) {
    return '„$name“ aus den Nachbarn entfernen?';
  }

  @override
  String get neighborsDeleteConfirm => 'Entfernen';

  @override
  String get backupSection => 'Sicherung';

  @override
  String get backupExportTitle => 'Daten exportieren';

  @override
  String get backupExportProgressTitle => 'Daten werden exportiert…';

  @override
  String get backupExportResultTitle => 'Exportergebnisse';

  @override
  String get backupExportSubtitle =>
      'Daten und Fotos in einem Archiv speichern';

  @override
  String get backupImportTitle => 'Daten importieren';

  @override
  String get backupImportSubtitle =>
      'Aktuelle Daten aus einer .asl-Datei ersetzen';

  @override
  String get backupExportPreparing => 'Archiv wird vorbereitet…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Fotos: $done von $total';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Archiv fertig. Anker: $anchors, Boxen: $boxes, Gegenstände: $items, Fotos: $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'Datei: $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Ort: $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Nicht aufgenommene Fotos: $count';
  }

  @override
  String get backupImportConfirmTitle => 'Daten ersetzen?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Aktuelle Daten: Anker $anchors, Boxen $boxes, Gegenstände $items, Fotos $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Archiv: Anker $anchors, Boxen $boxes, Gegenstände $items, Fotos $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Ersetzen';

  @override
  String backupImportProgress(int done, int total) {
    return 'Foto $done von $total wird importiert…';
  }

  @override
  String get backupImportProcessing => 'Daten werden importiert…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Daten importiert. Anker: $anchors, Boxen: $boxes, Gegenstände: $items, Fotos: $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Reparierte Verweise: $count';
  }

  @override
  String get backupExportFailedTitle => 'Export fehlgeschlagen';

  @override
  String get backupExportCancelledTitle => 'Export abgebrochen';

  @override
  String get backupImportFailedTitle => 'Import fehlgeschlagen';

  @override
  String get backupErrorDamaged =>
      'Die Datei ist keine gültige Sicherungsdatei oder beschädigt.';

  @override
  String get backupErrorUnsupported =>
      'Nicht unterstützte Version des Sicherungsformats.';

  @override
  String get backupErrorInvalid =>
      'Die Sicherungsdatei enthält keine gültigen Daten.';

  @override
  String get backupErrorWrongExtension =>
      'Bitte eine Sicherungsdatei mit der Endung .asl auswählen.';

  @override
  String get backupErrorPhotoMissing =>
      'In der Sicherungsdatei fehlen Fotos, die in den Daten aufgeführt sind.';

  @override
  String get backupErrorPhotoEncode =>
      'Ein Foto konnte nicht für den aktuellen Speichermodus vorbereitet werden.';

  @override
  String get backupErrorRead =>
      'Die Sicherungsdatei konnte nicht gelesen werden.';

  @override
  String get backupErrorWrite => 'Die Daten konnten nicht geschrieben werden.';

  @override
  String get backupErrorSaveCancelled =>
      'Das Speichern wurde abgebrochen. Die Datei wurde nicht gespeichert.';

  @override
  String get backupErrorSaveFailed =>
      'Die Sicherungsdatei konnte nicht gespeichert werden.';

  @override
  String get backupLocationInternal => 'Interner Speicher';

  @override
  String get backupLocationSdCard => 'SD-Karte';

  @override
  String get backupLocationDownloads => 'Downloads';

  @override
  String get backupLocationChosen => 'Gewählter Ort';

  @override
  String get backupErrorUnknown => 'Unerwarteter Fehler.';

  @override
  String get saveFailed =>
      'Änderungen konnten nicht gespeichert werden. Bitte freien Speicher prüfen und erneut versuchen.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get backupFolderTitle => 'Sicherungsordner';

  @override
  String get backupFolderNotChosen => 'Nicht ausgewählt';

  @override
  String get backupFolderChange => 'Ändern';

  @override
  String get backupFolderChangeMenu => 'Ordner ändern…';

  @override
  String get backupFolderChooseTitle => 'Sicherungsordner';

  @override
  String get backupFolderChoosePrompt => 'Ordner für Sicherungen wählen.';

  @override
  String get backupFolderChooseAction => 'Ordner auswählen';

  @override
  String get backupExportSaveAs => 'Speichern unter…';

  @override
  String backupLastExport(String date, String file) {
    return 'Letzter Export: $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'Der Sicherungsordner ist nicht verfügbar. Bitte einen anderen Ordner wählen.';

  @override
  String get backupErrorFolderRead =>
      'Der Sicherungsordner konnte nicht gelesen werden.';

  @override
  String get backupImportPickerTitle => 'Sicherungsdatei auswählen';

  @override
  String get backupImportFolderOther => 'Anderer Ordner…';

  @override
  String get backupImportChooseFolder => 'Ordner auswählen…';

  @override
  String get backupImportFolderPrompt =>
      'Den Ordner mit den .asl-Dateien auswählen.';

  @override
  String get backupImportEmptyFolder =>
      'In diesem Ordner gibt es keine .asl-Dateien.';

  @override
  String get backupImportInspecting => 'Archiv wird geprüft…';

  @override
  String get backupImportChoosingFolder => 'Ordner wird ausgewählt…';

  @override
  String backupFileSize(String value, String unit) {
    return '$value $unit';
  }

  @override
  String get backupSizeBytes => 'B';

  @override
  String get backupSizeKb => 'KB';

  @override
  String get backupSizeMb => 'MB';

  @override
  String get backupSizeGb => 'GB';

  @override
  String get backupClearTitle => 'Katalog leeren';

  @override
  String get backupClearSubtitle =>
      'Alle Entitäten, Tags und Fotos aus der Datenbank löschen';

  @override
  String get backupClearEmptySubtitle => 'Der Katalog ist bereits leer';

  @override
  String get backupClearConfirmTitle => 'Katalog leeren?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'Alle Daten werden gelöscht: Anker – $anchors, Boxen – $boxes, Gegenstände – $items, Tags – $tags, Fotos in der Datenbank – $photos.\n\nFotodateien auf dem Datenträger bleiben erhalten.\nDiese Aktion kann nicht rückgängig gemacht werden.';
  }

  @override
  String get backupClearConfirmAction => 'Leeren';

  @override
  String get backupClearDone => 'Katalog geleert';

  @override
  String get backupClearFailed => 'Der Katalog konnte nicht geleert werden.';

  @override
  String get backupFolderDefaultSuffix => ' (Standard)';

  @override
  String get backupLastExportTitle => 'Letzter Export';

  @override
  String get backupLastExportNone =>
      'Noch keine Sicherungen. Erste Sicherung erstellen.';

  @override
  String get backupDetails => 'Details';

  @override
  String get backupShare => 'Teilen';

  @override
  String get backupDone => 'Fertig';

  @override
  String get backupBack => 'Zurück';

  @override
  String get backupContinue => 'Weiter';

  @override
  String get backupOr => 'oder';

  @override
  String get backupEmptyExportTitle => 'Der Katalog ist leer';

  @override
  String get backupEmptyExportBody =>
      'Die Sicherung wird leer sein: Es gibt keine Daten zum Speichern.';

  @override
  String backupExportToFolder(String folder) {
    return 'In Ordner $folder';
  }

  @override
  String get backupFolderReset => 'Zurücksetzen';

  @override
  String get backupFolderResetDone => 'Standardordner ausgewählt';

  @override
  String get backupResultsDone => 'Export abgeschlossen';

  @override
  String get backupFileField => 'Datei';

  @override
  String get backupLocationField => 'Ort';

  @override
  String get backupSizeField => 'Größe';

  @override
  String get backupVersionField => 'Version';

  @override
  String get backupWhatsIncluded => 'Inhalt der Datei';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, Format $format';
  }

  @override
  String get backupPrivacyNote =>
      'Die .asl-Datei ist nicht verschlüsselt: Andere Apps können sie lesen.';

  @override
  String get backupJournalTitle => 'Exportprotokoll';

  @override
  String get backupJournalOpen => 'Gesamtes Protokoll';

  @override
  String get backupJournalEmpty => 'Das Protokoll ist leer';

  @override
  String backupArchiveCreated(String date) {
    return 'Sicherung vom $date';
  }

  @override
  String get backupFileFound => 'Datei gefunden';

  @override
  String get backupTimeJustNow => 'gerade eben';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Minuten',
      one: 'vor 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Stunden',
      one: 'vor 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'vor 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Anker',
      one: 'Anker',
    );
    return '$_temp0';
  }

  @override
  String backupBoxesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Boxen',
      one: 'Box',
    );
    return '$_temp0';
  }

  @override
  String backupItemsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gegenstände',
      one: 'Gegenstand',
    );
    return '$_temp0';
  }

  @override
  String backupPhotosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$_temp0';
  }

  @override
  String backupTagsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags',
      one: 'Tag',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'NFC-Tags',
      one: 'NFC-Tag',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Anker';

  @override
  String get backupCategoryBoxes => 'Boxen';

  @override
  String get backupCategoryItems => 'Gegenstände';

  @override
  String get backupCategoryPhotos => 'Fotos';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seither geändert: $signed Gegenstände',
      one: 'Seither geändert: $signed Gegenstand',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Fotos wurden nicht aufgenommen: Dateien sind nicht verfügbar',
      one: '1 Foto wurde nicht aufgenommen: Dateien sind nicht verfügbar',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'Das Archiv enthält keine Sicherungs-Markierungsdatei.';

  @override
  String get backupErrorFileMissing =>
      'Die Datei wurde nicht gefunden: Sie wurde möglicherweise verschoben oder gelöscht.';

  @override
  String get backupFolderFallbackNotice =>
      'Der ausgewählte Ordner ist nicht verfügbar. Die Sicherung wurde in Documents/antresol gespeichert.';

  @override
  String get backupImportSourcePrompt =>
      'Woher sollen die Daten stammen? Der aktuelle Katalog wird ersetzt.';

  @override
  String get backupImportFromThisFile => 'Aus dieser Datei importieren';

  @override
  String get backupImportOtherFile => 'Andere Datei auswählen…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Öffnet den Ordner Documents/antresol';

  @override
  String get backupRecentCopies => 'Letzte Sicherungen';

  @override
  String get backupImportConfirmPageTitle => 'Import bestätigen';

  @override
  String get backupImportTableNow => 'Jetzt';

  @override
  String get backupImportTableFile => 'In der Datei';

  @override
  String get backupImportReplaceWarning =>
      'Die aktuellen Daten werden vollständig ersetzt. Der Import kann nicht rückgängig gemacht werden.';

  @override
  String get backupImportSafety => 'Aktuelle Daten zuerst sichern';

  @override
  String get backupImportSafetySubtitle =>
      'Den aktuellen Katalog vor dem Import in einer neuen Sicherung speichern';

  @override
  String get backupImportStart => 'Importieren';

  @override
  String get backupImportSafetyFailed =>
      'Die aktuellen Daten konnten nicht gespeichert werden. Import abgebrochen.';

  @override
  String get backupImportSafetyProgress => 'Aktuelle Daten werden gespeichert…';

  @override
  String get backupToCatalog => 'Zum Katalog';

  @override
  String contentsBoxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Boxen',
      one: '$count Box',
    );
    return '$_temp0';
  }

  @override
  String contentsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gegenstände',
      one: '$count Gegenstand',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'In dieser Box sind noch keine Gegenstände';

  @override
  String get contentsEmptyAnchor =>
      'An diesem Anker sind noch keine Gegenstände';

  @override
  String get contentsEmptyFilter =>
      'Keine Gegenstände mit den ausgewählten Tags';

  @override
  String get hapticsDiagnosticsTitle => 'Vibrationsdiagnose';

  @override
  String get hapticsDiagnosticsNote =>
      'Rohe Vibrationsmuster ohne NFC und Suchlogik';

  @override
  String get hapticsExplicitAmplitude => 'Explizite Amplitude 255';

  @override
  String get hapticsUsage => 'AudioAttributes-Nutzung';

  @override
  String get hapticsUsageDefault => 'Standard';

  @override
  String get hapticsUsageAlarm => 'Wecker';

  @override
  String get hapticsUsageNotification => 'Benachrichtigung';

  @override
  String get hapticsUsageAccessibility => 'Barrierefreiheit';

  @override
  String get hapticsCancelBefore => 'Vibration vor dem Abspielen abbrechen';

  @override
  String get hapticsPatternTick => '30 ms';

  @override
  String get hapticsPatternLong => '1000 ms';

  @override
  String get hapticsPatternDouble => '2 × 200 ms, Pause 400 ms';

  @override
  String get hapticsPatternTriple => '3 × 200 ms, Pause 200 ms';

  @override
  String get hapticsStop => 'Stopp';

  @override
  String get hapticsNoVibrator => 'Dieses Gerät hat keinen Vibrator';

  @override
  String get hapticsLoadError =>
      'Vibrator-Eigenschaften konnten nicht gelesen werden';

  @override
  String get hapticsPlayError => 'Vibration konnte nicht gestartet werden';

  @override
  String get homeAction => 'Zur Hauptseite';
}
