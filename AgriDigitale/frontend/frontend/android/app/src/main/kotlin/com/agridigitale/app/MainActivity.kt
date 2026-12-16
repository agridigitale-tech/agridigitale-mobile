package com.agridigitale.app

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var demandePosition: MethodChannel.Result? = null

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
    
        // Position approximative pour la météo, à la demande, app ouverte.
        // Pas de geolocator : son service de premier plan est refusé par Google Play.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "agridigitale/position")
            .setMethodCallHandler { call, result ->
                if (call.method != "obtenir") return@setMethodCallHandler result.notImplemented()
                if (demandePosition != null) return@setMethodCallHandler result.error("occupe", null, null)
                demandePosition = result
                if (checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED) {
                    lirePosition()
                } else {
                    requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), CODE_POSITION)
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != CODE_POSITION) return
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) lirePosition() else repondre(null)
    }

    private fun repondre(position: Location?) {
        val result = demandePosition ?: return
        demandePosition = null
        if (position == null) result.error("indisponible", null, null)
        else result.success(listOf(position.latitude, position.longitude))
    }

    @SuppressLint("MissingPermission") // appelée seulement après accord
    private fun lirePosition() {
        val gestionnaire = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val source = LocationManager.NETWORK_PROVIDER
        try {
            val connue = gestionnaire.getLastKnownLocation(source)
            if (connue != null && System.currentTimeMillis() - connue.time < UNE_HEURE_MS) return repondre(connue)
            if (!gestionnaire.isProviderEnabled(source)) return repondre(connue)

            val minuteur = Handler(Looper.getMainLooper())
            val ecouteur = object : LocationListener {
                override fun onLocationChanged(position: Location) {
                    gestionnaire.removeUpdates(this)
                    minuteur.removeCallbacksAndMessages(null)
                    repondre(position)
                }
                // Sans corps par défaut avant Android 11 : les omettre ferait planter l'app.
                override fun onProviderEnabled(provider: String) {}
                override fun onProviderDisabled(provider: String) {}
                @Deprecated("Requis avant Android 10")
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            }
            gestionnaire.requestLocationUpdates(source, 0L, 0f, ecouteur, Looper.getMainLooper())
            minuteur.postDelayed({
                gestionnaire.removeUpdates(ecouteur)
                repondre(connue)
            }, DELAI_POSITION_MS)
        } catch (e: Exception) {
            repondre(null) // téléphone sans localisation réseau
        }
    }

    private companion object {
        const val CODE_POSITION = 4217
        const val UNE_HEURE_MS = 3_600_000L
        const val DELAI_POSITION_MS = 12_000L
    }
}
