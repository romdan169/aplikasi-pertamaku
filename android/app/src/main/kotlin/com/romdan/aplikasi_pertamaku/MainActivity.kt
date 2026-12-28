package com.romdan.aplikasi_pertamaku

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL_NAME = "com.romdan.aplikasi_pertamaku/notifications"
        private const val NOTIF_CHANNEL_ID = "sanad_default_channel"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensureNotificationChannel()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getNotificationStatus" -> result.success(getNotificationStatus())
                    "openNotificationSettings" -> {
                        val channelOnly = call.argument<Boolean>("channelOnly") ?: false
                        result.success(openNotificationSettings(channelOnly))
                    }
                    "openAppDetailsSettings" -> result.success(openAppDetailsSettings())
                    else -> result.notImplemented()
                }
            }
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIF_CHANNEL_ID,
                "Notifikasi SANAD",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Pengumuman, tagihan, pembayaran, Daftar Kuliah, dan layanan surat."
                enableVibration(true)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }

    private fun getNotificationStatus(): Map<String, Boolean> {
        ensureNotificationChannel()
        val manager = getSystemService(NotificationManager::class.java)

        val runtimeGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        val managerEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            manager?.areNotificationsEnabled() ?: true
        } else {
            true
        }

        val appEnabled = runtimeGranted && managerEnabled

        val channelEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = manager?.getNotificationChannel(NOTIF_CHANNEL_ID)
            channel == null || channel.importance != NotificationManager.IMPORTANCE_NONE
        } else {
            true
        }

        return mapOf(
            "appEnabled" to appEnabled,
            "channelEnabled" to channelEnabled,
        )
    }

    private fun openNotificationSettings(channelOnly: Boolean): Boolean {
        val candidates = mutableListOf<Intent>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (channelOnly) {
                candidates.add(
                    Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                        putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        putExtra(Settings.EXTRA_CHANNEL_ID, NOTIF_CHANNEL_ID)
                    }
                )
            }
            candidates.add(
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                }
            )
        }
        candidates.add(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
            }
        )

        for (intent in candidates) {
            try {
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // Coba fallback berikutnya bila ROM membatasi intent spesifik
            }
        }
        return false
    }

    private fun openAppDetailsSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
