package io.github.nesherben.cala

import android.content.Context
import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.BasicMessageChannel
import io.flutter.plugin.common.BinaryCodec
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.json.JSONObject

/**
 * El fondo animado: arranca Cala sin pantalla y recibe de ella dieciséis imágenes por segundo
 * (`lib/wallpaper.dart`). Solo mientras el fondo está a la vista: tapado o con la pantalla
 * apagada no se dibuja nada y, al rato, se suelta también la memoria. Todo en el hilo
 * principal, salvo [last], que también lee el que dibuja el fondo quieto.
 */
class WallpaperMotion(private val context: Context, private val show: (Frame) -> Unit) {

    /** Una imagen; [details], de cinco en cinco, como los apunta la aplicación. */
    class Frame(val image: Bitmap, val colors: IntArray, val details: IntArray)

    /** La última imagen, si la escena está en marcha. */
    @Volatile
    var last: Frame? = null
        private set

    private val clock = Handler(Looper.getMainLooper())
    private val power = context.getSystemService(PowerManager::class.java)
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var ready = false
    private var size: Pair<Int, Int>? = null

    /** Dos por turnos: la gráfica puede estar usando aún la anterior. */
    private val images = arrayOfNulls<Bitmap>(2)
    private var turn = 0

    /** A la vista: [cells] es la medida en puntos. */
    fun start(cells: Pair<Int, Int>) {
        clock.removeCallbacksAndMessages(null)
        size = cells
        if (engine == null && !open()) return
        if (ready) channel?.invokeMethod("show", listOf(cells.first, cells.second))
    }

    /** Tapado: se para ya, y si no vuelve en un rato, se cierra. */
    fun stop() {
        if (engine == null) return
        size = null
        channel?.invokeMethod("hide", null)
        clock.removeCallbacksAndMessages(null)
        clock.postDelayed(::close, KEEP)
    }

    /** Hay previsión nueva u otra escena elegida. */
    fun reload() {
        if (ready) channel?.invokeMethod("reload", null)
    }

    fun close() {
        clock.removeCallbacksAndMessages(null)
        last = null
        ready = false
        channel = null
        engine?.destroy()
        engine = null
    }

    private fun open(): Boolean = try {
        val engine = FlutterEngine(context).also { this.engine = it }
        val messenger = engine.dartExecutor.binaryMessenger
        channel = MethodChannel(messenger, "cala/wallpaper").also {
            it.setMethodCallHandler { call, result ->
                result.success(null)
                if (call.method == "ready") {
                    ready = true
                    size?.let { (w, h) -> channel?.invokeMethod("show", listOf(w, h)) }
                }
            }
        }
        // Sin copiarla: solo se lee mientras se recibe.
        BasicMessageChannel(messenger, "cala/wallpaper/frames", BinaryCodec.INSTANCE_DIRECT)
            .setMessageHandler { data, reply ->
                try {
                    if (data != null) receive(data)
                } catch (e: Exception) {
                    Log.w("Cala", "Fondo animado sin dibujar", e)
                } finally {
                    reply.reply(null)
                }
            }
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                FlutterInjector.instance().flutterLoader().findAppBundlePath(),
                "animateWallpaper",
            ),
        )
        true
    } catch (e: Exception) {
        // Se queda el quieto.
        Log.w("Cala", "Sin fondo animado", e)
        close()
        false
    }

    private fun receive(data: ByteBuffer) {
        // Llegó tarde: ya no se ve.
        val (w, h) = size ?: return
        val numbers = data.order(ByteOrder.LITTLE_ENDIAN).asIntBuffer()
        val details = IntArray(numbers.get() * 5)
        val colors = IntArray(5)
        numbers.get(colors)
        numbers.get(details)
        // De otra medida, justo al girar la pantalla.
        if (numbers.remaining() != w * h) return
        turn = 1 - turn
        val image = images[turn]?.takeIf { it.width == w && it.height == h }
            ?: Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).also { images[turn] = it }
        // De los bytes y no de [numbers]: Android no sabe copiar de esa vista y cierra la app.
        data.position(numbers.position() * Int.SIZE_BYTES)
        image.copyPixelsFromBuffer(data)
        val frame = Frame(image, colors, details)
        last = frame
        show(frame)
    }

    /** Con el ahorro de batería o sin animaciones en el móvil, quieto. */
    val allowed: Boolean
        get() = power?.isPowerSaveMode != true &&
            Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) > 0f

    /** Lo elegido en la aplicación (`lib/data/wallpaper_look.dart`). */
    class Look(val moving: Boolean, val own: File?, val colors: IntArray?)

    companion object {
        /** Lo que se guarda en marcha tras taparse: volver al inicio es muy frecuente. */
        private const val KEEP = 3 * 60_000L

        fun look(context: Context): Look = try {
            val j = JSONObject(File(context.filesDir, "wallpaper.json").readText())
            val own = File(context.filesDir, "wallpaper_own.png")
            val tones = j.optJSONArray("colors")
            Look(
                j.getBoolean("moving"),
                own.takeIf { j.has("own") && it.exists() },
                tones?.let { t -> IntArray(5) { t.getLong(it).toInt() } },
            )
        } catch (_: Exception) {
            Look(false, null, null)
        }
    }
}
