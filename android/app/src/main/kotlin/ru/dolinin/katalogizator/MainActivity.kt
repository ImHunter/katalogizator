package ru.dolinin.katalogizator

import android.app.Activity
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.net.Uri
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import im.nfc.flutter_nfc_kit.FlutterNfcKitPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

/// Главная активность.
///
/// Пока приложение на экране, все NFC-метки приходят сюда и передаются плагину
/// flutter_nfc_kit; в Dart они идут потоком tagStream (FR-82, FR-153).
class MainActivity : FlutterActivity() {
    private val saveBackupRequestCode = 0x5A17
    private var pendingSaveSource: String? = null
    private var pendingSaveSuggestedName: String? = null
    private var pendingSaveResult: MethodChannel.Result? = null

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
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "katalogizator/haptics")
            .setMethodCallHandler { call, result ->
                if (call.method == "play") {
                    val timings = call.argument<List<Int>>("timings")
                    val amplitudes = call.argument<List<Int>>("amplitudes")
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
                        playHaptic(timings, amplitudes)
                        result.success(null)
                    }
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

        fun result(
            kind: String,
            folder: String? = null,
            provider: String? = null,
        ): Map<String, Any?> = mapOf(
            "name" to displayName,
            "kind" to kind,
            "folder" to folder,
            "provider" to provider,
            "uri" to uri.toString(),
        )

        if (authority == "com.android.externalstorage.documents") {
            val colon = documentId?.indexOf(':') ?: -1
            if (colon > 0) {
                val volume = documentId!!.substring(0, colon)
                val path = documentId.substring(colon + 1)
                val folder = path.substringBeforeLast('/', "").trim('/')
                return result(
                    if (volume == "primary") "internal" else "sd",
                    folder.ifEmpty { null },
                )
            }
        }
        if (authority == "com.android.providers.downloads.documents") {
            val id = documentId.orEmpty()
            val raw = id.removePrefix("raw:")
            if (raw != id && raw.startsWith("/storage/emulated/0/")) {
                val relative = raw.removePrefix("/storage/emulated/0/")
                val folder = relative.substringBeforeLast('/', "").trim('/')
                return result("internal", folder.ifEmpty { null })
            }
            val colon = id.indexOf(':')
            if (colon > 0) {
                val volume = id.substring(0, colon)
                val path = id.substring(colon + 1)
                val folder = path.substringBeforeLast('/', "").trim('/')
                if (volume != "msf" && (folder.isNotEmpty() || volume == "primary")) {
                    return result(
                        if (volume == "primary") "internal" else "sd",
                        folder.ifEmpty { null },
                    )
                }
            }
            return result("downloads")
        }
        return result("other", provider = providerLabel(authority))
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
    private fun playHaptic(timings: List<Int>, amplitudes: List<Int>) {
        val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            ?: return
        if (!vibrator.hasVibrator()) {
            return
        }
        if (!systemHapticsEnabled()) {
            return
        }
        val timingsArray = LongArray(timings.size) { timings[it].toLong() }
        val amplitudesArray = IntArray(amplitudes.size) { amplitudes[it] }
        // Новый скан важнее старого: не даём рисункам наложиться.
        vibrator.cancel()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val effect = if (vibrator.hasAmplitudeControl()) {
                VibrationEffect.createWaveform(
                    timingsArray,
                    amplitudesArray,
                    -1,
                )
            } else {
                VibrationEffect.createWaveform(timingsArray, -1)
            }
            vibrator.vibrate(effect)
        } else {
            vibrator.vibrate(timingsArray, -1)
        }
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
