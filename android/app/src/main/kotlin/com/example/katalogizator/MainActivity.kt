package com.example.katalogizator

import android.app.PendingIntent
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import im.nfc.flutter_nfc_kit.FlutterNfcKitPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

/// Главная активность.
///
/// Пока приложение на экране, все NFC-метки приходят сюда и передаются плагину
/// flutter_nfc_kit; в Dart они идут потоком tagStream (FR-82, FR-153).
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "katalogizator/storage")
            .setMethodCallHandler { call, result ->
                if (call.method == "getStorageInfo") {
                    result.success(storageInfo())
                } else {
                    result.notImplemented()
                }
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
