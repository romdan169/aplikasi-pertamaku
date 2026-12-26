package com.romdan.aplikasi_pertamaku

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "sanad_default_channel",
                "Notifikasi SANAD",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Pengumuman, tagihan, pembayaran, KRS, dan layanan surat."
                enableVibration(true)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }
}
