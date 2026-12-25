package io.github.nesherben.cala

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.widget.RemoteViews
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import org.json.JSONArray
import org.json.JSONObject

/** El mes del diario en píxeles, con la hora y el tiempo, y las cinco caras para marcar hoy. */
class JournalWidget : CalaWidget() {
    companion object {
        /** Con qué se abre la aplicación: el nombre de un estado, o [OPEN]. */
        const val EXTRA = "io.github.nesherben.cala.DIARY"
        private const val OPEN = "open"
        private val slots = listOf(R.id.mood_0, R.id.mood_1, R.id.mood_2, R.id.mood_3, R.id.mood_4)

        fun update(context: Context, scenes: WidgetPainter) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, JournalWidget::class.java))
            if (ids.isEmpty()) return
            val painter = JournalPainter(context, scenes)
            for (id in ids) {
                val options = manager.getAppWidgetOptions(id)
                fun size(key: String, other: Int) =
                    options.getInt(key).let { if (it > 0) it else other }.toFloat()
                val upright = view(
                    context, painter,
                    size(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 200),
                    size(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 220),
                )
                val flat = view(
                    context, painter,
                    size(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 200),
                    size(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 220),
                )
                manager.updateAppWidget(id, RemoteViews(flat, upright))
            }
        }

        private fun view(context: Context, painter: JournalPainter, width: Float, height: Float) =
            RemoteViews(context.packageName, R.layout.cala_journal).apply {
                setImageViewBitmap(R.id.journal_month, painter.draw(width, height))
                setTextColor(R.id.journal_time, painter.ink)
                setInt(R.id.journal_time, "setBackgroundColor", painter.plate)
                setContentDescription(R.id.journal_month, painter.description)
                setOnClickPendingIntent(R.id.journal_month, open(context, 10, OPEN))
                slots.forEachIndexed { i, slot ->
                    val mood = painter.moods.getOrNull(i)
                    setOnClickPendingIntent(slot, open(context, 11 + i, mood ?: OPEN))
                    setContentDescription(slot, painter.moodName(mood))
                }
            }

        private fun open(context: Context, code: Int, what: String) = PendingIntent.getActivity(
            context,
            code,
            Intent(context, CalaActivity::class.java).putExtra(EXTRA, what),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}

/** Dibuja lo que hay en `journal.json`, que escribe `diary_store.dart`. */
private class JournalPainter(private val context: Context, private val scenes: WidgetPainter) {
    private class Mood(val color: Int, val ink: Int, val face: List<String>)

    private val data = try {
        JSONObject(File(context.filesDir, "journal.json").readText())
    } catch (_: Exception) {
        JSONObject()
    }
    private val byName = LinkedHashMap<String, Mood>().apply {
        val list = data.optJSONArray("moods") ?: JSONArray()
        for (i in 0 until list.length()) {
            val m = list.getJSONObject(i)
            put(m.getString("name"), Mood(m.getLong("color").toInt(), m.getLong("ink").toInt(), rows(m.getJSONArray("face"))))
        }
    }
    val ink get() = scenes.panelInk
    val plate get() = scenes.panel
    val moods = byName.keys.toList()

    /** Por fecha, «2026-12-24». */
    private val days = HashMap<String, JSONObject>().apply {
        val list = data.optJSONArray("days") ?: JSONArray()
        for (i in 0 until list.length()) list.getJSONObject(i).let { put(it.getString("date"), it) }
    }
    /** Antes del primer apunte no se ha olvidado ningún día. */
    private val since = days.keys.minOrNull()
    private val icons = data.optJSONObject("icons") ?: JSONObject()

    private val locale = Locale.forLanguageTag(context.getString(R.string.language))
    private val today = Calendar.getInstance()
    /** «24 de diciembre». El orden de las palabras lo pone cada idioma. */
    private val date = SimpleDateFormat(context.getString(R.string.journal_date), locale)
        .format(today.time)

    /** Con cifras latinas, como se guarda, sea cual sea el idioma del móvil. */
    private fun key(day: Int) = String.format(
        Locale.ROOT, "%04d-%02d-%02d", today.get(Calendar.YEAR), today.get(Calendar.MONTH) + 1, day,
    )

    private val marked = days[key(today.get(Calendar.DAY_OF_MONTH))]?.optString("mood")

    val description = "$date. " + if (marked == null) {
        context.getString(R.string.journal_ask)
    } else {
        context.getString(R.string.journal_today, moodName(marked))
    }

    fun moodName(name: String?): String = context.getString(
        when (name) {
            "great" -> R.string.mood_great
            "good" -> R.string.mood_good
            "okay" -> R.string.mood_okay
            "low" -> R.string.mood_low
            "bad" -> R.string.mood_bad
            else -> R.string.journal_label
        },
    )

    private val density = context.resources.displayMetrics.density
    private val fill = Paint()

    private fun rows(a: JSONArray) = List(a.length()) { a.getString(it) }

    private fun Canvas.box(x: Float, y: Float, side: Float, color: Int) {
        fill.color = color
        drawRect(x, y, x + side, y + side, fill)
    }

    /**
     * Centrado, con puntos de un número entero de píxeles; la parte de abajo, en trama si
     * no es [flat]: la cara del gato, con ella, se ensucia.
     */
    private fun Canvas.icon(map: List<String>, cx: Float, cy: Float, side: Float, mood: Mood, flat: Boolean = false) {
        val dot = max(2f, floor(side / 9))
        val half = floor(dot / 2)
        val x = floor(cx - dot * 4.5f)
        val y = floor(cy - dot * 4.5f)
        val shade = mix(mood.ink, mood.color, .42f)
        map.forEachIndexed { j, row ->
            row.forEachIndexed { i, c ->
                if (c == '#') {
                    val px = x + i * dot
                    val py = y + j * dot
                    box(px, py, dot, mood.ink)
                    if (!flat && i + j * 1.5f >= 11) {
                        box(px, py, half, shade)
                        fill.color = shade
                        drawRect(px + half, py + half, px + dot, py + dot, fill)
                    }
                }
            }
        }
    }

    /** Un cuadro de esquinas redondas, a escalones: los mismos que en `diary_tile.dart`. */
    private fun Canvas.round(x: Float, y: Float, side: Float, color: Int) {
        val dot = scenes.dot.toFloat()
        fill.color = color
        // Uno dentro de otro, y no fila a fila: así no quedan costuras.
        (CORNER + 0).forEachIndexed { j, inset ->
            drawRect(x + inset * dot, y + j * dot, x + side - inset * dot, y + side - j * dot, fill)
        }
    }

    /** Casilla de color, con la esquina de abajo en trama, como la luz de la escena. */
    private fun Canvas.tile(x: Float, y: Float, side: Float, color: Int) {
        round(x, y, side, color)
        val dot = scenes.dot.toFloat()
        val n = (side / dot).toInt()
        val shade = mix(color, scenes.panel, .38f)
        for (j in 0 until n) {
            val inset = CORNER.getOrElse(n - 1 - j) { 0 }
            for (i in 0 until n - inset) {
                if ((i + j) % 2 != 0 || i + j < n * 1.4f) continue
                box(x + i * dot, y + j * dot, dot, shade)
            }
        }
    }

    private fun mix(a: Int, b: Int, share: Float): Int {
        fun part(shift: Int): Int {
            val from = a shr shift and 255
            return (from + ((b shr shift and 255) - from) * share).toInt() shl shift
        }
        return 0xFF000000.toInt() or part(16) or part(8) or part(0)
    }

    /** Grueso de los bordes: más fino que los puntos de la escena. */
    private val line = max(1f, floor(scenes.dot / 2f))

    private fun Canvas.frame(x: Float, y: Float, side: Float, color: Int) {
        round(x, y, side, color)
        round(x + line, y + line, side - 2 * line, scenes.panel)
    }

    fun draw(widthDp: Float, heightDp: Float): Bitmap {
        val w = max(1, (widthDp * density).toInt())
        val h = max(1, (heightDp * density).toInt())
        val dot = scenes.dot
        val pad = 12 * density
        // La fila de caras ocupa lo mismo que sus botones en `cala_journal.xml`.
        val faces = 56 * density

        val first = (today.clone() as Calendar).apply { set(Calendar.DAY_OF_MONTH, 1) }
        // El lunes, en la casilla 0.
        val start = (first.get(Calendar.DAY_OF_WEEK) + 5) % 7
        val count = today.getActualMaximum(Calendar.DAY_OF_MONTH)
        val now = today.get(Calendar.DAY_OF_MONTH)
        val lines = (start + count + 6) / 7
        val gap = 6 * density
        // Casillas de un número entero de puntos, con uno de separación. La cala se queda con
        // lo que sobre, y nunca con menos de lo que pide el título.
        val room = min((w - 2 * pad) / 7, (h - faces - gap - 40 * density) / lines)
        val step = max(2, (room / dot).toInt()) * dot.toFloat()
        val side = step - dot
        val scene = max(0f, h - faces - gap - step * lines).toInt()
        // El número va siempre. Si no hay sitio para los dos, el que sobra es el icono.
        val both = side >= 20 * density
        val roomy = side >= 27 * density
        val left = floor((w - step * 7 + dot) / 2)
        val top = floor(scene + gap)

        return scenes.page(w, h, scene, date) { canvas ->
            for (day in 1..count) {
                val at = start + day - 1
                val x = left + at % 7 * step
                val y = top + at / 7 * step
                val entry = days[key(day)]
                val mood = byName[entry?.optString("mood")]
                if (mood != null) {
                    canvas.tile(x, y, side, mood.color)
                    val icon = entry?.optJSONObject("weather")?.optString("icon")
                        ?.let { icons.optJSONArray(it) }?.let { rows(it) }
                    if (icon != null && both) {
                        // En la esquina, como en la aplicación.
                        val size = floor(side * (if (roomy) .6f else .5f) / 9) * 9
                        val out = side - size / 2 - (if (roomy) 1.5f else 1f) * dot
                        canvas.icon(icon, x + out, y + out, size, mood)
                    }
                } else if (day < now && since != null && key(day) > since) {
                    canvas.round(x, y, side, scenes.panelDim)
                } else {
                    // Hoy, con el color del texto; lo que falta y lo anterior al diario, insinuado.
                    canvas.frame(x, y, side, if (day == now) scenes.panelInk else scenes.panelDim)
                }
                val color = mood?.ink ?: if (day == now) scenes.panelInk else scenes.panelSoft
                if (both) {
                    val inset = (if (roomy) 2f else 1.5f) * dot
                    scenes.number(canvas, day, x + inset, y + inset, color)
                } else {
                    scenes.numberIn(canvas, day, x, y, side, color)
                }
            }

            val slot = (w - 16 * density) / 5
            byName.entries.forEachIndexed { i, (name, mood) ->
                val face = floor(min(slot - 6 * density, 36 * density) / dot) * dot
                val x = floor(8 * density + slot * (i + .5f) - face / 2)
                val y = floor(h - faces / 2 - face / 2)
                if (name == marked) {
                    val out = 2 * line
                    canvas.frame(x - out, y - out, face + 2 * out, scenes.panelInk)
                }
                canvas.tile(x, y, face, mood.color)
                canvas.icon(mood.face, x + face / 2, y + face / 2, face * .76f, mood, flat = true)
            }
        }
    }

    private companion object {
        /** Cuántos puntos se mete cada fila en las esquinas. */
        val CORNER = listOf(3, 1, 1)
    }
}
