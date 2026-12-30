package io.github.nesherben.cala

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.util.Log
import android.widget.RemoteViews
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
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
        /** Dice a la aplicación que abra el diario. */
        const val EXTRA = "io.github.nesherben.cala.DIARY"
        private val slots = listOf(R.id.mood_0, R.id.mood_1, R.id.mood_2, R.id.mood_3, R.id.mood_4)

        fun update(context: Context, scenes: WidgetPainter) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, JournalWidget::class.java))
            if (ids.isEmpty()) return
            val painter = JournalPainter(context, scenes)
            for (id in ids) {
                val options = manager.getAppWidgetOptions(id)
                fun views(half: Boolean) = fitted(options, 200, 220) { sizes ->
                    sizes.map { view(context, painter, it.first, it.second, half) }
                }
                try {
                    manager.updateAppWidget(id, views(false))
                } catch (e: IllegalArgumentException) {
                    // El lanzador pide más de lo que Android deja enviar.
                    Log.w("Cala", "Diario demasiado grande", e)
                    manager.updateAppWidget(id, views(true))
                }
            }
        }

        /** Con [half], a la mitad de detalle: el lanzador lo amplía. */
        private fun view(context: Context, painter: JournalPainter, width: Float, height: Float, half: Boolean) =
            RemoteViews(context.packageName, R.layout.cala_journal).apply {
                val month = painter.draw(width, height)
                setImageViewBitmap(
                    R.id.journal_month,
                    if (half) Bitmap.createScaledBitmap(month, max(1, month.width / 2), max(1, month.height / 2), true) else month,
                )
                setTextColor(R.id.journal_time, painter.ink)
                setInt(R.id.journal_time, "setBackgroundColor", painter.plate)
                setContentDescription(R.id.journal_month, painter.description)
                // Solo el paisaje abre la aplicación; los días no hacen nada.
                setViewPadding(R.id.journal_top_box, 0, 0, 0, month.height - painter.scene)
                setOnClickPendingIntent(R.id.journal_top, open(context))
                setContentDescription(R.id.journal_top, context.getString(R.string.journal_label))
                slots.forEachIndexed { i, slot ->
                    val mood = painter.moods.getOrNull(i)
                    // Sin archivo todavía no hay caras: lo crea la aplicación.
                    setOnClickPendingIntent(slot, if (mood == null) open(context) else JournalTouch.intent(context, i, mood))
                    setContentDescription(slot, painter.moodName(mood))
                }
            }

        private fun open(context: Context) = PendingIntent.getActivity(
            context,
            10,
            Intent(context, CalaActivity::class.java).putExtra(EXTRA, true),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}

/** Marca hoy al tocar una cara, sin abrir la aplicación. Aparte del widget: nadie de fuera puede llamarlo. */
class JournalTouch : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val mood = intent.getStringExtra(EXTRA_MOOD) ?: return
        val app = context.applicationContext
        val pending = goAsync()
        CalaWidget.worker.execute {
            try {
                mark(app, mood)
                JournalWidget.update(app, WidgetPins(app).app)
            } catch (e: Exception) {
                // Sin espacio o con el archivo dañado: se queda como estaba.
                Log.w("Cala", "Día sin marcar", e)
            } catch (e: OutOfMemoryError) {
                Log.w("Cala", "Diario sin memoria", e)
            } finally {
                pending.finish()
            }
        }
    }

    /** Lo mismo que `DiaryController.mark`: cambia el estado, la hora y el tiempo, y deja la nota. */
    private fun mark(context: Context, mood: String) {
        val file = File(context.filesDir, "journal.json")
        val data = JSONObject(file.readText())
        val now = Calendar.getInstance()
        val date = dayKey(now, now.get(Calendar.DAY_OF_MONTH))
        val old = data.getJSONArray("days")
        val days = JSONArray()
        var note = ""
        for (i in 0 until old.length()) {
            val day = old.getJSONObject(i)
            if (day.getString("date") == date) note = day.optString("note") else days.put(day)
        }
        days.put(
            JSONObject().apply {
                put("date", date)
                put("minute", now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE))
                put("mood", mood)
                if (note.isNotEmpty()) put("note", note)
                weather(context, now.timeInMillis)?.let { put("weather", it) }
            },
        )
        data.put("days", days)
        // Aparte y de golpe: si algo falla, el diario de antes sigue entero.
        val draft = File(context.filesDir, "journal.json.new")
        FileOutputStream(draft).use {
            it.write(data.toString().toByteArray())
            it.fd.sync()
        }
        if (!draft.renameTo(file)) throw IOException("journal.json")
    }

    /** El de esta hora, que deja preparado `widget_cities.dart`; `null` si no llega hasta aquí. */
    private fun weather(context: Context, now: Long): JSONObject? = try {
        val hours = JSONArray(File(context.filesDir, "diary_weather.json").readText())
        (0 until hours.length()).map { hours.getJSONObject(it) }
            .firstOrNull { now - it.getLong("time") in 0 until 3_600_000L }?.getJSONObject("weather")
    } catch (_: Exception) {
        null
    }

    companion object {
        private const val EXTRA_MOOD = "mood"

        fun intent(context: Context, slot: Int, mood: String): PendingIntent = PendingIntent.getBroadcast(
            context,
            // Uno por cara: Android los distingue por este número.
            slot,
            Intent(context, JournalTouch::class.java).putExtra(EXTRA_MOOD, mood)
                .addFlags(Intent.FLAG_RECEIVER_FOREGROUND),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}

/** «2026-12-24», con cifras latinas, como se guarda, sea cual sea el idioma del móvil. */
private fun dayKey(month: Calendar, day: Int) = String.format(
    Locale.ROOT, "%04d-%02d-%02d", month.get(Calendar.YEAR), month.get(Calendar.MONTH) + 1, day,
)

/** Dibuja lo que hay en `journal.json`, que escriben `diary_store.dart` y [JournalTouch]. */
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
    /** «24 dic», si no hay sitio. */
    private val shortDate = SimpleDateFormat("d MMM", locale).format(today.time).replace(".", "")

    private fun key(day: Int) = dayKey(today, day)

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

    /** Alto del paisaje en el último dibujo, en píxeles. */
    var scene = 0
        private set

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
        val free = h - faces - gap
        val column = (w - 2 * pad) / 7
        // Qué cabe: el mes; si no, los últimos siete días; en los estrechos, solo hoy. La cala lleva la
        // fecha y el tiempo debajo; si falta alto, solo la fecha.
        val titles = listOf(WidgetPainter.WEATHER_ROOM, 40f, 28f).map { it * density }
            .drop(if (scenes.hasWeather) 0 else 1)
        // Tres celdas de un móvil pequeño miden lo que dos de uno grande: las distingue el alto.
        val wide = column >= (if (heightDp >= 250) 22 else 24) * density
        // En el mes, no baja de un cuarto del alto.
        val whole = (free - max(titles[0], h * .25f)) / lines
        // Como si tuviera seis semanas y tiempo: que no cambie de forma de un día a otro.
        val month = wide && free - WidgetPainter.WEATHER_ROOM * density >= 6 * 20 * density
        val single = !month && !wide
        val least = (if (single) 28 else 20) * density
        val title = if (month) titles[0] else titles.firstOrNull { free - it >= least }
        val shown = if (month) lines else if (title != null) 1 else 0
        // Casillas de un número entero de puntos, con uno de separación.
        val room = when {
            month -> min(column, whole)
            single -> min(min(w - 2 * pad, 96 * density), free - (title ?: 0f))
            else -> min(column, free - (title ?: 0f))
        }
        val step = max(2, (room / dot).toInt()) * dot.toFloat()
        val side = step - dot
        // Lo que sobra a lo ancho se reparte entre las columnas.
        val across = max(step, floor(min(column, step * 2.2f) / dot) * dot)
        scene = max(0f, if (shown == 0) h - faces else free - step * shown).toInt()
        // El número va siempre. Si no hay sitio para los dos, el que sobra es el icono.
        val both = side >= 20 * density
        val roomy = side >= 27 * density
        val left = floor((w - (if (single) 0f else across * 6) - side) / 2)
        val top = floor(scene + gap)

        return scenes.page(w, h, scene, date, shortDate) { canvas ->
            // Sin el mes, hoy va al final; los de antes pueden ser del mes pasado.
            val span = if (month) 1..count else if (shown == 0) IntRange.EMPTY else if (single) now..now else now - 6..now
            for (number in span) {
                val at = if (month) start + number - 1 else number - span.first
                val x = left + at % 7 * across
                val y = top + at / 7 * step
                val other = (first.clone() as Calendar).apply { add(Calendar.DAY_OF_MONTH, number - 1) }
                val day = other.get(Calendar.DAY_OF_MONTH)
                val date = dayKey(other, day)
                val entry = days[date]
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
                } else if (number < now && since != null && date > since) {
                    canvas.round(x, y, side, scenes.panelDim)
                } else {
                    // Hoy, con el color del texto; lo que falta y lo anterior al diario, insinuado.
                    canvas.frame(x, y, side, if (number == now) scenes.panelInk else scenes.panelDim)
                }
                val color = mood?.ink ?: if (number == now) scenes.panelInk else scenes.panelSoft
                if (both) {
                    val inset = (if (roomy) 2f else 1.5f) * dot
                    // En el de un solo día, a su medida.
                    val size = if (single) max(9.5f * density, side * .26f) else 9.5f * density
                    scenes.number(canvas, day, x + inset, y + inset, color, size)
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
