// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Entresol';

  @override
  String get addItem => 'Añadir objeto';

  @override
  String get addBox => 'Añadir caja';

  @override
  String get addAnchor => 'Añadir ancla';

  @override
  String get save => 'Guardar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get nameLabel => 'Nombre';

  @override
  String get choose => 'Elegir';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get languageSection => 'Idioma';

  @override
  String get languageSystem => 'Idioma del sistema';

  @override
  String get themeSection => 'Apariencia';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get scanSection => 'Escaneo';

  @override
  String get scanFeedbackTitle => 'Respuesta al escaneo';

  @override
  String get scanFeedbackNote =>
      'Una vibración breve confirma la lectura de la etiqueta. Las indicaciones visuales se mantienen.';

  @override
  String get scanRepeat => 'repetición';

  @override
  String get aboutSection => 'Acerca de';

  @override
  String get whatsNewTitle => 'Novedades';

  @override
  String get whatsNewLoadError => 'No se pudo cargar el historial de cambios';

  @override
  String get privacyPolicyTitle => 'Política de privacidad';

  @override
  String get privacyPolicyLoadError =>
      'No se pudo cargar la política de privacidad';

  @override
  String versionLabel(String version) {
    return 'Versión $version';
  }

  @override
  String get catalogSearchHint => 'Buscar en el catálogo';

  @override
  String get catalogWithoutAnchor => 'Sin ancla';

  @override
  String get catalogWithoutBox => 'Sin caja';

  @override
  String get catalogEmpty => 'El catálogo está vacío';

  @override
  String get catalogEmptyHint => 'Añadir un objeto — aparecerá aquí.';

  @override
  String get catalogEmptyHintBox => 'Añadir una caja — aparecerá aquí.';

  @override
  String get catalogEmptyHintAnchor => 'Añadir un ancla — aparecerá aquí.';

  @override
  String get catalogNoResults => 'No se encontró nada';

  @override
  String get catalogTitle => 'Catálogo';

  @override
  String get itemNewTitle => 'Nuevo objeto';

  @override
  String get itemDescriptionLabel => 'Descripción';

  @override
  String get itemNoBox => 'Objeto sin caja';

  @override
  String get itemBoxField => 'Caja';

  @override
  String get itemAnchorField => 'Ancla';

  @override
  String get entityAddDescription => 'añadir descripción';

  @override
  String get entityKindItem => 'Objeto';

  @override
  String get entityKindBox => 'Caja';

  @override
  String get entityKindAnchor => 'Ancla';

  @override
  String get entityDeleteItem => 'Eliminar objeto';

  @override
  String get entityDeleteBox => 'Eliminar caja';

  @override
  String get entityDeleteAnchor => 'Eliminar ancla';

  @override
  String get entityNoPhoto => 'Sin foto';

  @override
  String get photoMakeDefault => 'Hacer principal';

  @override
  String get photoReplace => 'Reemplazar';

  @override
  String get photoComingSoon => 'La edición de fotos llegará más adelante';

  @override
  String get photoDelete => 'Eliminar foto';

  @override
  String get photoDeleteTitle => '¿Eliminar foto?';

  @override
  String get photoDeleteMessage => 'La foto se eliminará.';

  @override
  String get entityOpenCard => 'Abrir ficha';

  @override
  String get entityOpenCatalog => 'Abrir catálogo';

  @override
  String get entityDeleted => 'Eliminado';

  @override
  String get quickScanBound => 'Vinculación cambiada';

  @override
  String get undo => 'Deshacer';

  @override
  String get entityNoAnchor => 'Sin ancla';

  @override
  String anchorNeighbors(int count) {
    return 'Vecinos: $count';
  }

  @override
  String get entityToBox => 'Convertir en caja';

  @override
  String get entityToBoxTitle => '¿Convertir en caja?';

  @override
  String get entityToBoxMessage =>
      'El ancla dejará de ser un ancla: se eliminarán las fotos, los vecinos perderán el vínculo, las cajas se quedarán sin ancla y los objetos del ancla perderán su vinculación.';

  @override
  String get entityToBoxDone => 'Ahora es una caja';

  @override
  String get entityToAnchor => 'Convertir en ancla';

  @override
  String get entityToAnchorTitle => '¿Convertir en ancla?';

  @override
  String get entityToAnchorMessage =>
      'La caja dejará de ser una caja: se eliminarán las fotos, no tendrá vecinos y sus objetos perderán su vinculación.';

  @override
  String get entityToAnchorDone => 'Ahora es un ancla';

  @override
  String get entityNeighbors => 'Vecinos';

  @override
  String get neighborsEmpty => 'Aún no hay vecinos';

  @override
  String get newBoxTitle => 'Nueva caja';

  @override
  String get newAnchorTitle => 'Nuevo ancla';

  @override
  String get tagIsBox => 'Esto es una caja';

  @override
  String get tagIsAnchor => 'Esto es un ancla';

  @override
  String get tagSkip => 'Omitir';

  @override
  String get tagUnknownTitle => 'Etiqueta desconocida';

  @override
  String get tagUnknownHint =>
      'Esta etiqueta aún no está asociada a nada. Elige cómo tratar la nueva etiqueta.';

  @override
  String get tagKindBoxSubtitle =>
      'Crear una caja nueva o vincularla a una existente';

  @override
  String get tagKindAnchorSubtitle =>
      'Crear un ancla nueva o vincularla a una existente';

  @override
  String get deleteTitle => '¿Eliminar?';

  @override
  String deleteMessage(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get deleteConfirm => 'Eliminar';

  @override
  String get photoCaption => 'Pie de foto';

  @override
  String get photoStorageSection => 'Fotos';

  @override
  String get photoStorageDatabase => 'En la base de datos';

  @override
  String get photoStorageFileSystem => 'En archivos';

  @override
  String get photoStorageNote =>
      'Al cambiar el modo, todas las fotos se convierten al nuevo almacenamiento.';

  @override
  String get photoConversionTitle => 'Conversión de fotos';

  @override
  String photoConversionProgress(int done, int total) {
    return 'Convirtiendo foto $done de $total…';
  }

  @override
  String photoConversionSummary(int converted, int total, int failed) {
    return 'Convertidas: $converted de $total. Errores: $failed.';
  }

  @override
  String get photoConversionSaveError =>
      'No se pudo guardar el catálogo. Las fotos convertidas aún no se han escrito; se conservaron los archivos de origen.';

  @override
  String photoConversionErrorItem(String entity, String reason) {
    return '$entity: $reason';
  }

  @override
  String get photoConversionErrorMissing => 'archivo no encontrado';

  @override
  String get photoConversionErrorEncode =>
      'no se pudo leer o comprimir el archivo';

  @override
  String get photoConversionErrorWrite => 'no se pudo escribir el archivo';

  @override
  String get photoConversionErrorOther => 'error de conversión';

  @override
  String get close => 'Cerrar';

  @override
  String get photoSourceCamera => 'Cámara';

  @override
  String get photoSourceGallery => 'Galería';

  @override
  String get photoAdd => 'Añadir foto';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos: $count',
      one: 'Foto: 1',
      zero: 'Fotos: (ninguna)',
    );
    return '$_temp0';
  }

  @override
  String get photoPickFailed => 'No se pudo añadir la foto';

  @override
  String get catalogOfBox => 'Catálogo de la caja';

  @override
  String get catalogOfAnchor => 'Catálogo del ancla';

  @override
  String get tagsTitle => 'Etiquetas';

  @override
  String get tagsEmpty => 'Aún no hay tipos de etiqueta';

  @override
  String get addTagType => 'Nuevo tipo de etiqueta';

  @override
  String get tagTypeColor => 'Color';

  @override
  String get addTag => 'Nueva etiqueta';

  @override
  String get tagsSection => 'Etiquetas';

  @override
  String get editTags => 'Elegir etiquetas';

  @override
  String get noTags => 'Sin etiquetas';

  @override
  String get deleteTagTypeTitle => '¿Eliminar tipo de etiqueta?';

  @override
  String get deleteTagTypeMessage =>
      'Sus etiquetas se quitarán de todos los objetos.';

  @override
  String get deleteTagTitle => '¿Eliminar etiqueta?';

  @override
  String get deleteTagMessage => 'La etiqueta se quitará de todos los objetos.';

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get nameTaken => 'Este nombre ya existe';

  @override
  String get itemFind => 'Buscar';

  @override
  String get pickBoxTitle => 'Elegir caja';

  @override
  String get pickAnchorTitle => 'Elegir ancla';

  @override
  String get pickNeighborTitle => 'Elegir vecino';

  @override
  String pickNeighborFor(String name) {
    return 'Vecino para el ancla «$name»';
  }

  @override
  String get pickBoxSearchHint => 'Buscar cajas por nombre';

  @override
  String get pickAnchorSearchHint => 'Buscar anclas por nombre';

  @override
  String get quickScanBoxTooltip => 'Escanear la etiqueta de una caja';

  @override
  String get quickScanAnchorTooltip => 'Escanear la etiqueta de un ancla';

  @override
  String get quickScanNeedBox =>
      'Esto no es una caja. Acercar la etiqueta de una caja.';

  @override
  String get quickScanNeedAnchor =>
      'Esto no es un ancla. Acercar la etiqueta de un ancla.';

  @override
  String get searchFinish => 'Finalizar búsqueda';

  @override
  String get searchUnknownTag => 'etiqueta desconocida';

  @override
  String get searchBingo => 'Bingo';

  @override
  String get searchHot => 'Caliente';

  @override
  String get searchWarm => 'Tibio';

  @override
  String get searchCold => 'Frío';

  @override
  String get searchMiss => 'Fallo';

  @override
  String get nfcDisabled =>
      'El NFC está desactivado. Activar en los ajustes del teléfono.';

  @override
  String get nfcStatusUnavailable => 'No disponible';

  @override
  String get nfcModeScanning => 'Escaneo';

  @override
  String get nfcModeBingo => 'Bingo';

  @override
  String get nfcModeNeighbors => 'Definición de vecinos';

  @override
  String get nfcModeBinding => 'Vinculación';

  @override
  String nfcTagValue(String uid) {
    return 'Etiqueta: $uid';
  }

  @override
  String get nfcTagAbsent => 'Sin etiqueta';

  @override
  String get nfcTagInstall => 'Asignar etiqueta';

  @override
  String get nfcTagInstallMode => 'Asignando etiqueta';

  @override
  String get nfcTagInstallPrompt => 'Acercar una etiqueta al teléfono';

  @override
  String get nfcTagInstalled => 'Etiqueta asignada';

  @override
  String get nfcTagAlreadyInstalled => 'La etiqueta ya está asignada';

  @override
  String get nfcTagRemoved => 'Etiqueta retirada';

  @override
  String get nfcTagMoveTitle => '¿Mover etiqueta?';

  @override
  String nfcTagMoveFromBox(String owner, String target) {
    return 'Esta etiqueta ya está vinculada a la caja «$owner». ¿Mover la vinculación a esta caja «$target»?';
  }

  @override
  String nfcTagMoveFromAnchor(String owner, String target) {
    return 'Esta etiqueta ya está vinculada al ancla «$owner». ¿Mover la vinculación a este ancla «$target»?';
  }

  @override
  String nfcTagMoveRemovesCurrent(String uid) {
    return 'La etiqueta actual «$uid» se retirará.';
  }

  @override
  String get nfcTagMoveConfirm => 'Mover';

  @override
  String get nfcTagWrongTypeBox =>
      'A una caja no se le puede asignar una etiqueta de ancla.';

  @override
  String get nfcTagWrongTypeAnchor =>
      'A un ancla no se le puede asignar una etiqueta de caja.';

  @override
  String get pickTagTitle => 'Elegir etiqueta';

  @override
  String get nfcTagNone => 'Sin etiqueta';

  @override
  String get nfcTagPickerEmpty =>
      'No hay etiquetas guardadas. Asignar una nueva escaneándola.';

  @override
  String get neighborsStart => 'Empezar a definir vecinos';

  @override
  String get neighborsFinish => 'Terminar de definir vecinos';

  @override
  String get neighborsAdd => 'Añadir vecino';

  @override
  String get neighborsCreateAnchor => 'Crear un ancla y añadirla como vecina';

  @override
  String get neighborsToggleStatus => 'Cambiar marca';

  @override
  String neighborsLogAnchorConfirmed(String name) {
    return 'ancla «$name» — confirmada ✓';
  }

  @override
  String neighborsLogAnchorAdded(String name) {
    return 'ancla «$name» — añadida +';
  }

  @override
  String neighborsLogBoxConfirmed(String box, String anchor) {
    return 'caja «$box» → ancla «$anchor» — confirmada ✓';
  }

  @override
  String neighborsLogBoxAdded(String box, String anchor) {
    return 'caja «$box» → ancla «$anchor» — añadida +';
  }

  @override
  String neighborsLogBoxWithoutAnchor(String name) {
    return 'caja «$name» — sin ancla';
  }

  @override
  String get neighborsLogUnknown => 'etiqueta desconocida — (no aplicable)';

  @override
  String neighborsLogSelfAnchor(String name) {
    return 'ancla «$name» — lectura de sí misma (no aplicable)';
  }

  @override
  String neighborsLogSelfBox(String box, String anchor) {
    return 'caja «$box» → ancla «$anchor» — lectura de sí misma (no aplicable)';
  }

  @override
  String get neighborsDeleteTitle => '¿Eliminar vecino?';

  @override
  String neighborsDeleteMessage(String name) {
    return '¿Quitar «$name» de los vecinos?';
  }

  @override
  String get neighborsDeleteConfirm => 'Quitar';

  @override
  String get backupSection => 'Copia de seguridad';

  @override
  String get backupExportTitle => 'Exportar datos';

  @override
  String get backupExportProgressTitle => 'Exportando datos…';

  @override
  String get backupExportResultTitle => 'Resultados de la exportación';

  @override
  String get backupExportSubtitle => 'Guardar datos y fotos en un archivo';

  @override
  String get backupImportTitle => 'Importar datos';

  @override
  String get backupImportSubtitle =>
      'Reemplazar los datos actuales desde un archivo .asl';

  @override
  String get backupExportPreparing => 'Preparando archivo…';

  @override
  String backupExportProgress(int done, int total) {
    return 'Fotos: $done de $total';
  }

  @override
  String backupExportSummary(int anchors, int boxes, int items, int photos) {
    return 'Archivo listo. Anclas: $anchors, cajas: $boxes, objetos: $items, fotos: $photos.';
  }

  @override
  String backupExportFile(String name) {
    return 'Archivo: $name';
  }

  @override
  String backupExportLocation(String location) {
    return 'Ubicación: $location';
  }

  @override
  String backupExportSkipped(int count) {
    return 'Fotos que no se pudieron incluir: $count';
  }

  @override
  String get backupImportConfirmTitle => '¿Reemplazar los datos?';

  @override
  String backupImportConfirmCurrent(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Datos actuales: anclas $anchors, cajas $boxes, objetos $items, fotos $photos.';
  }

  @override
  String backupImportConfirmIncoming(
    int anchors,
    int boxes,
    int items,
    int photos,
  ) {
    return 'Archivo: anclas $anchors, cajas $boxes, objetos $items, fotos $photos.';
  }

  @override
  String get backupImportConfirmReplace => 'Reemplazar';

  @override
  String backupImportProgress(int done, int total) {
    return 'Importando foto $done de $total…';
  }

  @override
  String get backupImportProcessing => 'Importando datos…';

  @override
  String backupImportSummary(int anchors, int boxes, int items, int photos) {
    return 'Datos importados. Anclas: $anchors, cajas: $boxes, objetos: $items, fotos: $photos.';
  }

  @override
  String backupImportRepairs(int count) {
    return 'Referencias corregidas: $count';
  }

  @override
  String get backupExportFailedTitle => 'Error al exportar';

  @override
  String get backupExportCancelledTitle => 'Exportación cancelada';

  @override
  String get backupImportFailedTitle => 'Error al importar';

  @override
  String get backupErrorDamaged =>
      'El archivo no es una copia de seguridad válida o está dañado.';

  @override
  String get backupErrorUnsupported =>
      'Versión de formato de copia de seguridad no compatible.';

  @override
  String get backupErrorInvalid =>
      'El archivo de copia de seguridad no contiene datos válidos.';

  @override
  String get backupErrorWrongExtension =>
      'Seleccionar un archivo de copia de seguridad con la extensión .asl.';

  @override
  String get backupErrorPhotoMissing =>
      'Al archivo de copia de seguridad le faltan fotos que figuran en sus datos.';

  @override
  String get backupErrorPhotoEncode =>
      'No se pudo preparar una foto para el modo de almacenamiento actual.';

  @override
  String get backupErrorRead =>
      'No se pudo leer el archivo de copia de seguridad.';

  @override
  String get backupErrorWrite => 'No se pudieron escribir los datos.';

  @override
  String get backupErrorSaveCancelled =>
      'Se canceló el guardado. El archivo no se guardó.';

  @override
  String get backupErrorSaveFailed =>
      'No se pudo guardar el archivo de copia de seguridad.';

  @override
  String get backupLocationInternal => 'Almacenamiento interno';

  @override
  String get backupLocationSdCard => 'Tarjeta SD';

  @override
  String get backupLocationDownloads => 'Descargas';

  @override
  String get backupLocationChosen => 'Ubicación elegida';

  @override
  String get backupErrorUnknown => 'Error inesperado.';

  @override
  String get saveFailed =>
      'No se pudieron guardar los cambios. Comprobar el espacio libre y volver a intentarlo.';

  @override
  String get retry => 'Reintentar';

  @override
  String get backupFolderTitle => 'Carpeta de copias';

  @override
  String get backupFolderNotChosen => 'No seleccionada';

  @override
  String get backupFolderChange => 'Cambiar';

  @override
  String get backupFolderChangeMenu => 'Cambiar carpeta…';

  @override
  String get backupFolderChooseTitle => 'Carpeta de copias de seguridad';

  @override
  String get backupFolderChoosePrompt =>
      'Elegir una carpeta para las copias de seguridad.';

  @override
  String get backupFolderChooseAction => 'Elegir carpeta';

  @override
  String get backupExportSaveAs => 'Guardar como…';

  @override
  String backupLastExport(String date, String file) {
    return 'Última exportación: $date · $file';
  }

  @override
  String get backupErrorFolderUnavailable =>
      'La carpeta de copias de seguridad no está disponible. Elegir otra carpeta.';

  @override
  String get backupErrorFolderRead =>
      'No se pudo leer la carpeta de copias de seguridad.';

  @override
  String get backupImportPickerTitle => 'Elegir archivo de copia de seguridad';

  @override
  String get backupImportFolderOther => 'Otra carpeta…';

  @override
  String get backupImportChooseFolder => 'Elegir carpeta…';

  @override
  String get backupImportFolderPrompt =>
      'Elegir la carpeta que contiene archivos .asl.';

  @override
  String get backupImportEmptyFolder => 'No hay archivos .asl en esta carpeta.';

  @override
  String get backupImportInspecting => 'Comprobando el archivo…';

  @override
  String get backupImportChoosingFolder => 'Eligiendo carpeta…';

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
  String get backupClearTitle => 'Vaciar catálogo';

  @override
  String get backupClearSubtitle =>
      'Eliminar todas las entidades, etiquetas y fotos de la base de datos';

  @override
  String get backupClearEmptySubtitle => 'El catálogo ya está vacío';

  @override
  String get backupClearConfirmTitle => '¿Vaciar el catálogo?';

  @override
  String backupClearConfirmBody(
    int anchors,
    int boxes,
    int items,
    int tags,
    int photos,
  ) {
    return 'Se eliminarán todos los datos: anclas — $anchors, cajas — $boxes, objetos — $items, etiquetas — $tags, fotos en la base de datos — $photos.\n\nLos archivos de fotos en disco se conservarán.\nEsta acción no se puede deshacer.';
  }

  @override
  String get backupClearConfirmAction => 'Vaciar';

  @override
  String get backupClearDone => 'Catálogo vaciado';

  @override
  String get backupClearFailed => 'No se pudo vaciar el catálogo.';

  @override
  String get backupFolderDefaultSuffix => ' (predeterminada)';

  @override
  String get backupLastExportTitle => 'Última exportación';

  @override
  String get backupLastExportNone => 'Aún no hay copias. Crear la primera.';

  @override
  String get backupDetails => 'Detalles';

  @override
  String get backupShare => 'Compartir';

  @override
  String get backupDone => 'Listo';

  @override
  String get backupBack => 'Atrás';

  @override
  String get backupContinue => 'Continuar';

  @override
  String get backupOr => 'o';

  @override
  String get backupEmptyExportTitle => 'El catálogo está vacío';

  @override
  String get backupEmptyExportBody =>
      'La copia estará vacía: no hay datos que guardar.';

  @override
  String backupExportToFolder(String folder) {
    return 'A la carpeta $folder';
  }

  @override
  String get backupFolderReset => 'Restablecer';

  @override
  String get backupFolderResetDone => 'Carpeta predeterminada seleccionada';

  @override
  String get backupResultsDone => 'Exportación completada';

  @override
  String get backupFileField => 'Archivo';

  @override
  String get backupLocationField => 'Ubicación';

  @override
  String get backupSizeField => 'Tamaño';

  @override
  String get backupVersionField => 'Versión';

  @override
  String get backupWhatsIncluded => 'Qué incluye el archivo';

  @override
  String backupVersionValue(String appName, String version, int format) {
    return '$appName $version, formato $format';
  }

  @override
  String get backupPrivacyNote =>
      'El archivo .asl no está cifrado: otras aplicaciones pueden leerlo.';

  @override
  String get backupJournalTitle => 'Registro de exportaciones';

  @override
  String get backupJournalOpen => 'Registro completo';

  @override
  String get backupJournalEmpty => 'El registro está vacío';

  @override
  String backupArchiveCreated(String date) {
    return 'Copia del $date';
  }

  @override
  String get backupFileFound => 'Archivo encontrado';

  @override
  String get backupTimeJustNow => 'ahora mismo';

  @override
  String backupTimeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count minutos',
      one: 'hace 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String backupTimeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count horas',
      one: 'hace 1 hora',
    );
    return '$_temp0';
  }

  @override
  String backupTimeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String backupAnchorsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'anclas',
      one: 'ancla',
    );
    return '$_temp0';
  }

  @override
  String backupBoxesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cajas',
      one: 'caja',
    );
    return '$_temp0';
  }

  @override
  String backupItemsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'objetos',
      one: 'objeto',
    );
    return '$_temp0';
  }

  @override
  String backupPhotosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fotos',
      one: 'foto',
    );
    return '$_temp0';
  }

  @override
  String backupTagsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'etiquetas',
      one: 'etiqueta',
    );
    return '$_temp0';
  }

  @override
  String backupNfcLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'etiquetas NFC',
      one: 'etiqueta NFC',
    );
    return '$_temp0';
  }

  @override
  String get backupCategoryAnchors => 'Anclas';

  @override
  String get backupCategoryBoxes => 'Cajas';

  @override
  String get backupCategoryItems => 'Objetos';

  @override
  String get backupCategoryPhotos => 'Fotos';

  @override
  String backupStaleSinceChanged(int count, String signed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cambiados desde entonces: $signed objetos',
      one: 'Cambiado desde entonces: $signed objeto',
    );
    return '$_temp0';
  }

  @override
  String backupSkippedPhotosWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se incluyeron $count fotos: los archivos no están disponibles',
      one: 'No se incluyó 1 foto: los archivos no están disponibles',
    );
    return '$_temp0';
  }

  @override
  String get backupErrorMarkerMissing =>
      'El archivo no contiene el marcador de la copia de seguridad.';

  @override
  String get backupErrorFileMissing =>
      'No se encontró el archivo: puede que se haya movido o eliminado.';

  @override
  String get backupFolderFallbackNotice =>
      'La carpeta seleccionada no está disponible. La copia se guardó en Documents/antresol.';

  @override
  String get backupImportSourcePrompt =>
      '¿De dónde deberían venir los datos? El catálogo actual se reemplazará.';

  @override
  String get backupImportFromThisFile => 'Importar desde este archivo';

  @override
  String get backupImportOtherFile => 'Elegir otro archivo…';

  @override
  String get backupImportOtherFileSubtitle =>
      'Abre la carpeta Documents/antresol';

  @override
  String get backupRecentCopies => 'Copias recientes';

  @override
  String get backupImportConfirmPageTitle => 'Confirmación de importación';

  @override
  String get backupImportTableNow => 'Ahora';

  @override
  String get backupImportTableFile => 'En el archivo';

  @override
  String get backupImportReplaceWarning =>
      'Los datos actuales se reemplazarán por completo. La importación no se puede deshacer.';

  @override
  String get backupImportSafety => 'Guardar primero los datos actuales';

  @override
  String get backupImportSafetySubtitle =>
      'Guardar el catálogo actual en una nueva copia antes de importar';

  @override
  String get backupImportStart => 'Importar';

  @override
  String get backupImportSafetyFailed =>
      'No se pudieron guardar los datos actuales. Importación cancelada.';

  @override
  String get backupImportSafetyProgress => 'Guardando los datos actuales…';

  @override
  String get backupToCatalog => 'Al catálogo';

  @override
  String contentsBoxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cajas',
      one: '$count caja',
    );
    return '$_temp0';
  }

  @override
  String contentsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objetos',
      one: '$count objeto',
    );
    return '$_temp0';
  }

  @override
  String get contentsEmptyBox => 'Aún no hay objetos en esta caja';

  @override
  String get contentsEmptyAnchor => 'Aún no hay objetos en este ancla';

  @override
  String get contentsEmptyFilter =>
      'No hay objetos con las etiquetas seleccionadas';

  @override
  String get hapticsDiagnosticsTitle => 'Diagnóstico de vibración';

  @override
  String get hapticsDiagnosticsNote =>
      'Patrones de vibración sin procesar, sin NFC ni lógica de búsqueda';

  @override
  String get hapticsExplicitAmplitude => 'Amplitud explícita 255';

  @override
  String get hapticsUsage => 'Uso de AudioAttributes';

  @override
  String get hapticsUsageDefault => 'Predeterminado';

  @override
  String get hapticsUsageAlarm => 'Alarma';

  @override
  String get hapticsUsageNotification => 'Notificación';

  @override
  String get hapticsUsageAccessibility => 'Accesibilidad';

  @override
  String get hapticsCancelBefore => 'Cancelar la vibración antes de reproducir';

  @override
  String get hapticsPatternTick => '30 ms';

  @override
  String get hapticsPatternLong => '1000 ms';

  @override
  String get hapticsPatternDouble => '2 × 200 ms, pausa 400 ms';

  @override
  String get hapticsPatternTriple => '3 × 200 ms, pausa 200 ms';

  @override
  String get hapticsStop => 'Detener';

  @override
  String get hapticsNoVibrator => 'Este dispositivo no tiene vibrador';

  @override
  String get hapticsLoadError =>
      'No se pudieron leer las capacidades del vibrador';

  @override
  String get hapticsPlayError => 'No se pudo iniciar la vibración';

  @override
  String get homeAction => 'Ir a la pantalla principal';
}
