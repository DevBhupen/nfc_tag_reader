// android/app/src/main/kotlin/com/example/nfc_tag_reader/MainActivity.kt
// Flutter activity with NFC integration using enableReaderMode

package com.example.nfc_tag_reader

import android.app.PendingIntent
import android.content.Intent
import android.nfc.NdefMessage
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.Ndef
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity handles NFC operations and communicates with Flutter via MethodChannel
 * 
 * Uses enableReaderMode (recommended) for reliable tag detection.
 * Lifecycle: onResume enables NFC, onPause disables it.
 */
class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.nfcreader/nfc"
    private var methodChannel: MethodChannel? = null
    private var nfcAdapter: NfcAdapter? = null
    private var isScanning = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Initialize NFC adapter
        nfcAdapter = NfcAdapter.getDefaultAdapter(this)
        
        // Set up method channel
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isNfcSupported" -> {
                    result.success(nfcAdapter != null)
                }
                "isNfcEnabled" -> {
                    result.success(nfcAdapter?.isEnabled == true)
                }
                "startScanning" -> {
                    when {
                        nfcAdapter == null -> {
                            result.error("NFC_NOT_SUPPORTED", "NFC not available", null)
                        }
                        nfcAdapter?.isEnabled != true -> {
                            result.error("NFC_DISABLED", "NFC is disabled", null)
                        }
                        else -> {
                            isScanning = true
                            enableNfcReaderMode()
                            result.success(null)
                        }
                    }
                }
                "stopScanning" -> {
                    isScanning = false
                    disableNfcReaderMode()
                    result.success(null)
                }
                "openNfcSettings" -> {
                    val intent = Intent(Settings.ACTION_NFC_SETTINGS)
                    startActivity(intent)
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        if (isScanning) {
            enableNfcReaderMode()
        }
    }

    override fun onPause() {
        super.onPause()
        disableNfcReaderMode()
    }

    /**
     * Enable NFC reader mode (recommended approach)
     * Benefits:
     * - Reliable tag detection
     * - No sound/vibration
     * - Works even when screen locked
     * - Better control over NFC lifecycle
     */
    private fun enableNfcReaderMode() {
        nfcAdapter?.enableReaderMode(
            this,
            { tag -> handleNfcTag(tag) },
            NfcAdapter.FLAG_READER_NFC_A or
            NfcAdapter.FLAG_READER_NFC_B or
            NfcAdapter.FLAG_READER_NFC_F or
            NfcAdapter.FLAG_READER_NFC_V or
            NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS,
            null
        )
    }

    private fun disableNfcReaderMode() {
        nfcAdapter?.disableReaderMode(this)
    }

    /**
     * Process discovered NFC tag and send to Flutter
     */
    private fun handleNfcTag(tag: Tag) {
        try {
            val tagData = parseTag(tag)
            
            // Send to Flutter on main thread
            runOnUiThread {
                methodChannel?.invokeMethod("onTagDiscovered", tagData)
            }
        } catch (e: Exception) {
            runOnUiThread {
                methodChannel?.invokeMethod("onError", mapOf(
                    "error" to "Failed to read tag: ${e.message}"
                ))
            }
        }
    }

    /**
     * Parse tag and extract all available information
     */
    private fun parseTag(tag: Tag): Map<String, Any?> {
        val result = mutableMapOf<String, Any?>()
        
        // Get UID (always available)
        result["uid"] = tag.id.toHexString()
        
        // Get tech list
        result["techList"] = tag.techList.map { it.substringAfterLast('.') }
        
        // Try to read NDEF data
        val ndef = Ndef.get(tag)
        if (ndef != null) {
            result["isNdef"] = true
            try {
                ndef.connect()
                val ndefMessage = ndef.ndefMessage
                if (ndefMessage != null) {
                    result["ndefMessage"] = ndefMessage.toByteArray()
                }
                ndef.close()
            } catch (e: Exception) {
                result["error"] = "NDEF read error: ${e.message}"
            }
        } else {
            result["isNdef"] = false
        }
        
        return result
    }

    /**
     * Convert byte array to hex string
     */
    private fun ByteArray.toHexString(): String {
        return joinToString("") { "%02X".format(it) }
    }
}

// package com.example.nfc_tag_reader

// import io.flutter.embedding.android.FlutterActivity

// class MainActivity : FlutterActivity()
