// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Entresol';

  @override
  String get addItem => 'Ajouter un objet';

  @override
  String get addBox => 'Ajouter une boîte';

  @override
  String get addAnchor => 'Ajouter une ancre';

  @override
  String get save => 'Enregistrer';

  @override
  String get cancel => 'Annuler';

  @override
  String get delete => 'Supprimer';

  @override
  String get nameLabel => 'Nom';

  @override
  String get choose => 'Choisir';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get languageSection => 'Langue';

  @override
  String get languageSystem => 'Langue du système';

  @override
  String get themeSection => 'Apparence';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get scanSection => 'Scan';

  @override
  String get scanFeedbackTitle => 'Retour du scan';

  @override
  String get scanFeedbackNote =>
      'Une courte vibration confirme la lecture des étiquettes. Les indications visuelles restent affichées.';

  @override
  String get scanRepeat => 'répétition';

  @override
  String get aboutSection => 'À propos';

  @override
  String get whatsNewTitle => 'Nouveautés';

  @override
  String get whatsNewLoadError =>
      'Impossible de charger l\'historique des modifications';

  @override
  String get privacyPolicyTitle => 'Politique de confidentialité';

  @override
  String get privacyPolicyLoadError =>
      'Impossible de charger la politique de confidentialité';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get catalogSearchHint => 'Rechercher dans le catalogue';

  @override
  String get catalogWithoutAnchor => 'Sans ancre';

  @override
  String get catalogWithoutBox => 'Sans boîte';

  @override
  String get catalogEmpty => 'Le catalogue est vide';

  @override
  String get catalogEmptyHint => 'Ajoutez un objet — il apparaîtra ici.';

  @override
  String get catalogEmptyHintBox => 'Ajoutez une boîte — elle apparaîtra ici.';

  @override
  String get catalogEmptyHintAnchor =>
      'Ajoutez une ancre — elle apparaîtra ici.';

  @override
  String get catalogNoResults => 'Aucun résultat';

  @override
  String get catalogTitle => 'Catalogue';

  @override
  String get itemNewTitle => 'Nouvel objet';

  @override
  String get itemDescriptionLabel => 'Description';

  @override
  String get itemNoBox => 'Objet sans boîte';

  @override
  String get itemBoxField => 'Boîte';

  @override
  String get itemAnchorField => 'Ancre';

  @override
  String get entityAddDescription => 'ajouter une description';

  @override
  String get entityKindItem => 'Objet';

  @override
  String get entityKindBox => 'Boîte';

  @override
  String get entityKindAnchor => 'Ancre';

  @override
  String get entityDeleteItem => 'Supprimer l\'objet';

  @override
  String get entityDeleteBox => 'Supprimer la boîte';

  @override
  String get entityDeleteAnchor => 'Supprimer l\'ancre';

  @override
  String get entityNoPhoto => 'Aucune photo';

  @override
  String get photoMakeDefault => 'Définir comme principale';

  @override
  String get photoReplace => 'Remplacer';

  @override
  String get photoComingSoon => 'La modification des photos arrivera plus tard';

  @override
  String get photoDelete => 'Supprimer la photo';

  @override
  String get photoDeleteTitle => 'Supprimer la photo ?';

  @override
  String get photoDeleteMessage => 'La photo sera supprimée.';

  @override
  String get entityOpenCard => 'Ouvrir la fiche';

  @override
  String get entityOpenCatalog => 'Ouvrir le catalogue';

  @override
  String get entityDeleted => 'Supprimé';

  @override
  String get quickScanBound => 'Association modifiée';

  @override
  String get undo => 'Annuler';

  @override
  String get entityNoAnchor => 'Sans ancre';

  @override
  String anchorNeighbors(int count) {
    return 'Voisins : $count';
  }

  @override
  String get entityToBox => 'Convertir en boîte';

  @override
  String get entityToBoxTitle => 'Convertir en boîte ?';

  @override
  String get entityToBoxMessage =>
      'L\'ancre cessera d\'être une ancre : les photos seront supprimées, les voisins perdront le lien, les boîtes resteront sans ancre et les objets sur l\'ancre perdront leur association.';

  @override
  String get entityToBoxDone => 'C\'est maintenant une boîte';

  @override
  String get entityToAnchor => 'Convertir en ancre';

  @override
  String get entityToAnchorTitle => 'Convertir en ancre ?';

  @override
  String get entityToAnchorMessage =>
      'La boîte cessera d\'être une boîte : les photos seront supprimées, elle n\'aura pas de voisins et ses objets perdront leur association.';

  @override
  String get entityToAnchorDone => 'C\'est maintenant une ancre';

  @override
  String get entityNeighbors => 'Voisins';

  @override
  String get neighborsEmpty => 'Aucun voisin pour l\'instant';

  @override
  String get newBoxTitle => 'Nouvelle boîte';

  @override
  String get newAnchorTitle => 'Nouvelle ancre';

  @override
  String get tagIsBox => 'C\'est une boîte';

  @override
  String get tagIsAnchor => 'C\'est une ancre';

  @override
  String get tagSkip => 'Passer';

  @override
  String get tagUnknownTitle => 'Étiquette inconnue';

  @override
  String get tagUnknownHint =>
      'Cette étiquette n\'est encore associée à rien. Choisissez comment traiter la nouvelle étiquette.';

  @override
  String get tagKindBoxSubtitle =>
      'Créer une nouvelle boîte ou la lier à une existante';

  @override
  String get tagKindAnchorSubtitle =>
      'Créer une nouvelle ancre ou la lier à une existante';

  @override
  String get deleteTitle => 'Supprimer ?';

  @override
  String deleteMessage(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get deleteConfirm => 'Supprimer';

  @override
  String get photoCaption => 'Légende de la photo';

  @override
  String get photoStorageSection => 'Photos';

  @override
  String get photoStorageDatabase => 'Dans la base de données';

  @override
  String get photoStorageFileSystem => 'Dans les fichiers';

  @override
  String get photoStorageNote =>
      'Le changement de mode convertit toutes les photos vers le nouveau stockage.';

  @override
  String get photoConversionTitle => 'Conversion des photos';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Conversion de la photo $done sur $total…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Converties : $converted sur $total. Erreurs : $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'Impossible d\'enregistrer le catalogue. Les photos converties ne sont pas encore écrites ; les fichiers sources ont été conservés.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity : $reason';
  }

  @override
  String get photoConversionErrorMissing => 'fichier introuvable';

  @override
  String get photoConversionErrorEncode =>
      'impossible de lire ou de compresser le fichier';

  @override
  String get photoConversionErrorWrite => 'impossible d\'écrire le fichier';

  @override
  String get photoConversionErrorOther => 'erreur de conversion';

  @override
  String get close => 'Fermer';

  @override
  String get photoSourceCamera => 'Appareil photo';

  @override
  String get photoSourceGallery => 'Galerie';

  @override
  String get photoAdd => 'Ajouter une photo';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Photos : $count',
      one: 'Photo : 1',
      zero: 'Photos : (aucune)',
    );
    return '$_temp0';
  }

  @override
  String get photoPickFailed => 'Impossible d\'ajouter la photo';

  @override
  String get catalogOfBox => 'Catalogue de la boîte';

  @override
  String get catalogOfAnchor => 'Catalogue de l\'ancre';

  @override
  String get tagsTitle => 'Étiquettes';

  @override
  String get tagsEmpty => 'Aucun type d\'étiquette pour l\'instant';

  @override
  String get addTagType => 'Nouveau type d\'étiquette';

  @override
  String get tagTypeColor => 'Couleur';

  @override
  String get addTag => 'Nouvelle étiquette';

  @override
  String get tagsSection => 'Étiquettes';

  @override
  String get editTags => 'Choisir les étiquettes';

  @override
  String get noTags => 'Aucune étiquette';

  @override
  String get deleteTagTypeTitle => 'Supprimer le type d\'étiquette ?';

  @override
  String get deleteTagTypeMessage =>
      'Ses étiquettes seront retirées de tous les objets.';

  @override
  String get deleteTagTitle => 'Supprimer l\'étiquette ?';

  @override
  String get deleteTagMessage =>
      'L\'étiquette sera retirée de tous les objets.';

  @override
  String get rename => 'Renommer';

  @override
  String get nameTaken => 'Ce nom existe déjà';

  @override
  String get itemFind => 'Trouver';

  @override
  String get pickBoxTitle => 'Choisir une boîte';

  @override
  String get pickAnchorTitle => 'Choisir une ancre';

  @override
  String get pickNeighborTitle => 'Choisir un voisin';

  @override
  String pickNeighborFor(String name) {
    return 'Voisin pour l’ancre « $name »';
  }

  @override
  String get pickBoxSearchHint => 'Rechercher une boîte par nom';

  @override
  String get pickAnchorSearchHint => 'Rechercher une ancre par nom';

  @override
  String get quickScanBoxTooltip => 'Scanner une étiquette de boîte';

  @override
  String get quickScanAnchorTooltip => 'Scanner une étiquette d\'ancre';

  @override
  String get quickScanNeedBox =>
      'Ce n\'est pas une boîte. Approchez une étiquette de boîte.';

  @override
  String get quickScanNeedAnchor =>
      'Ce n\'est pas une ancre. Approchez une étiquette d\'ancre.';

  @override
  String get searchFinish => 'Terminer la recherche';

  @override
  String get searchUnknownTag => 'étiquette inconnue';

  @override
  String get searchBingo => 'Bingo';

  @override
  String get searchHot => 'Chaud';

  @override
  String get searchWarm => 'Tiède';

  @override
  String get searchCold => 'Froid';

  @override
  String get searchMiss => 'Raté';

  @override
  String get nfcDisabled =>
      'Le NFC est désactivé. Activez-le dans les paramètres du téléphone.';

  @override
  String get nfcStatusUnavailable => 'Indisponible';

  @override
  String get nfcModeScanning => 'Scan';

  @override
  String get nfcModeBingo => 'Bingo';

  @override
  String get nfcModeNeighbors => 'Définition des voisins';

  @override
  String get nfcModeBinding => 'Association';

  @override
  String nfcTagValue(String uid) {
    return 'Étiquette : $uid';
  }

  @override
  String get nfcTagAbsent => 'Aucune étiquette définie';

  @override
  String get nfcTagInstall => 'Définir l\'étiquette';

  @override
  String get nfcTagInstallMode => 'Définition de l\'étiquette';

  @override
  String get nfcTagInstallPrompt => 'Approchez une étiquette du téléphone';

  @override
  String get nfcTagInstalled => 'Étiquette définie';

  @override
  String get nfcTagAlreadyInstalled => 'Étiquette déjà définie';

  @override
  String get nfcTagRemoved => 'Étiquette retirée';

  @override
  String get nfcTagMoveTitle => 'Déplacer l\'étiquette ?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'Cette étiquette est déjà associée à la boîte « $owner ». Déplacer l\'association vers cette boîte « $target » ?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'Cette étiquette est déjà associée à l\'ancre « $owner ». Déplacer l\'association vers cette ancre « $target » ?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'L\'étiquette actuelle « $uid » sera retirée.';
  }

  @override
  String get nfcTagMoveConfirm => 'Déplacer';

  @override
  String get nfcTagWrongTypeBox =>
      'Une étiquette d\'ancre ne peut pas être attribuée à une boîte.';

  @override
  String get nfcTagWrongTypeAnchor =>
      'Une étiquette de boîte ne peut pas être attribuée à une ancre.';

  @override
  String get pickTagTitle => 'Choisir une étiquette';

  @override
  String get nfcTagNone => 'Aucune étiquette';

  @override
  String get nfcTagPickerEmpty =>
      'Aucune étiquette enregistrée. Scannez une nouvelle étiquette pour la définir.';

  @override
  String get neighborsStart => 'Commencer la définition des voisins';

  @override
  String get neighborsFinish => 'Terminer la définition des voisins';

  @override
  String get neighborsAdd => 'Ajouter un voisin';

  @override
  String get neighborsCreateAnchor =>
      'Créer une ancre et l\'ajouter comme voisin';

  @override
  String get neighborsToggleStatus => 'Changer l\'état';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return 'ancre « $name » — confirmée ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return 'ancre « $name » — ajoutée +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return 'boîte « $box » → ancre « $anchor » — confirmée ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return 'boîte « $box » → ancre « $anchor » — ajoutée +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return 'boîte « $name » — sans ancre';
  }

  @override
  String get neighborsLogUnknown => 'étiquette inconnue — (sans objet)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return 'ancre « $name » — lecture d\'elle-même (sans objet)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return 'boîte « $box » → ancre « $anchor » — lecture d\'elle-même (sans objet)';
  }

  @override
  String get neighborsDeleteTitle => 'Retirer le voisin ?';

  @override
  String neighborsDeleteMessage(String name) {
    return 'Retirer « $name » des voisins ?';
  }

  @override
  String get neighborsDeleteConfirm => 'Retirer';

  @override
  String get backupSection => 'Sauvegarde';

  @override
  String get backupExportTitle => 'Exporter les données';

  @override
  String get backupExportProgressTitle => 'Export des données…';

  @override
  String get backupExportResultTitle => 'Résultats de l\'export';

  @override
  String get backupExportSubtitle =>
      'Enregistrer les données et les photos dans une archive';

  @override
  String get backupImportTitle => 'Importer des données';

  @override
  String get backupImportSubtitle =>
      'Remplacer les données actuelles à partir d\'un fichier .asl';

  @override
  String get backupExportPreparing => 'Préparation de l\'archive…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Photos : $done sur $total';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Archive prête. Ancres : $anchors, boîtes : $boxes, objets : $items, photos : $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'Fichier : $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Emplacement : $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Photos qui n\'ont pas pu être incluses : $count';
  }

  @override
  String get backupImportConfirmTitle => 'Remplacer les données ?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Données actuelles : ancres $anchors, boîtes $boxes, objets $items, photos $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Archive : ancres $anchors, boîtes $boxes, objets $items, photos $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Remplacer';

  @override
  String backupImportProgress(int done, int total) {
    return 'Import de la photo $done sur $total…';
  }

  @override
  String get backupImportProcessing => 'Import des données…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Données importées. Ancres : $anchors, boîtes : $boxes, objets : $items, photos : $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Références corrigées : $count';
  }

  @override
  String get backupExportFailedTitle => 'Échec de l\'export';

  @override
  String get backupExportCancelledTitle => 'Export annulé';

  @override
  String get backupImportFailedTitle => 'Échec de l\'import';

  @override
  String get backupErrorDamaged =>
      'Ce fichier n\'est pas un fichier de sauvegarde valide ou il est endommagé.';

  @override
  String get backupErrorUnsupported =>
      'Version du format de sauvegarde non prise en charge.';

  @override
  String get backupErrorInvalid =>
      'Le fichier de sauvegarde ne contient pas de données valides.';

  @override
  String get backupErrorWrongExtension =>
      'Sélectionnez un fichier de sauvegarde avec l\'extension .asl.';

  @override
  String get backupErrorPhotoMissing =>
      'Le fichier de sauvegarde ne contient pas certaines photos listées dans ses données.';

  @override
  String get backupErrorPhotoEncode =>
      'Impossible de préparer une photo pour le mode de stockage actuel.';

  @override
  String get backupErrorRead => 'Impossible de lire le fichier de sauvegarde.';

  @override
  String get backupErrorWrite => 'Impossible d\'écrire les données.';

  @override
  String get backupErrorSaveCancelled =>
      'L\'enregistrement a été annulé. Le fichier n\'a pas été enregistré.';

  @override
  String get backupErrorSaveFailed =>
      'Impossible d\'enregistrer le fichier de sauvegarde.';

  @override
  String get backupLocationInternal => 'Stockage interne';

  @override
  String get backupLocationSdCard => 'Carte SD';

  @override
  String get backupLocationDownloads => 'Téléchargements';

  @override
  String get backupLocationChosen => 'Emplacement choisi';

  @override
  String get backupErrorUnknown => 'Erreur inattendue.';

  @override
  String get saveFailed =>
      'Impossible d\'enregistrer les modifications. Vérifiez l\'espace libre et réessayez.';

  @override
  String get retry => 'Réessayer';

  @override
  String get backupFolderTitle => 'Dossier de sauvegarde';

  @override
  String get backupFolderNotChosen => 'Non sélectionné';

  @override
  String get backupFolderChange => 'Modifier';

  @override
  String get backupFolderChangeMenu => 'Modifier le dossier…';

  @override
  String get backupFolderChooseTitle => 'Dossier de sauvegarde';

  @override
  String get backupFolderChoosePrompt =>
      'Choisissez un dossier pour les sauvegardes.';

  @override
  String get backupFolderChooseAction => 'Choisir un dossier';

  @override
  String get backupExportSaveAs => 'Enregistrer sous…';

  @override
  String backupLastExport(String date, String file) {
    return 'Dernier export : $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'Le dossier de sauvegarde est indisponible. Choisissez un autre dossier.';

  @override
  String get backupErrorFolderRead =>
      'Impossible de lire le dossier de sauvegarde.';

  @override
  String get backupImportPickerTitle => 'Choisir un fichier de sauvegarde';

  @override
  String get backupImportFolderOther => 'Un autre dossier…';

  @override
  String get backupImportChooseFolder => 'Choisir un dossier…';

  @override
  String get backupImportFolderPrompt =>
      'Choisissez le dossier qui contient les fichiers .asl.';

  @override
  String get backupImportEmptyFolder =>
      'Ce dossier ne contient aucun fichier .asl.';

  @override
  String get backupImportInspecting => 'Vérification de l\'archive…';

  @override
  String get backupImportChoosingFolder => 'Choix du dossier…';

  @override
  String backupFileSize(String value, String unit) {
    return '$value $unit';
  }

  @override
  String get backupSizeBytes => 'o';

  @override
  String get backupSizeKb => 'Ko';

  @override
  String get backupSizeMb => 'Mo';

  @override
  String get backupSizeGb => 'Go';

  @override
  String get backupClearTitle => 'Effacer le catalogue';

  @override
  String get backupClearSubtitle =>
      'Supprimer toutes les entités, étiquettes et photos de la base de données';

  @override
  String get backupClearEmptySubtitle => 'Le catalogue est déjà vide';

  @override
  String get backupClearConfirmTitle => 'Effacer le catalogue ?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'Toutes les données seront supprimées : ancres — $anchors, boîtes — $boxes, objets — $items, étiquettes — $tags, photos dans la base de données — $photos.\n\nLes fichiers de photos sur le disque seront conservés.\nCette action est irréversible.';
  }

  @override
  String get backupClearConfirmAction => 'Effacer';

  @override
  String get backupClearDone => 'Catalogue effacé';

  @override
  String get backupClearFailed => 'Impossible d\'effacer le catalogue.';

  @override
  String get backupFolderDefaultSuffix => ' (par défaut)';

  @override
  String get backupLastExportTitle => 'Dernier export';

  @override
  String get backupLastExportNone =>
      'Aucune sauvegarde pour l\'instant. Créez la première.';

  @override
  String get backupDetails => 'Détails';

  @override
  String get backupShare => 'Partager';

  @override
  String get backupDone => 'Terminé';

  @override
  String get backupBack => 'Retour';

  @override
  String get backupContinue => 'Continuer';

  @override
  String get backupOr => 'ou';

  @override
  String get backupEmptyExportTitle => 'Le catalogue est vide';

  @override
  String get backupEmptyExportBody =>
      'La sauvegarde sera vide : il n\'y a aucune donnée à enregistrer.';

  @override
  String backupExportToFolder(String folder) {
    return 'Vers le dossier $folder';
  }

  @override
  String get backupFolderReset => 'Réinitialiser';

  @override
  String get backupFolderResetDone => 'Dossier par défaut sélectionné';

  @override
  String get backupResultsDone => 'Export terminé';

  @override
  String get backupFileField => 'Fichier';

  @override
  String get backupLocationField => 'Emplacement';

  @override
  String get backupSizeField => 'Taille';

  @override
  String get backupVersionField => 'Version';

  @override
  String get backupWhatsIncluded => 'Contenu du fichier';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, format $format';
  }

  @override
  String get backupPrivacyNote =>
      'Le fichier .asl n\'est pas chiffré : d\'autres applications peuvent le lire.';

  @override
  String get backupJournalTitle => 'Journal des exports';

  @override
  String get backupJournalOpen => 'Journal complet';

  @override
  String get backupJournalEmpty => 'Le journal est vide';

  @override
  String backupArchiveCreated(String date) {
    return 'Sauvegarde du $date';
  }

  @override
  String get backupFileFound => 'Fichier trouvé';

  @override
  String get backupTimeJustNow => 'à l\'instant';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count minutes',
      one: 'il y a 1 minute',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count heures',
      one: 'il y a 1 heure',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      one: 'il y a 1 jour',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ancres',
      one: 'ancre',
    );
    return '$_temp0';
  }

  @override
  String backupBoxesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'boîtes',
      one: 'boîte',
    );
    return '$_temp0';
  }

  @override
  String backupItemsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'objets',
      one: 'objet',
    );
    return '$_temp0';
  }

  @override
  String backupPhotosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$_temp0';
  }

  @override
  String backupTagsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'étiquettes',
      one: 'étiquette',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'étiquettes NFC',
      one: 'étiquette NFC',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Ancres';

  @override
  String get backupCategoryBoxes => 'Boîtes';

  @override
  String get backupCategoryItems => 'Objets';

  @override
  String get backupCategoryPhotos => 'Photos';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modifiés depuis : $signed objets',
      one: 'Modifié depuis : $signed objet',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photos n\'ont pas été incluses : les fichiers sont indisponibles',
      one: '1 photo n\'a pas été incluse : les fichiers sont indisponibles',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'L\'archive ne contient pas le fichier marqueur de sauvegarde.';

  @override
  String get backupErrorFileMissing =>
      'Le fichier est introuvable : il a peut-être été déplacé ou supprimé.';

  @override
  String get backupFolderFallbackNotice =>
      'Le dossier sélectionné est indisponible. La copie a été enregistrée dans Documents/antresol.';

  @override
  String get backupImportSourcePrompt =>
      'D\'où doivent venir les données ? Le catalogue actuel sera remplacé.';

  @override
  String get backupImportFromThisFile => 'Importer depuis ce fichier';

  @override
  String get backupImportOtherFile => 'Choisir un autre fichier…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Ouvre le dossier Documents/antresol';

  @override
  String get backupRecentCopies => 'Copies récentes';

  @override
  String get backupImportConfirmPageTitle => 'Confirmation de l\'import';

  @override
  String get backupImportTableNow => 'Maintenant';

  @override
  String get backupImportTableFile => 'Dans le fichier';

  @override
  String get backupImportReplaceWarning =>
      'Les données actuelles seront entièrement remplacées. L\'import est irréversible.';

  @override
  String get backupImportSafety => 'Enregistrer d\'abord les données actuelles';

  @override
  String get backupImportSafetySubtitle =>
      'Enregistrer le catalogue actuel dans une nouvelle sauvegarde avant l\'import';

  @override
  String get backupImportStart => 'Importer';

  @override
  String get backupImportSafetyFailed =>
      'Impossible d\'enregistrer les données actuelles. Import annulé.';

  @override
  String get backupImportSafetyProgress =>
      'Enregistrement des données actuelles…';

  @override
  String get backupToCatalog => 'Vers le catalogue';

  @override
  String contentsBoxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boîtes',
      one: '$count boîte',
    );
    return '$_temp0';
  }

  @override
  String contentsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objets',
      one: '$count objet',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'Cette boîte ne contient encore aucun objet';

  @override
  String get contentsEmptyAnchor =>
      'Cette ancre ne contient encore aucun objet';

  @override
  String get contentsEmptyFilter =>
      'Aucun objet ne correspond aux étiquettes sélectionnées';

  @override
  String get hapticsDiagnosticsTitle => 'Diagnostic des vibrations';

  @override
  String get hapticsDiagnosticsNote =>
      'Motifs de vibration bruts sans NFC ni logique de recherche';

  @override
  String get hapticsExplicitAmplitude => 'Amplitude explicite 255';

  @override
  String get hapticsUsage => 'Utilisation d’AudioAttributes';

  @override
  String get hapticsUsageDefault => 'Par défaut';

  @override
  String get hapticsUsageAlarm => 'Alarme';

  @override
  String get hapticsUsageNotification => 'Notification';

  @override
  String get hapticsUsageAccessibility => 'Accessibilité';

  @override
  String get hapticsCancelBefore => 'Annuler la vibration avant la lecture';

  @override
  String get hapticsPatternTick => '30 ms';

  @override
  String get hapticsPatternLong => '1000 ms';

  @override
  String get hapticsPatternDouble => '2 × 200 ms, pause 400 ms';

  @override
  String get hapticsPatternTriple => '3 × 200 ms, pause 200 ms';

  @override
  String get hapticsStop => 'Arrêter';

  @override
  String get hapticsNoVibrator => 'Cet appareil n’a pas de vibreur';

  @override
  String get hapticsLoadError => 'Impossible de lire les capacités du vibreur';

  @override
  String get hapticsPlayError => 'Impossible de démarrer la vibration';

  @override
  String get homeAction => 'Retour à l’écran principal';
}
