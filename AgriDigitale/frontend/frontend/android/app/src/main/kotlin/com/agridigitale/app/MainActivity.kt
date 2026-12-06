package com.agridigitale.app

import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Infos appareil pour l'analytics. Aucune permission requise.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "agridigitale/appareil")
            .setMethodCallHandler { call, result ->
                if (call.method != "infos") return@setMethodCallHandler result.notImplemented()
                val versionApp = try {
                    packageManager.getPackageInfo(packageName, 0).versionName
                } catch (e: Exception) { null }
                result.success(mapOf(
                    // ANDROID_ID (Android 8+) : propre à l'app et au téléphone,
                    // identique après désinstallation/réinstallation, change au reset usine.
                    "androidId" to Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID),
                    "marque" to Build.MANUFACTURER,
                    "modele" to Build.MODEL,
                    "versionOs" to "Android ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT})",
                    "versionApp" to versionApp,
                ))
            }
    }
}
