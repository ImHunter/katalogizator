package com.example.katalogizator

import android.app.PendingIntent
import android.content.Intent
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Build
import im.nfc.flutter_nfc_kit.FlutterNfcKitPlugin
import io.flutter.embedding.android.FlutterActivity

/// Главная активность.
///
/// Пока приложение на экране, все NFC-метки приходят сюда и передаются плагину
/// flutter_nfc_kit; в Dart они идут потоком tagStream (FR-82, FR-153).
class MainActivity : FlutterActivity() {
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
