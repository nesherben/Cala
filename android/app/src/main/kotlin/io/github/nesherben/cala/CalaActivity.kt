package io.github.nesherben.cala

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ClipData
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Rect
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
import kotlin.concurrent.thread

class CalaActivity : FlutterActivity() {
    private var ambience: Ambience? = null

    /** Mientras se preparan las imágenes de los widgets. */
    private var publishing = false

    companion object {
        private const val ASK_NOTIFY = 4101
        private const val ASK_PLACE = 4102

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

    /** La pantalla que pide el widget del diario o un acceso rápido, hasta que se pregunte. */
    private var screenTouch: String? = null

    /** Igual, la ciudad del widget tocado. */
    private var cityTouch: String? = null

    private fun noteTouch(intent: Intent) {
        // Al volver desde «Recientes», Android repite el último toque: no cuenta.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        if (intent.getBooleanExtra(JournalWidget.EXTRA, false)) screenTouch = "diary"
        intent.getStringExtra(IconActivity.EXTRA)?.let { screenTouch = it }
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
        val halfway = publishing
        CalaWidget.worker.execute {
            WeatherIcon.update(context)
            // Con «Atrás» se queda a medias, y los widgets, con la ciudad de antes.
            if (halfway) Background.finishLater(context)
        }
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
                    "publishing" -> {
                        publishing = call.arguments == true
                        result.success(null)
                    }
                    "screenTouch" -> {
                        result.success(screenTouch)
                        screenTouch = null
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
                    "placedWidgets" -> result.success(placedWidgets())
                    "chooseWidgetCity" -> {
                        startActivity(
                            Intent(this, WidgetCityActivity::class.java)
                                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, call.arguments as Int)
                                .putExtra(WidgetCityActivity.FROM_APP, true),
                        )
                        result.success(null)
                    }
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
                    "setWeatherAlerts" -> (call.arguments as Boolean).let { on ->
                        notify(on, result) { setAlerts(on) }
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
                    "setFollowHere" -> followHere(call.arguments as Boolean, result)
                    "askPrecise" -> ask(
                        ASK_PLACE,
                        arrayOf(
                            Manifest.permission.ACCESS_FINE_LOCATION,
                            Manifest.permission.ACCESS_COARSE_LOCATION,
                        ),
                        result,
                    ) { true }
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
            ask(ASK_NOTIFY, arrayOf(Manifest.permission.POST_NOTIFICATIONS), result, turn)
            return
        }
        result.success(turn())
    }

    private fun ask(
        code: Int,
        permissions: Array<String>,
        result: MethodChannel.Result,
        turn: () -> Boolean,
    ) {
        asking?.first?.success(false)
        asking = result to turn
        requestPermissions(permissions, code)
    }

    /**
     * Para mirar dónde está el móvil con la aplicación cerrada. La explicación ya la ha dado la
     * aplicación. El permiso va solo: junto a los otros, Android no lo da.
     */
    private fun followHere(on: Boolean, result: MethodChannel.Result) {
        val turn = {
            Background.setFollow(applicationContext, on)
            Background.followsHere(applicationContext)
        }
        if (on && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            Background.canLocate(this) && !Background.canLocateClosed(this)
        ) {
            ask(
                ASK_PLACE,
                arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION),
                result,
                turn,
            )
            return
        }
        result.success(turn())
    }

    private fun setAlerts(on: Boolean): Boolean {
        val works = on && Background.canNotify(this)
        Background.setAlerts(applicationContext, works)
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
        if (requestCode != ASK_NOTIFY && requestCode != ASK_PLACE) return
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

    /** Los que tienen ciudad: cuál es cada uno y el nombre de la suya, si no sigue a la aplicación. */
    private fun placedWidgets(): List<Map<String, Any?>> {
        val manager = AppWidgetManager.getInstance(this) ?: return emptyList()
        val cities = WidgetPins.cities(this).associate { it.id to it.name }
        return listOf(
            "weather" to CalaWidget::class.java,
            "clock" to ClockWidget::class.java,
            "cat" to PetWidget::class.java,
        ).flatMap { (kind, widget) ->
            manager.getAppWidgetIds(ComponentName(this, widget)).map { id ->
                mapOf("id" to id, "kind" to kind, "city" to cities[WidgetPins.chosen(this, id)])
            }
        }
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
