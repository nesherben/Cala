package io.github.nesherben.cala

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapRegionDecoder
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Build
import android.text.TextPaint
import android.text.TextUtils
import java.io.File
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.ln
import kotlin.math.min
import kotlin.math.roundToInt
import org.json.JSONArray
import org.json.JSONObject

/** Dibuja el widget entero en un mapa de bits, a la medida que pida el lanzador. */
class WidgetPainter(private val context: Context, private val now: Long, pinned: String? = null) {
    /** La ciudad propia del widget; `null` si sigue a la de la aplicación. */
    val pin = pinned
    private val folder = File(context.filesDir, if (pin == null) "widget" else "widget_$pin")
    private val index: JSONObject? = try {
        JSONObject(File(folder, "index.json").readText())
    } catch (_: Exception) {
        null
    }
    /** Desde cuándo los datos son viejos. Un índice antiguo solo lo dice en su sello. */
    private val staleFrom: Long = index?.let { i ->
        i.optLong("staleFrom").takeIf { it > 0 }
            ?: i.optString("stamp").substringBefore('_').toLongOrNull()?.plus(24 * 3_600_000L)
    } ?: Long.MAX_VALUE
    private val stale = now >= staleFrom

    /** El día en que se descargaron, en el idioma de los demás textos y no en otro del móvil. */
    private val fetchedDay = SimpleDateFormat("EEEE", Locale.forLanguageTag(context.getString(R.string.language)))
        .format(Date(staleFrom - 24 * 3_600_000L))
    private val staleText = context.getString(R.string.stale_text, fetchedDay)
    private val staleShort = context.getString(R.string.stale_short, fetchedDay)
    private val city = index?.let {
        if (it.optBoolean("here")) context.getString(R.string.my_location) else it.getString("city")
    }.orEmpty()

    /** Cuándo hay que volver a dibujar: hay zonas donde la hora empieza a y media. */
    val nextChange: Long?
        get() = hour?.let {
            val end = it.getLong("time") + 3_600_000
            if (staleFrom > now) min(end, staleFrom) else end
        }

    private val hours: List<JSONObject> =
        // Un índice de una versión anterior no trae estos números.
        index?.takeIf { it.has("glyphs") }?.getJSONArray("hours")?.let { a -> List(a.length()) { a.getJSONObject(it) } }
            ?: emptyList()
    private val current = hours.indexOfLast { it.getLong("time") <= now }
        .takeIf { it >= 0 && now < hours[it].getLong("time") + 3_600_000 } ?: -1
    private val hour = hours.getOrNull(current)

    private val message = when {
        index == null -> context.getString(if (pin == null) R.string.choose_city else R.string.loading_city)
        hour == null -> context.getString(R.string.open_to_update)
        else -> null
    }

    val description: String = when {
        hour == null -> "Cala. $message"
        else -> {
            val temp = hour.getInt("temp")
            "$city, ${context.resources.getQuantityString(R.plurals.degrees, abs(temp), temp)}" +
                if (stale) ". $staleText. ${context.getString(R.string.open_to_update)}." else ", ${skyName(hour)}"
        }
    }

    private val colors = hour?.getJSONArray("colors")?.let { a -> IntArray(6) { a.getLong(it).toInt() } }
        ?: longArrayOf(0xFF231942, 0xFF5E3370, 0xFFB8476F, 0xFFF08A5D, 0xFFFFE2A8, 0xFFF08A5D)
            .map { it.toInt() }.toIntArray()
    private val back get() = colors[0]
    private val ink get() = colors[4]
    private val soft get() = colors[5]

    private val screenDensity = context.resources.displayMetrics.density
    private var density = screenDensity
    private val fontScale = context.resources.configuration.fontScale
    private val font = try {
        Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/CalaPixel-Regular.ttf")
    } catch (_: RuntimeException) {
        Typeface.MONOSPACE
    }
    private val screenRadius = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        context.resources.getDimension(android.R.dimen.system_app_widget_background_radius)
    } else {
        16 * screenDensity
    }

    /** Medidas de escena que han hecho falta, para que la aplicación las dibuje. */
    private val sizes = linkedSetOf<Pair<Int, Int>>()

    /** Lado de cada píxel de la escena: como en la aplicación, un número entero. */
    private val cell = max(1, (screenDensity * 1.74f).roundToInt())

    private fun dp(v: Float) = v * density

    /**
     * Anota las medidas junto a la carpeta de imágenes. La aplicación las lee al preparar
     * las siguientes. `true` si han cambiado.
     */
    fun saveSizes(): Boolean {
        val text = JSONArray(sizes.map { JSONArray(listOf(it.first, it.second)) }).toString()
        val file = File(folder.parentFile, "${folder.name}_sizes.json")
        if (sizes.isEmpty() || file.exists() && file.readText() == text) return false
        val draft = File(file.path + ".tmp")
        draft.writeText(text)
        return draft.renameTo(file)
    }

    /** Con [detail] menor que 1 sale más pequeño y el lanzador lo amplía. */
    fun draw(widthDp: Float, heightDp: Float, detail: Float = 1f, clock: Boolean = false): Bitmap {
        density = screenDensity * detail
        val w = max(1, dp(widthDp).toInt())
        val h = max(1, dp(heightDp).toInt())
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(out)
        c.drawColor(back)
        val next = heightDp >= 170 && widthDp >= 245
        // El crecimiento de la letra se limita para que quepa en la celda.
        val nextHeight = if (next) min(h * .42f, dp(38f) + textPaint(13f).fontSpacing * 1.9f) else 0f
        // También sin datos: así la primera descarga ya trae la imagen a medida.
        val pixel = cell * detail
        val size = ceil(w / pixel - .01f).toInt() to ceil((h - nextHeight).toInt() / pixel - .01f).toInt()
        sizes += size
        if (clock) {
            hour?.let {
                val shade = clockShade(w, h - nextHeight, widthDp, heightDp, detail)
                drawScene(c, it, w, (h - nextHeight).toInt(), size, pixel, shade)
            }
            drawClockLine(c, w, heightDp)
            drawClockDate(c, w, widthDp, heightDp, detail)
            if (next && hour != null) drawNext(c, w, h, nextHeight)
        } else if (hour == null) {
            drawMessage(c, w, h)
        } else {
            drawScene(c, hour, w, (h - nextHeight).toInt(), size, pixel)
            drawWeather(c, hour, w, h, widthDp, heightDp, nextHeight)
        }
        return rounded(out)
    }

    val clockColor get() = ink
    val plateColor get() = back

    /** La tira del gato de esta hora. Pasados los dos primeros días, la de una hora igual. */
    private val petHour: JSONObject? = hour?.let { now ->
        if (now.optString("pet") != "") return@let now
        hours.firstOrNull { it.optString("pet") != "" && it.getInt("hour") == now.getInt("hour") }
    }
    private val petStrip: String? = petHour?.getString("pet")

    /** Colores de la hora: fondo, casilla vacía, borde y texto. */
    val panel get() = back
    val panelDim get() = colors[1]
    val panelSoft get() = soft
    val panelInk get() = ink

    /** Si hay tiempo que enseñar bajo un título: uno de ayer no es «ahora». */
    val hasWeather get() = hour != null && !stale

    /** Lado de un punto de la escena, para que lo demás case con ella. */
    val dot get() = cell

    /** El número de una casilla, de [size] píxeles. No crece con la letra del sistema: no cabría. */
    fun number(c: Canvas, value: Int, x: Float, y: Float, color: Int, size: Float) {
        val text = textPaint(9f).apply {
            textSize = size
            this.color = color
        }
        // Las cifras no tienen la altura de los acentos: se arriman arriba.
        c.drawText("$value", x, y + text.textSize * .72f, text)
    }

    /** El número, en medio de una casilla pequeña y sin salirse de ella. */
    fun numberIn(c: Canvas, value: Int, x: Float, y: Float, side: Float, color: Int) {
        val text = textPaint(9f).apply {
            textSize = min(9.5f * screenDensity, side * .62f)
            this.color = color
        }
        val left = x + (side - text.measureText("$value")) / 2
        c.drawText("$value", left, y + (side + text.textSize * .62f) / 2, text)
    }

    /**
     * Como las pantallas de la aplicación: arriba, la cala de ahora con un título; debajo, un
     * panel liso que dibuja [body]. Si [long] no cabe, el título es [short].
     */
    fun page(w: Int, h: Int, scene: Int, long: String, short: String = long, body: (Canvas) -> Unit): Bitmap {
        density = screenDensity
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(out)
        c.drawColor(back)
        val pixel = cell.toFloat()
        val size = ceil(w / pixel - .01f).toInt() to ceil(scene / pixel - .01f).toInt()
        sizes += size
        hour?.let { drawScene(c, it, w, scene, size, pixel) }
        val text = textPaint(18f).apply { textSize = dp(18f) }
        // A la derecha va el reloj, que lo escribe Android. El borde del título cierra los
        // huecos entre palabras: por ellos asomaban las nubes, del color de la letra.
        val clock = dp(70f)
        val title = if (text.measureText(long) <= w - dp(12f) - clock) long else short
        // A la altura de ese reloj, que la pone `cala_journal.xml`.
        val row = dp(18f)
        label(c, title, dp(12f), centred(text, row), w - dp(12f) - clock, text, 5f)
        // Siempre debajo, y empieza donde el primer número de la fecha.
        if (hasWeather && scene >= dp(WEATHER_ROOM)) {
            val ink = Rect().also { text.getTextBounds(title, 0, title.length, it) }
            drawSmallWeather(c, dp(12f) + ink.left, dp(42f), notice = false)
        }
        body(c)
        return rounded(out)
    }

    /** Si hay gato. Tras [pet], si de verdad se ha podido dibujar. */
    var hasPet = petStrip != null
        private set

    /** Lo de la notificación, o `null` sin el tiempo de ahora. */
    fun notice(): WeatherNotice.Content? {
        val now = hour ?: return null
        val range = context.getString(R.string.max_min, now.getInt("max").toString(), now.getInt("min").toString())
        return WeatherNotice.Content(
            "${now.getInt("temp")}°${index!!.optString("unit")} · ${if (stale) staleText else skyName(now)}",
            "$city · $range",
            colors[2],
            NoticeCard.strip(
                context,
                window(now, NoticeCard.PICTURE, NoticeCard.LOW),
                "${now.getInt("temp")}° · ${if (stale) staleShort else skyName(now)}",
                "$city · $range",
                ink,
                back,
            ),
            // Con el alto máximo de una notificación caben las horas siguientes.
            draw(NoticeCard.WIDE, NoticeCard.TALL),
        )
    }

    /** Un trozo de la escena, sin nada escrito. */
    private fun window(now: JSONObject, widthDp: Float, heightDp: Float): Bitmap {
        density = screenDensity
        val w = dp(widthDp).roundToInt()
        val h = dp(heightDp).roundToInt()
        val size = ceil(w / cell.toFloat()).toInt() to ceil(h / cell.toFloat()).toInt()
        sizes += size
        return Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).also {
            drawScene(Canvas(it), now, w, h, size, cell.toFloat())
        }
    }

    /** Imágenes por fila y filas de la lámina del gato; `null` en las de antes, de una fila. */
    private val petGrid = index?.optJSONArray("petGrid")?.let { it.getInt(0) to it.getInt(1) }

    /** Si a esta hora el gato puede pedir algo: ni duerme ni hay tormenta. */
    val petAsks get() = hour?.optBoolean("asks") == true

    /** Si en reposo solo hace un gesto de vez en cuando. Va con su lámina, que puede ser de otro día. */
    val petCalm get() = petHour?.optBoolean("calm") == true

    /** Lo que viene al tocar el aire. */
    val petLure get() = when (petHour?.optString("lure")) {
        "firefly" -> R.string.pet_firefly
        "drop" -> R.string.pet_drop
        "flake" -> R.string.pet_flake
        else -> R.string.pet_butterfly
    }

    /** La lámina [name] o, si falta o está dañada, la de la hora más cercana. */
    private fun openPet(name: String, mood: Int): Pair<Bitmap, Int>? {
        val at = petHour!!.getLong("time")
        val others = hours.filter { it.has("pet") }.sortedBy { abs(it.getLong("time") - at) }.map { it.getString("pet") }
        for (one in (listOf(name) + others).distinct().take(NEAR)) {
            val row = try {
                petRow(one, mood)
            } catch (_: IOException) {
                null
            }
            if (row != null) return row
            broken = true
            File(folder, one).delete()
        }
        return null
    }

    /** La fila [mood] de la lámina y cuántas imágenes trae. Solo se lee esa: entera ocupa mucho. */
    private fun petRow(name: String, mood: Int): Pair<Bitmap, Int>? {
        val path = File(folder, name).path
        val plain = BitmapFactory.Options().apply { inScaled = false }
        val (frames, rows) = petGrid ?: return BitmapFactory.decodeFile(path, plain)?.let { strip ->
            // Recién actualizada la aplicación, la tira aún es la de antes: cuatro imágenes de
            // 4 a 5 por juego, en fila.
            val wide = max(1, strip.height * 4 / 5) * OLD_FRAMES
            val at = if (mood < strip.width / wide) mood else 0
            Bitmap.createBitmap(strip, at * wide, 0, min(wide, strip.width), strip.height) to OLD_FRAMES
        }
        val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, size)
        val tall = size.outHeight / rows
        if (tall <= 0) return null
        val top = (if (mood < rows) mood else 0) * tall
        val area = Rect(0, top, size.outWidth, top + tall)
        @Suppress("DEPRECATION")
        val reader = BitmapRegionDecoder.newInstance(path, false) ?: return null
        return try {
            reader.decodeRegion(area, plain)?.let { it to frames }
        } finally {
            reader.recycle()
        }
    }

    /**
     * Las imágenes del gato en la fila [mood], a su medida. Android no admite en un widget más
     * de pantalla y media de imágenes: si no caben todas, van salteadas y cada una dura más.
     */
    fun pet(widthDp: Float, heightDp: Float, mood: Int): List<Bitmap> {
        density = screenDensity
        val w = max(1, dp(widthDp).toInt())
        val h = max(1, dp(heightDp).toInt())
        val (row, frames) = petStrip?.let { openPet(it, mood) } ?: run {
            hasPet = false
            return listOf(draw(widthDp, heightDp))
        }
        val screen = context.resources.displayMetrics
        val room = (screen.widthPixels.toLong() * screen.heightPixels * 11 / 10 / (w.toLong() * h)).toInt()
        val step = (1..frames).first { frames % it == 0 && (frames / it <= room || it == frames) }
        val fw = row.width / frames
        // Un número entero de píxeles por punto, hasta cubrir el hueco.
        val dot = max(ceil(w / fw.toFloat()), ceil(h / row.height.toFloat()))
        // Por la izquierda se recorta poco: ahí están el cuenco y el bocadillo.
        val left = (w - fw * dot) / 4
        // Lo que sobre se quita, a partes iguales, del cielo y de la roca.
        val top = (h - row.height * dot) / 2
        val sharp = Paint().apply { isFilterBitmap = false }
        val images = List(frames / step) { i ->
            val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val c = Canvas(out)
            val x = i * step * fw
            c.drawBitmap(
                row,
                Rect(x, 0, x + fw, row.height),
                RectF(left, top, left + fw * dot, top + row.height * dot),
                sharp,
            )
            drawSmallWeather(c, dp(12f), dp(18.5f), notice = true)
            rounded(out)
        }
        // La misma imagen repetida no ocupa más.
        return List(frames) { images[it / step] }
    }

    /** Dónde escribir para que los números queden centrados en [middle]. */
    private fun centred(paint: TextPaint, middle: Float): Float {
        val ink = Rect().also { paint.getTextBounds("0", 0, 1, it) }
        return middle - ink.exactCenterY()
    }

    /** En pequeño: el icono del cielo y los grados, centrados en [middle]. Con [notice], también si son viejos. */
    private fun drawSmallWeather(c: Canvas, left: Float, middle: Float, notice: Boolean) {
        val now = hour ?: return
        val dot = drawSkyIcon(c, now, left, middle)
        val x = left.toInt().toFloat()
        val text = textPaint(16f).apply { textSize = dp(16f) }
        val temp = "${now.getInt("temp")}"
        val at = x + dot * 9 + dp(5f)
        val base = centred(text, middle)
        label(c, "$temp°", at, base, dp(80f), text)
        val letter = textPaint(8f).apply { textSize = dp(8f) }
        label(c, index!!.optString("unit"), at + text.measureText(temp), base + dp(1f), dp(20f), letter)
        if (stale && notice) {
            val small = textPaint(12f).apply { textSize = dp(12f) }
            label(c, staleShort, x, middle + dot * 4.5f + dp(16f), c.width - x * 2, small)
        }
    }

    /** El cielo de esa hora, de 9×9 puntos y con contorno, centrado en [middle]. Devuelve el lado de cada punto. */
    private fun drawSkyIcon(c: Canvas, now: JSONObject, left: Float, middle: Float): Float {
        val icon = index!!.getJSONObject("icons").getJSONArray(now.getString("kind"))
        val dot = max(1f, (dp(18f) / 9).toInt().toFloat())
        // Sin decimales: si no, se ven costuras entre los puntos.
        val x = left.toInt().toFloat()
        // Por lo dibujado: algunos no llegan a los bordes.
        var first = 9
        var last = 0
        eachDot(icon) { _, j ->
            first = min(first, j)
            last = max(last, j)
        }
        val y = (middle - (first + last + 1) * dot / 2).roundToInt().toFloat()
        val paint = Paint()
        for (outline in listOf(true, false)) {
            paint.color = if (outline) back else ink
            eachDot(icon) { i, j ->
                val px = x + i * dot
                val py = y + j * dot
                val edge = if (outline) dot else 0f
                c.drawRect(px - edge, py - edge, px + dot + edge, py + dot + edge, paint)
            }
        }
        return dot
    }

    /**
     * Dónde van la hora y la fecha, en píxeles de pantalla: la hora la escribe el lanzador
     * encima de la imagen.
     */
    fun clockBox(widthDp: Float, heightDp: Float): ClockBox {
        density = screenDensity
        val next = heightDp >= 170 && widthDp >= 245 && hour != null
        val low = heightDp < 130
        // Bajo la hora queda sitio para la fecha y, si las hay, las próximas horas.
        val below = if (next) heightDp * .42f else 0f
        val top = clockTop(heightDp)
        val date = if (heightDp >= 84) min(16f, heightDp * .15f) else 0f
        val space = heightDp - below - top - date * 1.3f - 8f
        // «00:00» mide unas 3,1 veces el alto de la letra.
        val time = min(min(space / 1.15f, if (low) 54f else 60f), (widthDp - 24f) / 3.1f)
        val used = time * 1.15f + date * 1.3f
        val y = if (low) top + (heightDp - top - used - 6f).coerceAtLeast(0f) / 2 else top
        // Sobre un borde de punto de la escena, para que la rejilla case con ella.
        fun snap(v: Float) = (v / cell).roundToInt() * cell
        return ClockBox(snap(dp(12f)), snap(dp(y)), dp(time), dp(date))
    }

    /** Líneas del color del fondo entre punto y punto, del tamaño de los números. */
    fun clockGrid(box: ClockBox): Bitmap {
        val w = max(1, (box.time * 3.05f).toInt())
        val h = max(1, (box.time * 1.2f).toInt())
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val line = max(1, cell / 5).toFloat()
        val paint = Paint().apply {
            color = back
            alpha = 120
        }
        val c = Canvas(out)
        for (x in 0 until w step cell) c.drawRect(x.toFloat(), 0f, x + line, h.toFloat(), paint)
        for (y in 0 until h step cell) c.drawRect(0f, y.toFloat(), w.toFloat(), y + line, paint)
        return out
    }

    /** Sin sitio para la línea del tiempo, la hora ocupa todo el alto. */
    private fun clockTop(heightDp: Float) = if (heightDp >= 60) 28f else 4f

    /** Encima de la hora: el cielo, los grados y la ciudad, o qué hay que hacer. */
    private fun drawClockLine(c: Canvas, w: Int, heightDp: Float) {
        if (clockTop(heightDp) < 20) return
        // Sin crecer con la letra del sistema: el hueco es fijo.
        val paint = textPaint(16f).apply { textSize = dp(16f) }
        val text = when {
            hour == null -> message!!
            else -> "${hour.getInt("temp")}°  ${if (stale) staleShort else city}"
        }
        val y = dp(8f) - paint.ascent()
        // Un cielo de ayer no es el de ahora.
        val x = if (hour == null || stale) dp(12f) else {
            dp(12f) + drawSkyIcon(c, hour, dp(12f), y - centred(paint, 0f)) * 9 + dp(6f)
        }
        label(c, text, x, y, w - x - dp(12f), paint)
        if (hour == null) return
        // La unidad, en pequeño debajo del grado.
        val letter = textPaint(8f).apply { textSize = dp(8f) }
        val under = x + paint.measureText("${hour.getInt("temp")}")
        label(c, index!!.optString("unit"), under, y + dp(1f), w - under, letter)
    }

    /**
     * Cuánto se oscurece la escena tras los números, de 0 a 1 en cada punto de pantalla: no
     * tienen contorno, y el sol, la luna y las nubes son de su mismo color. En los anchos,
     * solo por la izquierda.
     */
    private fun clockShade(w: Int, h: Float, widthDp: Float, heightDp: Float, detail: Float): (Float, Float) -> Float {
        if (widthDp >= 245) return { x, _ -> ((w * .72f - x) / (w * .3f)).coerceIn(0f, 1f) }
        val box = clockBox(widthDp, heightDp)
        density = screenDensity * detail
        val top = box.top * detail
        val bottom = min(h, top + (box.time * 1.2f + box.date * 1.5f) * detail)
        val fade = dp(14f)
        return { _, y -> (min(y - top + fade, bottom + fade - y) / fade).coerceIn(0f, 1f) }
    }

    /** Baja hacia los tonos de [DIMMED], en trama: sin degradados ni colores de fuera. */
    private fun dim(scene: Bitmap, amount: (Int, Int) -> Float) {
        val w = scene.width
        val dots = IntArray(w * scene.height)
        scene.getPixels(dots, 0, w, 0, 0, w, scene.height)
        for (p in dots.indices) {
            val tone = (1..4).firstOrNull { colors[it] == dots[p] } ?: continue
            val x = p % w
            val y = p / w
            val aim = tone + (DIMMED[tone] - tone) * amount(x, y)
            dots[p] = colors[(aim + (BAYER[y % 4 * 4 + x % 4] + .5f) / 16).toInt().coerceAtMost(tone)]
        }
        scene.setPixels(dots, 0, w, 0, 0, w, scene.height)
    }

    /**
     * Bajo la hora, la fecha. Va en la imagen y no en un `TextClock`: así lleva la letra y el
     * idioma de la aplicación. La cambia la alarma de medianoche.
     */
    private fun drawClockDate(c: Canvas, w: Int, widthDp: Float, heightDp: Float, detail: Float) {
        val box = clockBox(widthDp, heightDp)
        density = screenDensity * detail
        if (box.date <= 0) return
        val locale = Locale.forLanguageTag(context.getString(R.string.language))
        val date = SimpleDateFormat("EEE d MMM", locale).format(Date(now)).replace(".", "")
            .replaceFirstChar { it.titlecase(locale) }
        val paint = textPaint(16f).apply { textSize = box.date * detail }
        val y = (box.top + box.time * 1.18f) * detail - paint.ascent()
        label(c, date, dp(12f), y, w - dp(24f), paint)
    }

    private fun drawMessage(c: Canvas, w: Int, h: Int) {
        val text = textPaint(16f, w * .5f)
        val layout = android.text.StaticLayout.Builder
            .obtain(message!!, 0, message.length, text, (w - dp(20f)).toInt().coerceAtLeast(1))
            .setAlignment(android.text.Layout.Alignment.ALIGN_CENTER)
            .setMaxLines(max(1, (h / (text.fontSpacing)).toInt()))
            .setEllipsize(TextUtils.TruncateAt.END)
            .build()
        text.color = ink
        val dot = dp(3f).toInt().coerceAtLeast(1)
        val gap = dp(8f)
        val catHeight = CAT.size * dot + gap
        val cat = layout.height + catHeight + dp(16f) <= h
        val top = (h - layout.height - if (cat) catHeight else 0f) / 2f
        if (cat) {
            val paint = Paint().apply { color = ink }
            val left = (w - CAT[0].length * dot) / 2
            CAT.forEachIndexed { j, row ->
                row.forEachIndexed { i, v ->
                    val x = (left + i * dot).toFloat()
                    val y = top.toInt() + (j * dot).toFloat()
                    if (v == '#') c.drawRect(x, y, x + dot, y + dot, paint)
                }
            }
        }
        c.save()
        c.translate(dp(10f), top + if (cat) catHeight else 0f)
        layout.draw(c)
        c.restore()
    }

    private fun drawWeather(
        c: Canvas,
        now: JSONObject,
        w: Int,
        h: Int,
        widthDp: Float,
        heightDp: Float,
        nextHeight: Float,
    ) {
        // Una sola fila llega a medir unos 110 dp según el lanzador.
        val tall = heightDp >= 130
        val next = nextHeight > 0
        val pad = dp(12f)
        val sceneH = h - nextHeight

        val temp = now.getInt("temp")
        if (!tall) {
            val wide = widthDp >= 190
            // Sin tapar el astro, que sale a la derecha.
            val room = if (wide) w * .45f else (w - pad * 2) * .66f
            val digits = temperature(temp, min(dp(48f), h - dp(16f)), room)
            // Sin sitio para el nombre, el aviso va debajo de los dígitos.
            val small = textPaint(14f)
            val under = stale && !wide && digits.height + dp(6f) + small.fontSpacing <= h - dp(6f)
            val top = (h - digits.height - if (under) dp(6f) + small.fontSpacing else 0f) / 2f
            if (under) {
                val y = top + digits.height + dp(6f) - small.ascent()
                label(c, staleShort, pad, y, w - pad * 2, small)
            } else if (stale && !wide) {
                drawMark(c, w, h)
            }
            val right = drawTemperature(c, digits, pad, top)
            if (wide) {
                val x = right + dp(12f)
                val city = textPaint(18f)
                val sky = textPaint(14f)
                val space = w - x - pad
                val total = city.fontSpacing + sky.fontSpacing
                if (total <= h - dp(4f)) {
                    val y = (h - total) / 2 - city.ascent()
                    label(c, this.city, x, y, space, city)
                    label(c, skyLine(now, space, sky), x, y + sky.fontSpacing, space, sky)
                } else {
                    val y = h / 2f - (city.ascent() + city.descent()) / 2
                    label(c, this.city, x, y, space, city)
                    if (stale) drawMark(c, w, h)
                }
            }
            return
        }

        val city = textPaint(18f)
        val sky = textPaint(14f)
        val room = w - pad * 2
        var y = dp(8f) - city.ascent()
        label(c, this.city, pad, y, room, city)
        y += sky.fontSpacing
        label(c, skyLine(now, room, sky), pad, y, room, sky)
        y += sky.descent() + dp(8f)
        val range = context.getString(R.string.max_min, now.getInt("max").toString(), now.getInt("min").toString())
        val left = sceneH - y - sky.fontSpacing - dp(10f)
        if (left >= dp(14f)) {
            drawTemperature(c, temperature(temp, min(dp(56f), left), room * .66f), pad, y)
            label(c, range, pad, sceneH - dp(8f) - sky.descent(), room, sky)
        }
        if (next) drawNext(c, w, h, nextHeight)
    }

    private fun skyName(hour: JSONObject) = context.getString(
        when (hour.getString("kind")) {
            "clear", "moon" -> R.string.sky_clear
            "partly" -> R.string.sky_partly
            "fog" -> R.string.sky_fog
            "rain" -> R.string.sky_rain
            "lightRain" -> R.string.sky_light_rain
            "heavyRain" -> R.string.sky_heavy_rain
            "snow" -> R.string.sky_snow
            "storm" -> R.string.sky_storm
            else -> R.string.sky_cloudy
        },
    )

    /** El cielo o, si los datos son viejos, de qué día son. */
    private fun skyLine(now: JSONObject, room: Float, paint: TextPaint) = when {
        !stale -> skyName(now)
        paint.measureText(staleText) <= room -> staleText
        else -> staleShort
    }

    /** Aviso de datos viejos donde no cabe ningún texto. */
    private fun drawMark(c: Canvas, w: Int, h: Int) {
        val x = w - dp(18f)
        val y = h / 2f - dp(3f)
        val edge = dp(2f)
        val paint = Paint().apply { color = back }
        c.drawRect(x - edge, y - edge, x + dp(6f) + edge, y + dp(6f) + edge, paint)
        paint.color = ink
        c.drawRect(x, y, x + dp(6f), y + dp(6f), paint)
    }

    /** Si faltaba alguna imagen o estaba dañada: hay que rehacerlas. */
    var broken = false
        private set

    /** La imagen de [hour] a la medida [exact] o, si no la hay, la de forma más parecida. */
    private fun open(hour: JSONObject, exact: String, shape: Float, mutable: Boolean): Pair<String, Bitmap>? {
        val images = hour.getJSONObject("images")
        val names = images.keys().asSequence().sortedBy {
            if (it == exact) -1f else abs(ln(it.substringBefore('x').toFloat() / it.substringAfter('x').toFloat()) - shape)
        }
        for (name in names) {
            val file = File(folder, images.getString(name))
            val options = BitmapFactory.Options().apply {
                inScaled = false
                inMutable = mutable
            }
            BitmapFactory.decodeFile(file.path, options)?.let { return name to it }
            broken = true
            // Dañada: sin ella, la aplicación sabe que falta.
            file.delete()
        }
        return null
    }

    /**
     * Pone la escena compuesta para esta medida. Si el widget acaba de cambiar de tamaño y
     * aún no existe, la de forma más parecida, ajustada hasta cubrirlo.
     */
    private fun drawScene(
        c: Canvas,
        now: JSONObject,
        w: Int,
        h: Int,
        size: Pair<Int, Int>,
        pixel: Float,
        shade: ((Float, Float) -> Float)? = null,
    ) {
        val exact = "${size.first}x${size.second}"
        val shape = ln(w / h.toFloat())
        // Si falta la de esta hora, la de la más cercana: nunca sin fondo.
        val (name, scene) = hours.sortedBy { abs(it.getLong("time") - now.getLong("time")) }.asSequence()
            .take(NEAR).firstNotNullOfOrNull { open(it, exact, shape, shade != null) } ?: return
        val scale = if (name == exact) {
            pixel
        } else {
            max(w / scene.width.toFloat(), h / scene.height.toFloat())
        }
        // Lo que sobre se quita del cielo y de la izquierda: el pueblo queda entero.
        val left = if (name == exact) 0f else w - scene.width * scale
        val top = if (name == exact) 0f else h - scene.height * scale
        if (shade != null) dim(scene) { x, y -> shade(left + (x + .5f) * scale, top + (y + .5f) * scale) }
        c.save()
        c.clipRect(0, 0, w, h)
        c.drawBitmap(
            scene,
            null,
            RectF(left, top, left + scene.width * scale, top + scene.height * scale),
            Paint().apply { isFilterBitmap = false },
        )
        c.restore()
        scene.recycle()
    }

    private class Digits(val glyphs: List<JSONArray>, val gap: Int, val dot: Float) {
        val height = glyphs[0].length() * dot
        val width = (glyphs.sumOf { it.getString(0).length + gap } - gap) * dot
    }

    /**
     * Los números de la aplicación, con puntos del tamaño de la escena, en el mayor alto que
     * quepa.
     */
    private fun temperature(temp: Int, height: Float, room: Float): Digits {
        val all = index!!.getJSONObject("glyphs")
        val dot = cell * density / screenDensity
        val options = all.keys().asSequence().map { it.toInt() }.sortedDescending().map { size ->
            val set = all.getJSONObject("$size")
            Digits("$temp°".map { set.getJSONArray("$it") }, max(1, (size * .07f).roundToInt()), dot)
        }
        return options.firstOrNull { it.height <= height && it.width <= room } ?: options.last()
    }

    private fun drawTemperature(c: Canvas, digits: Digits, left: Float, top: Float): Float {
        // Sin decimales: si no, se ven costuras entre los puntos.
        val x = left.toInt().toFloat()
        val y = top.toInt().toFloat()
        val s = digits.dot
        val paint = Paint()
        for (outline in listOf(true, false)) {
            paint.color = if (outline) back else ink
            var gx = x
            for (g in digits.glyphs) {
                eachDot(g) { i, j ->
                    val px = gx + i * s
                    val py = y + j * s
                    if (outline) {
                        c.drawRect(px - s, py - s, px + s * 2, py + s * 2, paint)
                    } else {
                        c.drawRect(px, py, px + s, py + s, paint)
                    }
                }
                gx += (g.getString(0).length + digits.gap) * s
            }
        }
        return x + digits.width
    }

    private fun drawNext(c: Canvas, w: Int, h: Int, height: Float) {
        val top = h - height
        val solid = Paint().apply { color = back }
        c.drawRect(0f, top, w.toFloat(), h.toFloat(), solid)
        val columns = (w / dp(48f)).toInt().coerceIn(4, 8)
        val step = w / columns.toFloat()
        val icons = index!!.getJSONObject("icons")
        val dot = max(1, (dp(20f) / 9).toInt())
        for (n in 0 until columns) {
            val item = hours.getOrNull(current + 1 + n) ?: break
            val center = step * (n + .5f)
            val text = textPaint(13f)
            text.textAlign = Paint.Align.CENTER
            val gap = (height - text.fontSpacing * 2 - dot * 9) / 4
            var y = top + gap - text.ascent()
            text.color = soft
            c.drawText("%02d h".format(Locale.ROOT, item.getInt("hour")), center, y, text)
            y += text.descent() + gap
            solid.color = ink
            val left = (center - dot * 4.5f).toInt()
            val iconTop = y.toInt()
            eachDot(icons.getJSONArray(item.getString("kind"))) { i, j ->
                c.drawRect(
                    (left + i * dot).toFloat(),
                    (iconTop + j * dot).toFloat(),
                    (left + (i + 1) * dot).toFloat(),
                    (iconTop + (j + 1) * dot).toFloat(),
                    solid,
                )
            }
            y += dot * 9 + gap - text.ascent()
            text.color = ink
            c.drawText("${item.getInt("temp")}°", center, y, text)
        }
    }

    private inline fun eachDot(rows: JSONArray, action: (Int, Int) -> Unit) {
        for (j in 0 until rows.length()) {
            rows.getString(j).forEachIndexed { i, v -> if (v == '#' || v == '1') action(i, j) }
        }
    }

    private fun textPaint(sp: Float, limit: Float = Float.MAX_VALUE) =
        TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = font
            // `density` a secas sería la del propio TextPaint, que vale 1.
            textSize = min(dp(sp) * fontScale.coerceAtMost(1.5f), limit)
        }

    /** Texto claro con contorno oscuro, legible sobre cualquier parte. */
    private fun label(c: Canvas, text: String, x: Float, y: Float, room: Float, paint: TextPaint, rim: Float = 3f) {
        if (room <= 0) return
        val short = TextUtils.ellipsize(text, paint, room, TextUtils.TruncateAt.END).toString()
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = dp(rim)
        paint.strokeJoin = Paint.Join.MITER
        paint.color = back
        c.drawText(short, x, y, paint)
        paint.style = Paint.Style.FILL
        paint.color = ink
        c.drawText(short, x, y, paint)
    }

    private fun rounded(source: Bitmap): Bitmap {
        val out = Bitmap.createBitmap(source.width, source.height, Bitmap.Config.ARGB_8888)
        val c = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK }
        c.drawRoundRect(
            RectF(0f, 0f, source.width.toFloat(), source.height.toFloat()),
            screenRadius * density / screenDensity,
            screenRadius * density / screenDensity,
            paint,
        )
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        c.drawBitmap(source, 0f, 0f, paint)
        source.recycle()
        return out
    }

    companion object {
        /** Alto, en dp, que piden el título de [page] y el tiempo debajo. */
        const val WEATHER_ROOM = 56f

        /** La trama de la escena, de 4 en 4. */
        private val BAYER = intArrayOf(0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5)

        /** En qué queda cada tono tras los números: ninguno se acerca al de la letra. */
        private val DIMMED = floatArrayOf(0f, .75f, 1f, 1.4f, 1.9f)

        /** En cuántas horas se busca una imagen si faltan. */
        private const val NEAR = 12

        /** Imágenes por juego en las tiras de antes de la 1.17.0. */
        private const val OLD_FRAMES = 4

        /** El gato de la escena, para los avisos. */
        private val CAT = listOf(
            ".#...#......",
            ".##.##......",
            ".#####......",
            ".#####......",
            "..###.....##",
            "..####.....#",
            ".######....#",
            ".#######..##",
            ".#######.##.",
            ".#########..",
        )
    }
}

/** Margen, altura y tamaños de letra del reloj, en píxeles. Sin sitio para la fecha, 0. */
class ClockBox(val left: Int, val top: Int, val time: Float, val date: Float)
