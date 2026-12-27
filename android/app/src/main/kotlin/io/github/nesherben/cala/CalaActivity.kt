package io.github.nesherben.cala

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ClipData
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Rect
import android.location.Address
import android.location.Geocoder
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.View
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
        private const val ASK_NOTIFY = 4101

        /** Si la aplicación está abierta, aunque no se vea. */
        @Volatile
        var alive = false
            private set
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        alive = true
        if (savedInstanceState == null) noteTouch(intent)
        Background.plan(applicationContext)
        // Los botones de volumen mueven el multimedia, también cuando no suena nada.
        volumeControlStream = AudioManager.STREAM_MUSIC
    }

    /** Lo tocado en el widget del diario, hasta que la aplicación lo pregunte. */
    private var diaryTouch: String? = null

    /** Igual, la ciudad del widget tocado. */
    private var cityTouch: String? = null

    private fun noteTouch(intent: Intent) {
        // Al volver desde «Recientes», Android repite el último toque: no cuenta.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        intent.getStringExtra(JournalWidget.EXTRA)?.let { diaryTouch = it }
        intent.getStringExtra(WidgetPins.EXTRA)?.let { cityTouch = it }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        noteTouch(intent)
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
        Drive.register(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cala/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                    "timezone" -> result.success(TimeZone.getDefault().id)
                    "placeName" -> placeName(call.arguments as List<*>, result)
                    "diaryTouch" -> {
                        result.success(diaryTouch)
                        diaryTouch = null
                    }
                    "cityTouch" -> {
                        result.success(cityTouch)
                        cityTouch = null
                    }
                    "keepBackOut" -> {
                        keepBackOut(call.arguments as List<*>)
                        result.success(null)
                    }
                    "canAddWidget" -> result.success(canAddWidget())
                    "addWidget" -> result.success(addWidget(call.arguments as String))
                    "wallpaper" -> result.success(CalaWallpaper.describe(this))
                    "prepareWallpaper" -> {
                        CalaWallpaper.saveSize(applicationContext)
                        result.success(null)
                    }
                    "openWallpaper" -> result.success(CalaWallpaper.open(this))
                    "setWallpaper" -> {
                        val png = call.argument<ByteArray>("png")!!
                        val where = call.argument<Int>("where")!!
                        thread {
                            val done = CalaWallpaper.set(applicationContext, png, where)
                            Handler(Looper.getMainLooper()).post { result.success(done) }
                        }
                    }
                    "setRainAlerts" -> (call.arguments as Boolean).let { on ->
                        notify(on, result) { setAlerts(on) }
                    }
                    "setWeatherNews" -> (call.arguments as Boolean).let { on ->
                        notify(on, result) { setNews(on) }
                    }
                    "openBatterySaver" -> try {
                        startActivity(Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("battery", e.message, null)
                    }
                    "setWeatherNotice" -> (call.arguments as Boolean).let { on ->
                        notify(on, result) { setNotice(on) }
                    }
                    "saveText" -> TextFiles.save(
                        this,
                        call.argument<String>("name")!!,
                        call.argument<String>("text")!!,
                        result,
                    )
                    "openText" -> TextFiles.open(this, result)
                    "shareImage" -> try {
                        shareImage(call.arguments as String)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("share", e.message, null)
                    }
                    else -> if (!Background.answer(applicationContext, call, result)) {
                        result.notImplemented()
                    }
                }
            }
    }

    /** Lo que se está encendiendo, a la espera de lo que se conteste a Android. */
    private var asking: Pair<MethodChannel.Result, () -> Boolean>? = null

    /** [turn] lo enciende y dice si ha quedado encendido. Desde Android 13 hay que preguntar. */
    private fun notify(on: Boolean, result: MethodChannel.Result, turn: () -> Boolean) {
        val ask = on && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        if (ask) {
            asking?.first?.success(false)
            asking = result to turn
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), ASK_NOTIFY)
            return
        }
        result.success(turn())
    }

    private fun setAlerts(on: Boolean): Boolean {
        val works = on && Background.canNotify(this)
        Background.setAlerts(applicationContext, works)
        return works
    }

    private fun setNews(on: Boolean): Boolean {
        val works = on && Background.canNotify(this)
        Background.setNews(applicationContext, works)
        return works
    }

    private fun setNotice(on: Boolean): Boolean {
        val works = on && WeatherNotice.works(this)
        WeatherNotice.set(applicationContext, works)
        if (works) CalaWidget.updateAll(applicationContext) {}
        return works
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != ASK_NOTIFY) return
        asking?.let { (result, turn) -> result.success(turn()) }
        asking = null
    }

    @Deprecated("Es la que hay en una Activity sin AndroidX")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        Drive.onResult(this, requestCode, data)
        TextFiles.onResult(this, requestCode, data)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        Drive.release()
        TextFiles.release()
        ambience?.release()
        ambience = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** El pueblo o la ciudad de unas coordenadas, o `null`. Contesta una sola vez. */
    private fun placeName(args: List<*>, result: MethodChannel.Result) {
        val main = Handler(Looper.getMainLooper())
        fun reply(found: List<Address>?) = main.post {
            // La primera puede ser una carretera o un paraje, sin ciudad.
            val a = found?.firstOrNull { it.locality != null } ?: found?.firstOrNull()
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
            geocoder.getFromLocation(lat, lon, 5, object : Geocoder.GeocodeListener {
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
                geocoder.getFromLocation(lat, lon, 5)
            } catch (_: Exception) {
                null
            }
            reply(found)
        }
    }

    /** Zonas donde deslizar desde el borde no es «atrás»: cuatro lados cada una, en píxeles. */
    private fun keepBackOut(sides: List<*>) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val view = findViewById<View>(FLUTTER_VIEW_ID) ?: return
        view.systemGestureExclusionRects = sides.map { it as Int }.chunked(4)
            .map { (left, top, right, bottom) -> Rect(left, top, right, bottom) }
    }

    private fun canAddWidget() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        getSystemService(AppWidgetManager::class.java).isRequestPinAppWidgetSupported

    /** Android enseña su ventana y pregunta. */
    private fun addWidget(kind: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !canAddWidget()) return false
        val widget = when (kind) {
            "clock" -> ClockWidget::class.java
            "cat" -> PetWidget::class.java
            "diary" -> JournalWidget::class.java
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
