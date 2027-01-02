package ru.dolinin.katalogizator

import android.app.Activity
import android.app.PendingIntent
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.media.AudioAttributes
import android.net.Uri
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.provider.Settings
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import im.nfc.flutter_nfc_kit.FlutterNfcKitPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.Locale

/// Главная активность.
///
/// Пока приложение на экране, все NFC-метки приходят сюда и передаются плагину
/// flutter_nfc_kit; в Dart они идут потоком tagStream (FR-82, FR-153).
class MainActivity : FlutterActivity() {
    private val saveBackupRequestCode = 0x5A17
    private val pickFolderRequestCode = 0x5A18
    private val pickFileRequestCode = 0x5A19
    // MediaStore/SAF дописывают расширение по MIME-типу: с application/zip имя
    // antresol-….asl превращалось в .asl.zip. octet-stream сохраняет .asl как есть.
    private val backupMimeType = "application/octet-stream"
    private var pendingSaveSource: String? = null
    private var pendingSaveSuggestedName: String? = null
    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingPickFolderResult: MethodChannel.Result? = null
    private var pendingPickFileResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "katalogizator/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getStorageInfo" -> result.success(storageInfo())
                    "saveBackup" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName")
                        if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank()) {
                            result.error(
                                "bad_args",
                                "sourcePath and fileName are required",
                                null,
                            )
                        } else {
                            saveBackup(sourcePath, fileName, result)
                        }
                    }
                    "pickBackupFolder" -> pickBackupFolder(result)
                    "getDefaultBackupFolder" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            result.success(
                                mapOf(
                                    "default" to true,
                                    "kind" to "internal",
                                    "folder" to defaultBackupFolderLabel(),
                                ),
                            )
                        } else {
                            result.success(null)
                        }
                    }
                    "saveBackupToDefault" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName")
                        if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank()) {
                            result.error(
                                "bad_args",
                                "sourcePath and fileName are required",
                                null,
                            )
                        } else {
                            invokeBackground(result, "save_failed") {
                                saveBackupToDefault(sourcePath, fileName)
                            }
                        }
                    }
                    "listDefaultBackupFolder" -> {
                        invokeBackground(result, "read_failed") {
                            listDefaultBackupFolder()
                        }
                    }
                    "getBackupFileInfo" -> {
                        val uri = call.argument<String>("uri")
                        if (uri.isNullOrBlank()) {
                            result.error("bad_args", "uri is required", null)
                        } else {
                            invokeBackground(result, "read_failed") {
                                backupFileInfo(Uri.parse(uri))
                            }
                        }
                    }
                    "pickBackupFile" -> pickBackupFile(result)
                    "shareBackupFile" -> {
                        val uri = call.argument<String>("uri")
                        if (uri.isNullOrBlank()) {
                            result.error("bad_args", "uri is required", null)
                        } else {
                            shareBackup(Uri.parse(uri), result)
                        }
                    }
                    "listBackupFolder" -> {
                        val treeUri = call.argument<String>("treeUri")
                        if (treeUri.isNullOrBlank()) {
                            result.error("bad_args", "treeUri is required", null)
                        } else {
                            invokeBackground(result, "read_failed") {
                                listBackupFolder(Uri.parse(treeUri))
                            }
                        }
                    }
                    "saveBackupToFolder" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName")
                        val treeUri = call.argument<String>("treeUri")
                        if (
                            sourcePath.isNullOrBlank() ||
                                fileName.isNullOrBlank() ||
                                treeUri.isNullOrBlank()
                        ) {
                            result.error(
                                "bad_args",
                                "sourcePath, fileName and treeUri are required",
                                null,
                            )
                        } else {
                            invokeBackground(result, "save_failed") {
                                saveBackupToFolder(
                                    sourcePath,
                                    fileName,
                                    Uri.parse(treeUri),
                                )
                            }
                        }
                    }
                    "copyBackupDocument" -> {
                        val documentUri = call.argument<String>("documentUri")
                        if (documentUri.isNullOrBlank()) {
                            result.error(
                                "bad_args",
                                "documentUri is required",
                                null,
                            )
                        } else {
                            invokeBackground(result, "read_failed") {
                                copyBackupDocument(Uri.parse(documentUri))
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "katalogizator/haptics")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val timings = call.argument<List<Int>>("timings")
                        val amplitudes = call.argument<List<Int>>("amplitudes")
                        val diagnostics = call.argument<Boolean>("diagnostics") == true
                        if (
                            timings == null ||
                                amplitudes == null ||
                                timings.size != amplitudes.size
                        ) {
                            result.error(
                                "bad_args",
                                "timings and amplitudes must have equal length",
                                null,
                            )
                        } else {
                            playHaptic(timings, amplitudes, diagnostics)
                            result.success(null)
                        }
                    }
                    "capabilities" -> result.success(hapticCapabilities())
                    "playRaw" -> {
                        val timings = call.argument<List<Int>>("timings")
                        val amplitudes = call.argument<List<Int>>("amplitudes")
                        val usage = call.argument<String>("usage")
                        val cancelBefore = call.argument<Boolean>("cancel") == true
                        val diagnostics = call.argument<Boolean>("diagnostics") == true
                        if (timings == null) {
                            result.error("bad_args", "timings is required", null)
                        } else if (
                            amplitudes != null && timings.size != amplitudes.size
                        ) {
                            result.error(
                                "bad_args",
                                "timings and amplitudes must have equal length",
                                null,
                            )
                        } else {
                            val error = playRawHaptic(
                                timings,
                                amplitudes,
                                usage,
                                cancelBefore,
                                diagnostics,
                            )
                            if (error == null) {
                                result.success(null)
                            } else {
                                result.error("haptics_failed", error, null)
                            }
                        }
                    }
                    "cancel" -> {
                        vibratorOrNull()?.cancel()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "katalogizator/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "setKeepScreenOn") {
                    if (call.argument<Boolean>("enabled") == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    /// Открывает системный диалог «Сохранить как» и копирует туда архив.
    private fun saveBackup(
        sourcePath: String,
        fileName: String,
        result: MethodChannel.Result,
    ) {
        if (pendingSaveResult != null) {
            result.error("already_active", "Another save dialog is already open.", null)
            return
        }
        pendingSaveResult = result
        pendingSaveSource = sourcePath
        pendingSaveSuggestedName = fileName
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(Intent.EXTRA_TITLE, fileName)
        }
        try {
            startActivityForResult(intent, saveBackupRequestCode)
        } catch (error: Exception) {
            clearPendingSave()
            result.error("save_failed", error.message, null)
        }
    }

    private fun clearPendingSave() {
        pendingSaveSource = null
        pendingSaveSuggestedName = null
        pendingSaveResult = null
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == pickFileRequestCode) {
            finishPickFile(resultCode, data)
            return
        }
        if (requestCode == pickFolderRequestCode) {
            finishPickFolder(resultCode, data)
            return
        }
        if (requestCode != saveBackupRequestCode) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pendingSaveResult
        val sourcePath = pendingSaveSource
        val suggestedName = pendingSaveSuggestedName
        clearPendingSave()
        if (result == null) {
            return
        }
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        if (sourcePath == null) {
            result.error("bad_args", "sourcePath is missing", null)
            return
        }
        Thread {
            try {
                val source = File(sourcePath)
                val output = contentResolver.openOutputStream(uri)
                    ?: throw IOException("Cannot open the selected document for writing.")
                output.use { out ->
                    source.inputStream().use { input -> input.copyTo(out) }
                }
                val savedName = queryDisplayName(uri) ?: suggestedName ?: source.name
                val info = describeSavedDocument(uri, savedName)
                Handler(Looper.getMainLooper()).post { result.success(info) }
            } catch (error: Exception) {
                Handler(Looper.getMainLooper()).post {
                    result.error(
                        "save_failed",
                        error.message ?: "Could not save the backup file.",
                        null,
                    )
                }
            }
        }.start()
    }

    /// Завершает системный выбор папки и запоминает доступ к ней.
    private fun finishPickFolder(resultCode: Int, data: Intent?) {
        val result = pendingPickFolderResult
        pendingPickFolderResult = null
        if (result == null) {
            return
        }
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        val flags = data?.flags ?: 0
        val takeFlags = flags and (
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
        try {
            if (takeFlags != 0) {
                contentResolver.takePersistableUriPermission(uri, takeFlags)
            }
            result.success(describeBackupFolder(uri))
        } catch (error: Exception) {
            result.error(
                "folder_unavailable",
                error.message ?: "Could not keep access to the folder.",
                null,
            )
        }
    }

    /// Завершает системный выбор файла резервной копии.
    private fun finishPickFile(resultCode: Int, data: Intent?) {
        val result = pendingPickFileResult
        pendingPickFileResult = null
        if (result == null) {
            return
        }
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        val name = queryDisplayName(uri) ?: "backup.asl"
        result.success(
            mapOf(
                "uri" to uri.toString(),
                "name" to name,
                "size" to querySize(uri),
            ),
        )
    }

    private fun querySize(uri: Uri): Long? {
        return try {
            contentResolver.query(
                uri,
                arrayOf(OpenableColumns.SIZE),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst() && !cursor.isNull(0)) {
                    cursor.getLong(0)
                } else {
                    null
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
        } catch (_: Exception) {
            null
        }
    }

    /// Возвращает имя файла и понятное место для окна результатов.
    private fun describeSavedDocument(uri: Uri, displayName: String): Map<String, Any?> {
        val authority = uri.authority.orEmpty()
        val documentId = try {
            DocumentsContract.getDocumentId(uri)
        } catch (_: Exception) {
            null
        }
        val location = describeLocation(authority, documentId, isFolder = false)
        return savedDocumentInfo(uri, displayName, location)
    }

    /// Описание выбранной папки для её показа в настройках.
    private fun describeBackupFolder(treeUri: Uri): Map<String, Any?> {
        val authority = treeUri.authority.orEmpty()
        val documentId = try {
            DocumentsContract.getTreeDocumentId(treeUri)
        } catch (_: Exception) {
            null
        }
        val location = describeLocation(authority, documentId, isFolder = true)
        return mapOf(
            "uri" to treeUri.toString(),
            "kind" to location.kind,
            "folder" to location.folder,
            "provider" to location.provider,
        )
    }

    private fun savedDocumentInfo(
        uri: Uri,
        displayName: String,
        location: DocumentLocation,
    ): Map<String, Any?> = mapOf(
        "name" to displayName,
        "kind" to location.kind,
        "folder" to location.folder,
        "provider" to location.provider,
        "uri" to uri.toString(),
    )

    private data class DocumentLocation(
        val kind: String,
        val folder: String?,
        val provider: String?,
    )

    private fun describeLocation(
        authority: String,
        documentId: String?,
        isFolder: Boolean,
    ): DocumentLocation {
        fun pathFolder(path: String): String? {
            val normalized = path.trim('/')
            val folder = if (isFolder) {
                normalized
            } else {
                normalized.substringBeforeLast('/', "")
            }
            return folder.trim('/').ifEmpty { null }
        }
        if (authority == "com.android.externalstorage.documents") {
            val colon = documentId?.indexOf(':') ?: -1
            if (colon > 0) {
                val volume = documentId!!.substring(0, colon)
                val path = documentId.substring(colon + 1)
                return DocumentLocation(
                    if (volume == "primary") "internal" else "sd",
                    pathFolder(path),
                    null,
                )
            }
        }
        if (authority == "com.android.providers.downloads.documents") {
            val id = documentId.orEmpty()
            val raw = id.removePrefix("raw:")
            if (raw != id && raw.startsWith("/storage/emulated/0/")) {
                val relative = raw.removePrefix("/storage/emulated/0/")
                return DocumentLocation("internal", pathFolder(relative), null)
            }
            val colon = id.indexOf(':')
            if (colon > 0) {
                val volume = id.substring(0, colon)
                val path = id.substring(colon + 1)
                val folder = pathFolder(path)
                if (volume != "msf" && (folder != null || volume == "primary")) {
                    return DocumentLocation(
                        if (volume == "primary") "internal" else "sd",
                        folder,
                        null,
                    )
                }
            }
            return DocumentLocation("downloads", null, null)
        }
        return DocumentLocation("other", null, providerLabel(authority))
    }

    private fun pickBackupFolder(result: MethodChannel.Result) {
        if (pendingPickFolderResult != null) {
            result.error("already_active", "Another folder picker is already open.", null)
            return
        }
        pendingPickFolderResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val documentsUri = DocumentsContract.buildDocumentUri(
                    "com.android.externalstorage.documents",
                    "primary:Documents",
                )
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, documentsUri)
            }
        }
        try {
            startActivityForResult(intent, pickFolderRequestCode)
        } catch (error: Exception) {
            pendingPickFolderResult = null
            result.error(
                "folder_unavailable",
                error.message ?: "Could not open the folder picker.",
                null,
            )
        }
    }

    private fun invokeBackground(
        result: MethodChannel.Result,
        errorCode: String,
        block: () -> Any?,
    ) {
        Thread {
            try {
                val value = block()
                Handler(Looper.getMainLooper()).post { result.success(value) }
            } catch (error: SecurityException) {
                Handler(Looper.getMainLooper()).post {
                    result.error(
                        "folder_unavailable",
                        error.message ?: "Access to the folder was lost.",
                        null,
                    )
                }
            } catch (error: Exception) {
                Handler(Looper.getMainLooper()).post {
                    result.error(
                        errorCode,
                        error.message ?: "Operation failed.",
                        null,
                    )
                }
            }
        }.start()
    }

    private fun listBackupFolder(treeUri: Uri): List<Map<String, Any?>> {
        val treeDocumentId = DocumentsContract.getTreeDocumentId(treeUri)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            treeDocumentId,
        )
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
            DocumentsContract.Document.COLUMN_SIZE,
        )
        val result = ArrayList<Map<String, Any?>>()
        contentResolver.query(
            childrenUri,
            projection,
            null,
            null,
            null,
        )?.use { cursor ->
            val idIndex = cursor.getColumnIndex(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            )
            val nameIndex = cursor.getColumnIndex(
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            )
            val mimeIndex = cursor.getColumnIndex(
                DocumentsContract.Document.COLUMN_MIME_TYPE,
            )
            val modifiedIndex = cursor.getColumnIndex(
                DocumentsContract.Document.COLUMN_LAST_MODIFIED,
            )
            val sizeIndex = cursor.getColumnIndex(
                DocumentsContract.Document.COLUMN_SIZE,
            )
            while (cursor.moveToNext()) {
                if (idIndex < 0 || nameIndex < 0) {
                    continue
                }
                val name = cursor.getString(nameIndex) ?: continue
                if (!name.lowercase(Locale.ROOT).endsWith(".asl")) {
                    continue
                }
                if (
                    mimeIndex >= 0 &&
                        cursor.getString(mimeIndex) ==
                        DocumentsContract.Document.MIME_TYPE_DIR
                ) {
                    continue
                }
                val documentId = cursor.getString(idIndex) ?: continue
                val documentUri = DocumentsContract.buildDocumentUriUsingTree(
                    treeUri,
                    documentId,
                )
                val modifiedAt = if (
                    modifiedIndex >= 0 && !cursor.isNull(modifiedIndex)
                ) {
                    cursor.getLong(modifiedIndex)
                } else {
                    null
                }
                val size = if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    cursor.getLong(sizeIndex)
                } else {
                    null
                }
                result.add(
                    mapOf(
                        "uri" to documentUri.toString(),
                        "name" to name,
                        "modifiedAt" to modifiedAt,
                        "size" to size,
                    ),
                )
            }
        }
        return result
    }

    private fun saveBackupToFolder(
        sourcePath: String,
        fileName: String,
        treeUri: Uri,
    ): Map<String, Any?> {
        val source = File(sourcePath)
        if (!source.isFile) {
            throw IOException("The backup archive was not found.")
        }
        val treeDocumentId = DocumentsContract.getTreeDocumentId(treeUri)
        val parentUri = DocumentsContract.buildDocumentUriUsingTree(
            treeUri,
            treeDocumentId,
        )
        val uniqueName = uniqueBackupFileName(treeUri, fileName)
        val documentUri = DocumentsContract.createDocument(
            contentResolver,
            parentUri,
            backupMimeType,
            uniqueName,
        ) ?: throw IOException("Could not create the backup file.")
        try {
            val output = contentResolver.openOutputStream(documentUri)
                ?: throw IOException("Could not open the backup file for writing.")
            output.use { out ->
                source.inputStream().use { input -> input.copyTo(out) }
            }
        } catch (error: Exception) {
            try {
                DocumentsContract.deleteDocument(contentResolver, documentUri)
            } catch (_: Exception) {
                // Недописанный файл уже не нужен.
            }
            throw error
        }
        val savedName = queryDisplayName(documentUri) ?: uniqueName
        return describeSavedDocument(documentUri, savedName)
    }

    private fun uniqueBackupFileName(treeUri: Uri, fileName: String): String {
        val treeDocumentId = DocumentsContract.getTreeDocumentId(treeUri)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            treeDocumentId,
        )
        val existing = HashSet<String>()
        contentResolver.query(
            childrenUri,
            arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
            null,
            null,
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(0)
                if (name != null) {
                    existing.add(name.lowercase(Locale.ROOT))
                }
            }
        }
        return uniqueBackupName(existing, fileName)
    }

    private fun uniqueBackupName(existing: Set<String>, fileName: String): String {
        if (!existing.contains(fileName.lowercase(Locale.ROOT))) {
            return fileName
        }
        val dot = fileName.lastIndexOf('.')
        val base = if (dot > 0) fileName.substring(0, dot) else fileName
        val extension = if (dot > 0) fileName.substring(dot) else ""
        var counter = 2
        while (true) {
            val candidate = "${base}_$counter$extension"
            if (!existing.contains(candidate.lowercase(Locale.ROOT))) {
                return candidate
            }
            counter += 1
        }
    }

    private fun copyBackupDocument(documentUri: Uri): String {
        val name = queryDisplayName(documentUri) ?: "backup.asl"
        if (!name.lowercase(Locale.ROOT).endsWith(".asl")) {
            throw IOException("Not a backup file.")
        }
        val stem = name.substringBeforeLast('.', name)
            .replace(Regex("[^A-Za-z0-9._-]"), "_")
            .ifEmpty { "backup" }
        val importDir = File(cacheDir, "backup-import")
        if (importDir.exists()) {
            importDir.listFiles()?.forEach { entity ->
                if (entity.isFile) {
                    entity.delete()
                }
            }
        } else {
            importDir.mkdirs()
        }
        val target = File(importDir, "$stem.asl")
        val input = contentResolver.openInputStream(documentUri)
            ?: throw IOException("Could not open the backup file.")
        input.use { stream ->
            target.outputStream().use { output -> stream.copyTo(output) }
        }
        return target.absolutePath
    }

    private fun defaultBackupRelativePath(): String =
        "${Environment.DIRECTORY_DOCUMENTS}/antresol/"

    private fun defaultBackupFolderLabel(): String = "Documents/antresol"

    private fun defaultBackupCollection(): Uri =
        MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)

    /// Запись в общую папку Documents/antresol через MediaStore (Android 10+).
    private fun saveBackupToDefault(
        sourcePath: String,
        fileName: String,
    ): Map<String, Any?> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            throw IOException("The default backup folder requires Android 10 or newer.")
        }
        val source = File(sourcePath)
        if (!source.isFile) {
            throw IOException("The backup archive was not found.")
        }
        val relativePath = defaultBackupRelativePath()
        val existing = listDefaultBackupFolder()
            .mapNotNull { it["name"] as? String }
            .map { it.lowercase(Locale.ROOT) }
            .toSet()
        val uniqueName = uniqueBackupName(existing, fileName)
        val collection = defaultBackupCollection()
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, uniqueName)
            put(MediaStore.MediaColumns.MIME_TYPE, backupMimeType)
            put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(collection, values)
            ?: throw IOException("Could not create the backup file.")
        try {
            val output = contentResolver.openOutputStream(uri)
                ?: throw IOException("Could not open the backup file for writing.")
            output.use { out ->
                source.inputStream().use { input -> input.copyTo(out) }
            }
            val publish = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            contentResolver.update(uri, publish, null, null)
        } catch (error: Exception) {
            try {
                contentResolver.delete(uri, null, null)
            } catch (_: Exception) {
                // Недописанный файл уже не нужен.
            }
            throw error
        }
        val savedName = queryDisplayName(uri) ?: uniqueName
        return savedDocumentInfo(
            uri,
            savedName,
            DocumentLocation("internal", defaultBackupFolderLabel(), null),
        )
    }

    private fun listDefaultBackupFolder(): List<Map<String, Any?>> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return emptyList()
        }
        val collection = defaultBackupCollection()
        val projection = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.DATE_MODIFIED,
        )
        val selection = "${MediaStore.MediaColumns.RELATIVE_PATH} = ?"
        val args = arrayOf(defaultBackupRelativePath())
        val result = ArrayList<Map<String, Any?>>()
        contentResolver.query(
            collection,
            projection,
            selection,
            args,
            null,
        )?.use { cursor ->
            val idIndex = cursor.getColumnIndex(MediaStore.MediaColumns._ID)
            val nameIndex = cursor.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
            val sizeIndex = cursor.getColumnIndex(MediaStore.MediaColumns.SIZE)
            val modifiedIndex = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_MODIFIED)
            while (cursor.moveToNext()) {
                if (idIndex < 0 || nameIndex < 0) {
                    continue
                }
                val name = cursor.getString(nameIndex) ?: continue
                if (!name.lowercase(Locale.ROOT).endsWith(".asl")) {
                    continue
                }
                val id = cursor.getLong(idIndex)
                val documentUri = ContentUris.withAppendedId(collection, id)
                val size = if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    cursor.getLong(sizeIndex)
                } else {
                    null
                }
                val modifiedAt = if (
                    modifiedIndex >= 0 && !cursor.isNull(modifiedIndex)
                ) {
                    cursor.getLong(modifiedIndex) * 1000L
                } else {
                    null
                }
                result.add(
                    mapOf(
                        "uri" to documentUri.toString(),
                        "name" to name,
                        "size" to size,
                        "modifiedAt" to modifiedAt,
                    ),
                )
            }
        }
        return result
    }

    private fun backupFileInfo(uri: Uri): Map<String, Any?>? {
        try {
            contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val name = if (!cursor.isNull(0)) cursor.getString(0) else null
                    val size = if (!cursor.isNull(1)) cursor.getLong(1) else null
                    return mapOf(
                        "exists" to true,
                        "name" to name,
                        "size" to size,
                    )
                }
            }
        } catch (_: Exception) {
            // Ниже проверим открытием потока.
        }
        return try {
            contentResolver.openInputStream(uri)?.use {
                mapOf(
                    "exists" to true,
                    "name" to queryDisplayName(uri),
                    "size" to null,
                )
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun pickBackupFile(result: MethodChannel.Result) {
        if (pendingPickFileResult != null) {
            result.error("already_active", "Another file picker is already open.", null)
            return
        }
        pendingPickFileResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val documentsUri = DocumentsContract.buildDocumentUri(
                    "com.android.externalstorage.documents",
                    "primary:${defaultBackupFolderLabel()}",
                )
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, documentsUri)
            }
        }
        try {
            startActivityForResult(intent, pickFileRequestCode)
        } catch (error: Exception) {
            pendingPickFileResult = null
            result.error(
                "read_failed",
                error.message ?: "Could not open the file picker.",
                null,
            )
        }
    }

    private fun shareBackup(uri: Uri, result: MethodChannel.Result) {
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = backupMimeType
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        try {
            startActivity(Intent.createChooser(intent, null))
            result.success(null)
        } catch (error: Exception) {
            result.error(
                "share_failed",
                error.message ?: "Could not share the backup file.",
                null,
            )
        }
    }

    private fun providerLabel(authority: String): String? {
        if (authority.isBlank()) {
            return null
        }
        return try {
            packageManager.resolveContentProvider(authority, 0)
                ?.loadLabel(packageManager)
                ?.toString()
        } catch (_: Exception) {
            null
        }
    }

    /// Проигрывает waveform из Dart: интервалы [пауза, вибрация, ...].
    @Suppress("DEPRECATION")
    private fun playHaptic(
        timings: List<Int>,
        amplitudes: List<Int>,
        diagnostics: Boolean,
    ) {
        val vibrator = vibratorOrNull() ?: return
        val timingsArray = LongArray(timings.size) { timings[it].toLong() }
        val amplitudesArray = IntArray(amplitudes.size) { amplitudes[it] }
        val amplitudeControl = hasAmplitudeControl(vibrator)
        if (diagnostics) {
            val branch = when {
                Build.VERSION.SDK_INT < Build.VERSION_CODES.O -> "legacy"
                amplitudeControl -> "amplitude"
                else -> "plain"
            }
            Log.i(
                "Haptics",
                "play sdk=${Build.VERSION.SDK_INT} model=${Build.MODEL} " +
                    "hasVibrator=${vibrator.hasVibrator()} " +
                    "hasAmplitudeControl=$amplitudeControl branch=$branch " +
                    "hapticsEnabled=${systemHapticsEnabled()} " +
                    "timings=${timingsArray.contentToString()} " +
                    "amplitudes=${amplitudesArray.contentToString()}",
            )
        }
        if (!vibrator.hasVibrator()) {
            return
        }
        // Новый скан важнее старого: не даём рисункам наложиться.
        vibrator.cancel()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val effect = if (amplitudeControl) {
                VibrationEffect.createWaveform(
                    timingsArray,
                    amplitudesArray,
                    -1,
                )
            } else {
                VibrationEffect.createWaveform(timingsArray, -1)
            }
            vibrator.vibrate(effect, feedbackAudioAttributes())
        } else {
            vibrator.vibrate(timingsArray, -1)
        }
    }

    /// Параметры вибромотора для диагностического экрана.
    private fun hapticCapabilities(): Map<String, Any?> {
        val vibrator = vibratorOrNull()
        return mapOf(
            "model" to Build.MODEL,
            "androidRelease" to Build.VERSION.RELEASE,
            "sdkInt" to Build.VERSION.SDK_INT,
            "hasVibrator" to (vibrator?.hasVibrator() ?: false),
            "hasAmplitudeControl" to (
                vibrator?.let { hasAmplitudeControl(it) } ?: false
            ),
            "systemHapticsEnabled" to systemHapticsEnabled(),
        )
    }

    /// Сырой waveform для диагностики: без NFC, debounce и системного тумблера.
    @Suppress("DEPRECATION")
    private fun playRawHaptic(
        timings: List<Int>,
        amplitudes: List<Int>?,
        usage: String?,
        cancelBefore: Boolean,
        diagnostics: Boolean,
    ): String? {
        val vibrator = vibratorOrNull() ?: return "vibrator service is unavailable"
        if (!vibrator.hasVibrator()) {
            return "device has no vibrator"
        }
        val timingsArray = LongArray(timings.size) { timings[it].toLong() }
        val amplitudeControl = hasAmplitudeControl(vibrator)
        if (diagnostics) {
            val branch = when {
                Build.VERSION.SDK_INT < Build.VERSION_CODES.O -> "legacy"
                amplitudes != null -> "amplitude"
                else -> "plain"
            }
            Log.i(
                "Haptics",
                "raw sdk=${Build.VERSION.SDK_INT} branch=$branch " +
                    "hasAmplitudeControl=$amplitudeControl " +
                    "hapticsEnabled=${systemHapticsEnabled()} " +
                    "cancelBefore=$cancelBefore usage=${usage ?: "default"} " +
                    "timings=${timingsArray.contentToString()} " +
                    "amplitudes=${amplitudes?.toString() ?: "none"}",
            )
        }
        if (cancelBefore) {
            vibrator.cancel()
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = if (amplitudes != null) {
                    val amplitudesArray = IntArray(amplitudes.size) {
                        amplitudes[it]
                    }
                    VibrationEffect.createWaveform(
                        timingsArray,
                        amplitudesArray,
                        -1,
                    )
                } else {
                    VibrationEffect.createWaveform(timingsArray, -1)
                }
                val attributes = audioAttributesForUsage(usage)
                if (attributes != null) {
                    vibrator.vibrate(effect, attributes)
                } else {
                    vibrator.vibrate(effect)
                }
            } else {
                vibrator.vibrate(timingsArray, -1)
            }
        } catch (error: Exception) {
            if (diagnostics) {
                Log.i("Haptics", "raw failed: ${error.message}")
            }
            return error.message ?: "vibration failed"
        }
        return null
    }

    private fun vibratorOrNull(): Vibrator? {
        return getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }

    private fun hasAmplitudeControl(vibrator: Vibrator): Boolean {
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            vibrator.hasAmplitudeControl()
    }

    private fun audioAttributesForUsage(usage: String?): AudioAttributes? {
        val usageCode = when (usage) {
            "alarm" -> AudioAttributes.USAGE_ALARM
            "notification" -> AudioAttributes.USAGE_NOTIFICATION
            "accessibility" -> AudioAttributes.USAGE_ASSISTANCE_ACCESSIBILITY
            else -> return null
        }
        return AudioAttributes.Builder()
            .setUsage(usageCode)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
    }

    /// Атрибуты рабочего отклика сканов: тот же usage и тип, что в диагностике.
    private fun feedbackAudioAttributes(): AudioAttributes {
        return AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_ACCESSIBILITY)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
    }

    /// Учитывает системный тумблер вибрации при касании.
    private fun systemHapticsEnabled(): Boolean {
        return try {
            Settings.System.getInt(
                contentResolver,
                Settings.System.HAPTIC_FEEDBACK_ENABLED,
                1,
            ) != 0
        } catch (_: SecurityException) {
            true
        }
    }

    /// Где установлено приложение и есть ли его папка на съёмной карте.
    @Suppress("DEPRECATION")
    private fun storageInfo(): Map<String, Any?> {
        val appInfo = packageManager.getApplicationInfo(packageName, 0)
        val externalInstall =
            (appInfo.flags and ApplicationInfo.FLAG_EXTERNAL_STORAGE) != 0
        val primary = getExternalFilesDir(null)?.absolutePath
        val sdDir = getExternalFilesDirs(null)
            .filterNotNull()
            .map { it.absolutePath }
            .firstOrNull { it != primary }
        return mapOf(
            "externalInstall" to externalInstall,
            "sdFilesDir" to sdDir,
        )
    }

    override fun onResume() {
        super.onResume()
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, javaClass).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_MUTABLE,
        )
        nfcAdapter()?.enableForegroundDispatch(this, pendingIntent, null, null)
    }

    override fun onPause() {
        super.onPause()
        nfcAdapter()?.disableForegroundDispatch(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val tag: Tag? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(NfcAdapter.EXTRA_TAG, Tag::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(NfcAdapter.EXTRA_TAG)
        }
        if (tag != null) {
            FlutterNfcKitPlugin.handleTag(tag)
        }
    }

    private fun nfcAdapter(): NfcAdapter? = NfcAdapter.getDefaultAdapter(this)
}
