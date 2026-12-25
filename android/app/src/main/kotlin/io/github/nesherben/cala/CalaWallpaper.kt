package io.github.nesherben.cala

import android.app.WallpaperColors
import android.app.WallpaperManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Point
import android.graphics.RectF
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.wallpaper.WallpaperService
import android.util.Log
import android.view.SurfaceHolder
import android.view.WindowManager
import androidx.annotation.RequiresApi
import java.io.File
import java.util.concurrent.CopyOnWriteArraySet
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import org.json.JSONArray
import org.json.JSONObject

/**
 * Fondo de pantalla que cambia solo: la escena de cada hora, dibujada ya por la aplicación
 * junto a las de los widgets. Aquí solo se elige la de ahora: ni se anima ni se conecta, y
 * con la pantalla apagada o tapada no hace nada.
 */
class CalaWallpaper : WallpaperService() {

    override fun onCreateEngine(): Engine = Scene()

    private inner class Scene : Engine() {
        private val clock = Handler(Looper.getMainLooper())

        /** Hasta cuándo vale lo dibujado; con 0, hay que dibujar. */
        @Volatile
        private var until = 0L

        @Volatile
        private var colors: IntArray? = null

        override fun onCreate(holder: SurfaceHolder) {
            super.onCreate(holder)
            scenes += this
            val context = applicationContext
            CalaWidget.worker.execute {
                saveSize(context)
                Background.plan(context)
            }
        }

        override fun onDestroy() {
            scenes -= this
            clock.removeCallbacksAndMessages(null)
            val context = applicationContext
            CalaWidget.worker.execute {
                if (scenes.isEmpty() && !isOn(context)) sizeFile(context).delete()
                Background.plan(context)
            }
            super.onDestroy()
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            super.onSurfaceChanged(holder, format, width, height)
            redraw()
        }

        override fun onSurfaceRedrawNeeded(holder: SurfaceHolder) {
            super.onSurfaceRedrawNeeded(holder)
            redraw()
        }

        override fun onVisibilityChanged(visible: Boolean) {
            clock.removeCallbacksAndMessages(null)
            if (visible) draw()
        }

        fun redraw() {
            until = 0
            draw()
        }

        private fun draw() {
            CalaWidget.worker.execute {
                val now = System.currentTimeMillis()
                // También si el reloj del móvil va hacia atrás.
                if (now !in until - HOUR until until) {
                    try {
                        paint(now)
                    } catch (e: Exception) {
                        Log.w("Cala", "Fondo sin dibujar", e)
                    } catch (e: OutOfMemoryError) {
                        Log.w("Cala", "Fondo sin memoria", e)
                    }
                }
                clock.post {
                    clock.removeCallbacksAndMessages(null)
                    if (isVisible) clock.postDelayed(::draw, max(60_000L, until - now + 1000))
                }
            }
        }

        private fun paint(now: Long) {
            val picked = pick(applicationContext, now)
            val holder = surfaceHolder
            // Con la gráfica desde Android 8: el dibujo por procesador sale mal en algún equipo.
            val canvas = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                holder.lockHardwareCanvas()
            } else {
                holder.lockCanvas()
            }) ?: return
            try {
                show(canvas, picked)
            } finally {
                holder.unlockCanvasAndPost(canvas)
            }
            until = picked?.until ?: ((now / HOUR + 1) * HOUR)
            val tones = picked?.colors
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1 && !tones.contentEquals(colors)) {
                colors = tones
                clock.post { notifyColorsChanged() }
            }
        }

        private fun show(c: Canvas, picked: Picked?) {
            val plain = BitmapFactory.Options().apply { inScaled = false }
            c.drawColor(NIGHT)
            val scene = picked?.file?.let { BitmapFactory.decodeFile(it.path, plain) }
                ?: BitmapFactory.decodeResource(resources, R.drawable.widget_preview, plain)
                ?: return
            // Un número entero de píxeles por punto, para que salga nítido.
            val scale = ceil(max(c.width / scene.width.toFloat(), c.height / scene.height.toFloat()) - .01f)
            val left = (c.width - scene.width * scale) / 2
            // Con la pantalla tumbada se ve la franja del horizonte.
            val top = (c.height - scene.height * scale) * .45f
            c.drawBitmap(
                scene,
                null,
                RectF(left, top, left + scene.width * scale, top + scene.height * scale),
                Paint().apply { isFilterBitmap = false },
            )
            // Lo más fino, encima: la mariposa o la luciérnaga.
            val detail = picked?.detail
            if (detail != null) {
                val dot = ceil(scale / 2)
                val paint = Paint()
                for (i in 0 until detail.length() / 5) {
                    fun at(k: Int) = detail.getInt(i * 5 + k)
                    val x = left + (at(0) * scale / 2).roundToInt() + at(2) * dot
                    val y = top + (at(1) * scale / 2).roundToInt() + at(3) * dot
                    paint.color = picked.colors[at(4)]
                    c.drawRect(x, y, x + dot, y + dot, paint)
                }
            }
            // Sin reciclarla: la gráfica la pinta después.
        }

        /** Android 12 y siguientes tiñen con ellos el resto del sistema. */
        @RequiresApi(Build.VERSION_CODES.O_MR1)
        override fun onComputeColors(): WallpaperColors? = colors?.let {
            WallpaperColors(Color.valueOf(it[1]), Color.valueOf(it[2]), Color.valueOf(it[3]))
        }
    }

    private class Picked(val file: File, val until: Long, val colors: IntArray, val detail: JSONArray?)

    companion object {
        private const val HOUR = 3_600_000L
        private const val NIGHT = 0xFF231942.toInt()
        private val scenes = CopyOnWriteArraySet<Scene>()

        /** Hay imágenes nuevas. */
        fun refresh() = scenes.forEach { it.redraw() }

        private fun manager(context: Context): WallpaperManager? =
            context.getSystemService(WallpaperManager::class.java)
                ?.takeIf { it.isWallpaperSupported && it.isSetWallpaperAllowed }

        /** Si es el fondo de ahora, en la pantalla de inicio o en la de bloqueo. */
        fun isOn(context: Context): Boolean {
            val manager = manager(context) ?: return false
            return try {
                manager.wallpaperInfo?.packageName == context.packageName ||
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
                    manager.getWallpaperInfo(WallpaperManager.FLAG_LOCK)?.packageName == context.packageName
            } catch (_: RuntimeException) {
                false
            }
        }

        private fun sizeFile(context: Context) = File(context.filesDir, "widget_wall.json")

        /** Píxeles de la pantalla en vertical y lado de cada punto. */
        private fun screen(context: Context): Triple<Int, Int, Int> {
            val windows = context.getSystemService(WindowManager::class.java)
            val size = Point()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val bounds = windows.maximumWindowMetrics.bounds
                size.set(bounds.width(), bounds.height())
            } else {
                @Suppress("DEPRECATION")
                windows.defaultDisplay.getRealSize(size)
            }
            val w = min(size.x, size.y)
            val h = max(size.x, size.y)
            // El mismo punto que en la aplicación, sin pasar de 600 de alto en una tableta.
            val cell = max((context.resources.displayMetrics.density * 1.74f).roundToInt(), (h + 599) / 600)
            return Triple(w, h, max(1, cell))
        }

        /** Con esto, la aplicación prepara también las imágenes del fondo. */
        fun saveSize(context: Context) {
            try {
                val (w, h, cell) = screen(context)
                val text = JSONArray(listOf((w + cell - 1) / cell, (h + cell - 1) / cell)).toString()
                val file = sizeFile(context)
                if (file.exists() && file.readText() == text) return
                val draft = File(file.path + ".tmp")
                draft.writeText(text)
                draft.renameTo(file)
            } catch (e: Exception) {
                Log.w("Cala", "Medida del fondo sin guardar", e)
            }
        }

        /** La imagen de esta hora; pasadas las dibujadas, la última de una hora igual. */
        private fun pick(context: Context, now: Long): Picked? {
            val folder = File(context.filesDir, "widget")
            val index = try {
                JSONObject(File(folder, "index.json").readText())
            } catch (_: Exception) {
                return null
            }
            val all = index.getJSONArray("hours").let { a -> List(a.length()) { a.getJSONObject(it) } }
            fun List<JSONObject>.at() = lastOrNull {
                val passed = now - it.getLong("time")
                passed >= 0 && passed % (24 * HOUR) < HOUR
            }
            val drawn = all.filter { it.has("wall") }
            val hour = drawn.at() ?: all.at() ?: all.firstOrNull() ?: return null
            // Recién puesto y sin sus imágenes aún: la de un widget, la más alta.
            val name = hour.optString("wall").ifEmpty {
                Background.refreshNow(context)
                val images = hour.getJSONObject("images")
                val tall = images.keys().asSequence().minByOrNull {
                    abs(ln(it.substringBefore('x').toFloat() / it.substringAfter('x').toFloat()) - ln(.45f))
                } ?: return null
                images.getString(tall)
            }
            val passed = max(0L, now - hour.getLong("time"))
            val tones = hour.getJSONArray("colors")
            return Picked(
                File(folder, name),
                now + HOUR - passed % HOUR,
                IntArray(5) { tones.getLong(it).toInt() },
                hour.optJSONArray("wallDetail"),
            )
        }

        /** Lo que necesita la aplicación para ofrecerlo, o `null` si aquí no se puede. */
        fun describe(context: Context): Map<String, Any>? {
            if (manager(context) == null) return null
            val (w, h, cell) = screen(context)
            return mapOf(
                "width" to w,
                "height" to h,
                "cell" to cell,
                "live" to context.packageManager.hasSystemFeature(PackageManager.FEATURE_LIVE_WALLPAPER),
            )
        }

        /** Abre la vista previa de Android, donde se acepta. */
        fun open(context: Context): Boolean = listOf(
            Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).putExtra(
                WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                ComponentName(context, CalaWallpaper::class.java),
            ),
            Intent(WallpaperManager.ACTION_LIVE_WALLPAPER_CHOOSER),
        ).any {
            try {
                context.startActivity(it)
                true
            } catch (_: RuntimeException) {
                false
            }
        }

        /** Pone una imagen fija. [where]: 1 inicio, 2 bloqueo, 3 las dos. */
        fun set(context: Context, png: ByteArray, where: Int): Boolean = try {
            // Contesta con un número de fondo, o 0 si no se ha puesto.
            manager(context)?.setStream(png.inputStream(), null, false, where).let { it != null && it > 0 }
        } catch (e: Exception) {
            Log.w("Cala", "Fondo sin poner", e)
            false
        }
    }
}
