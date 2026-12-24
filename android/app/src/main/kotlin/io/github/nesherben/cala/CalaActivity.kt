package io.github.nesherben.cala

import android.appwidget.AppWidgetManager
import android.content.ClipData
import android.content.ComponentName
import android.content.Intent
import android.location.Address
import android.location.Geocoder
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import java.util.TimeZone
import kotlin.concurrent.thread

class CalaActivity : FlutterActivity() {
    private var ambience: Ambience? = null

    companion object {
        /** Si la aplicación está abierta, aunque no se vea. */
        @Volatile
        var alive = false
            private set
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        alive = true
        // Los botones de volumen mueven el multimedia, también cuando no suena nada.
        volumeControlStream = AudioManager.STREAM_MUSIC
    }

    override fun onDestroy() {
        alive = false
        super.onDestroy()
    }

    override fun onStart() {
        super.onStart()
        WeatherIcon.appVisible = true
        ambience?.onStart()
    }

    override fun onStop() {
        super.onStop()
        WeatherIcon.appVisible = false
        ambience?.onStop()
        val context = applicationContext
        CalaWidget.worker.execute { WeatherIcon.update(context) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ambience = Ambience(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        Updates.register(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cala/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                    "timezone" -> result.success(TimeZone.getDefault().id)
                    "placeName" -> placeName(call.arguments as List<*>, result)
                    "canAddWidget" -> result.success(canAddWidget())
                    "addWidget" -> result.success(addWidget(call.arguments as String))
                    "updateWidget" -> {
                        val main = Handler(Looper.getMainLooper())
                        CalaWidget.updateAll(applicationContext) {
                            main.post { result.success(null) }
                        }
                    }
                    "shareImage" -> try {
                        shareImage(call.arguments as String)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("share", e.message, null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ambience?.release()
        ambience = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** El pueblo o la ciudad de unas coordenadas, o `null`. Contesta una sola vez. */
    private fun placeName(args: List<*>, result: MethodChannel.Result) {
        val main = Handler(Looper.getMainLooper())
        fun reply(found: List<Address>?) = main.post {
            val a = found?.firstOrNull()
            result.success(a?.locality ?: a?.subAdminArea ?: a?.adminArea)
        }
        if (!Geocoder.isPresent()) {
            reply(null)
            return
        }
        val lat = args[0] as Double
        val lon = args[1] as Double
        val geocoder = Geocoder(applicationContext, Locale.forLanguageTag(args[2] as String))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            geocoder.getFromLocation(lat, lon, 1, object : Geocoder.GeocodeListener {
                override fun onGeocode(addresses: MutableList<Address>) {
                    reply(addresses)
                }

                override fun onError(errorMessage: String?) {
                    reply(null)
                }
            })
            return
        }
        // Hasta Android 12 espera a la red: fuera del hilo principal.
        thread {
            @Suppress("DEPRECATION")
            val found = try {
                geocoder.getFromLocation(lat, lon, 1)
            } catch (_: Exception) {
                null
            }
            reply(found)
        }
    }

    private fun canAddWidget() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        getSystemService(AppWidgetManager::class.java).isRequestPinAppWidgetSupported

    /** Android enseña su ventana y pregunta. */
    private fun addWidget(kind: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !canAddWidget()) return false
        val widget = when (kind) {
            "clock" -> ClockWidget::class.java
            "cat" -> PetWidget::class.java
            else -> CalaWidget::class.java
        }
        return getSystemService(AppWidgetManager::class.java)
            .requestPinAppWidget(ComponentName(this, widget), null, null)
    }

    private fun shareImage(name: String) {
        require(File(name).name == name) { "Nombre con ruta" }
        val file = File(File(cacheDir, "share"), name)
        val uri = FileProvider.getUriForFile(this, "$packageName.share", file)
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "image/png"
            putExtra(Intent.EXTRA_STREAM, uri)
            // Con él, el menú también puede enseñar la miniatura.
            clipData = ClipData.newRawUri(null, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(send, null))
    }
}
