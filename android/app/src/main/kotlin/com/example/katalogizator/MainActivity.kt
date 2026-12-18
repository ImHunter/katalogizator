package com.example.katalogizator

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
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
