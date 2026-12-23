package io.github.nesherben.cala

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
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
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import org.json.JSONArray
import org.json.JSONObject

/** Dibuja el widget entero en un mapa de bits, a la medida que pida el lanzador. */
class WidgetPainter(context: Context, private val now: Long) {
    private val folder = File(context.filesDir, "widget")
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
    private val staleText = index?.optString("staleText").orEmpty().ifEmpty { "Datos antiguos" }
    private val staleShort = index?.optString("staleShort").orEmpty().ifEmpty { "Antiguos" }

    /** Cuándo hay que volver a dibujar: hay zonas donde la hora empieza a y media. */
    val nextChange: Long?
        get() = hour?.let {
            val end = it.getLong("time") + 3_600_000
            if (staleFrom > now) min(end, staleFrom) else end
        }

    private val hours: List<JSONObject> =
        index?.getJSONArray("hours")?.let { a -> List(a.length()) { a.getJSONObject(it) } }
            ?: emptyList()
    private val current = hours.indexOfLast { it.getLong("time") <= now }
        .takeIf { it >= 0 && now < hours[it].getLong("time") + 3_600_000 } ?: -1
    private val hour = hours.getOrNull(current)

    private val message = when {
        index == null -> "Elige tu ciudad"
        hour == null -> "Abre Cala para actualizar"
        else -> null
    }

    val description: String = when {
        hour == null -> "Cala. $message"
        else -> "${index!!.getString("city")}, ${hour.getInt("temp")} grados" +
            if (stale) ". $staleText. Abre Cala para actualizar." else ", ${hour.getString("sky")}"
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

    private fun dp(v: Float) = v * density

    /** Con [detail] menor que 1 sale más pequeño y el lanzador lo amplía. */
    fun draw(widthDp: Float, heightDp: Float, detail: Float = 1f): Bitmap {
        density = screenDensity * detail
        val w = max(1, dp(widthDp).toInt())
        val h = max(1, dp(heightDp).toInt())
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(out)
        c.drawColor(back)
        if (hour == null) drawMessage(c, w, h) else drawWeather(c, hour, w, h, widthDp, heightDp)
        return rounded(out)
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
    ) {
        // Una sola fila llega a medir unos 110 dp según el lanzador.
        val tall = heightDp >= 130
        val next = heightDp >= 170 && widthDp >= 245
        // El crecimiento de la letra se limita para que quepa en la celda.
        val nextHeight = if (next) min(h * .42f, dp(38f) + textPaint(13f).fontSpacing * 1.9f) else 0f
        drawScene(c, now, w, (h - nextHeight).toInt())
        val pad = dp(12f)
        val sceneH = h - nextHeight

        val temp = now.getInt("temp")
        if (!tall) {
            val wide = widthDp >= 190
            val room = if (wide) w * .45f else w - pad * 2
            val pixel = min(dp(5f), min((h - dp(16f)) / 8f, room / temperatureDots(temp)))
                .toInt().coerceAtLeast(1)
            // Sin sitio para el nombre, el aviso va debajo de los dígitos.
            val small = textPaint(14f)
            val under = stale && !wide && pixel * 7 + dp(6f) + small.fontSpacing <= h - dp(6f)
            val top = (h - pixel * 7 - if (under) dp(6f) + small.fontSpacing else 0f) / 2f
            if (under) {
                val y = top + pixel * 7 + dp(6f) - small.ascent()
                label(c, staleShort, pad, y, w - pad * 2, small)
            } else if (stale && !wide) {
                drawMark(c, w, h)
            }
            val right = drawTemperature(c, temp, pad, top, pixel)
            if (wide) {
                val x = right + dp(12f)
                val city = textPaint(18f)
                val sky = textPaint(14f)
                val space = w - x - pad
                val total = city.fontSpacing + sky.fontSpacing
                if (total <= h - dp(4f)) {
                    val y = (h - total) / 2 - city.ascent()
                    label(c, index!!.getString("city"), x, y, space, city)
                    label(c, skyLine(now, space, sky), x, y + sky.fontSpacing, space, sky)
                } else {
                    val y = h / 2f - (city.ascent() + city.descent()) / 2
                    label(c, index!!.getString("city"), x, y, space, city)
                    if (stale) drawMark(c, w, h)
                }
            }
            return
        }

        val city = textPaint(18f)
        val sky = textPaint(14f)
        val room = w - pad * 2
        var y = dp(8f) - city.ascent()
        label(c, index!!.getString("city"), pad, y, room, city)
        y += sky.fontSpacing
        label(c, skyLine(now, room, sky), pad, y, room, sky)
        y += sky.descent() + dp(8f)
        val range = "Máx. ${now.getInt("max")}°  Mín. ${now.getInt("min")}°"
        val left = sceneH - y - sky.fontSpacing - dp(10f)
        val pixel = min(dp(5f), min(left / 7.5f, room / temperatureDots(temp))).toInt()
        if (pixel >= 1) {
            drawTemperature(c, temp, pad, y, pixel)
            if (next) {
                // Si no, el velero se cuela entre los números.
                val strip = sceneH - sky.fontSpacing - dp(6f)
                c.drawRect(0f, strip, w.toFloat(), sceneH, Paint().apply { color = back })
            }
            label(c, range, pad, sceneH - dp(8f) - sky.descent(), room, sky)
        }
        if (next) drawNext(c, w, h, nextHeight)
    }

    /** El cielo o, si los datos son viejos, de qué día son. */
    private fun skyLine(now: JSONObject, room: Float, paint: TextPaint) = when {
        !stale -> now.getString("sky")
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

    /** Recorta la escena alrededor del pueblo y la amplía sin suavizar. */
    private fun drawScene(c: Canvas, now: JSONObject, w: Int, h: Int) {
        val scene = BitmapFactory.decodeFile(
            File(folder, now.getString("image")).path,
            BitmapFactory.Options().apply { inScaled = false },
        ) ?: return
        val scale = max(
            1,
            ceil(max(w / scene.width.toDouble(), h / scene.height.toDouble())).toInt(),
        )
        val cw = min(scene.width, (w + scale - 1) / scale)
        val ch = min(scene.height, (h + scale - 1) / scale)
        val left = scene.width - cw
        // Desde justo encima de la linterna del faro hacia abajo.
        val top = 12.coerceIn(0, scene.height - ch)
        val paint = Paint().apply { isFilterBitmap = false }
        c.drawBitmap(
            scene,
            Rect(left, top, left + cw, top + ch),
            Rect(w - cw * scale, 0, w, ch * scale),
            paint,
        )
        scene.recycle()
    }

    /** Ancho de la temperatura en puntos de la letra. */
    private fun temperatureDots(temp: Int) =
        (if (temp < 0) 4 else 0) + abs(temp).toString().length * 6 + 4

    private fun drawTemperature(c: Canvas, temp: Int, left: Float, top: Float, s: Int): Float {
        // Sin decimales: si no, se ven costuras entre los puntos.
        val x = left.toInt().toFloat()
        val y = top.toInt().toFloat()
        val digits = index!!.getJSONArray("digits")
        val glyphs = buildList {
            if (temp < 0) add(index.getJSONArray("minus"))
            abs(temp).toString().forEach { add(digits.getJSONArray(it - '0')) }
            add(index.getJSONArray("degree"))
        }
        val paint = Paint()
        val edge = max(1, s / 4).toFloat()
        var end = x
        for (outline in listOf(true, false)) {
            paint.color = if (outline) back else ink
            var gx = x
            for (g in glyphs) {
                eachDot(g) { i, j ->
                    val px = gx + i * s
                    val py = y + j * s
                    if (outline) {
                        c.drawRect(px - edge, py - edge, px + s + edge * 2, py + s + edge * 2, paint)
                    } else {
                        c.drawRect(px, py, px + s, py + s, paint)
                    }
                }
                gx += (g.getString(0).length + 1) * s
            }
            end = gx - s
        }
        return end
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
            c.drawText("%02d h".format(item.getInt("hour")), center, y, text)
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
    private fun label(c: Canvas, text: String, x: Float, y: Float, room: Float, paint: TextPaint) {
        if (room <= 0) return
        val short = TextUtils.ellipsize(text, paint, room, TextUtils.TruncateAt.END).toString()
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = dp(3f)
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

    private companion object {
        /** El gato de la escena, para los avisos. */
        val CAT = listOf(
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
