package io.github.nesherben.cala

import android.app.Notification
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Build
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.widget.RemoteViews
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Las notificaciones de Cala, dibujadas enteras: la escena de lado a lado y encima, con la letra
 * de la aplicación, lo que pasa. Android solo pone su línea de arriba, con el icono y el nombre,
 * y no deja quitarla desde Android 12.
 */
object NoticeCard {
    /** Lo que mide por dentro una notificación plegada y una desplegada. */
    const val LOW_WIDE = 272f
    const val LOW = 50f
    const val WIDE = 312f
    const val TALL = 172f

    /** Ancho del trozo de escena de la plegada. */
    const val PICTURE = 84f

    /** [title] y [text] van también sin dibujar: los leen el reloj, el coche y TalkBack. */
    fun put(context: Context, builder: Notification.Builder, title: String, text: String, small: Bitmap, big: Bitmap) {
        builder.setContentTitle(title).setContentText(text)
        val low = view(context, small, "$title. $text")
        val tall = view(context, big, "$title. $text")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            builder.setCustomContentView(low).setCustomBigContentView(tall)
        } else {
            @Suppress("DEPRECATION")
            builder.setContent(low)
        }
    }

    private fun view(context: Context, image: Bitmap, description: String) =
        RemoteViews(context.packageName, R.layout.cala_notice).apply {
            setImageViewBitmap(R.id.notice, image)
            setContentDescription(R.id.notice, description)
        }

    /** Desplegada: la [scene] de lo que viene, con el aviso escrito en el cielo. */
    fun card(context: Context, scene: Bitmap, title: String, text: String, ink: Int, back: Int): Bitmap {
        val d = context.resources.displayMetrics.density
        val w = (WIDE * d).roundToInt()
        val h = w * scene.height / scene.width
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(out)
        c.drawBitmap(scene, null, Rect(0, 0, w, h), Paint())
        val side = 14 * d
        val room = w - 2 * side
        val blocks = listOf(lines(context, title, 19f, 2, room), lines(context, text, 14f, 3, room))
        write(c, blocks, side, 12 * d, 2 * d, ink, back, 4 * d)
        return rounded(context, out)
    }

    /**
     * Plegada: a la izquierda, lo que pasa sobre un fondo liso, que en una línea es lo que se lee
     * de un vistazo; a la derecha, un trozo de la escena con Cala.
     */
    fun strip(context: Context, scene: Bitmap, title: String, text: String?, ink: Int, back: Int): Bitmap {
        val d = context.resources.displayMetrics.density
        val w = (LOW_WIDE * d).roundToInt()
        val h = (LOW * d).roundToInt()
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(out)
        c.drawColor(back)
        val left = w - (PICTURE * d).roundToInt()
        c.drawBitmap(scene, null, Rect(left, 0, w, h), Paint())
        val room = left - 22 * d
        val blocks = if (text == null) {
            listOf(lines(context, title, 15f, 2, room))
        } else {
            listOf(lines(context, title, 16f, 1, room), lines(context, text, 12f, 1, room))
        }
        write(c, blocks, 16 * d, max(0f, (h - tall(blocks, d)) / 2), 2 * d, ink, back, 0f)
        return rounded(context, out)
    }

    private fun lines(context: Context, value: String, size: Float, most: Int, room: Float): StaticLayout {
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = try {
                Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/CalaPixel-Regular.ttf")
            } catch (_: RuntimeException) {
                Typeface.MONOSPACE
            }
            // Con la letra grande crece lo que cabe; el texto entero lo tiene TalkBack.
            textSize = size * context.resources.displayMetrics.density *
                context.resources.configuration.fontScale.coerceIn(1f, 1.2f)
        }
        return StaticLayout.Builder.obtain(value, 0, value.length, paint, room.toInt())
            .setMaxLines(most).setEllipsize(TextUtils.TruncateAt.END).setIncludePad(false).build()
    }

    private fun tall(blocks: List<StaticLayout>, d: Float) =
        blocks.sumOf { it.height } + 2 * d * (blocks.size - 1)

    /** Letra clara; con [rim], además, un contorno oscuro que la separa de la escena. */
    private fun write(c: Canvas, blocks: List<StaticLayout>, x: Float, top: Float, gap: Float, ink: Int, back: Int, rim: Float) {
        var y = top
        for (b in blocks) {
            c.save()
            c.translate(x, y)
            if (rim > 0) {
                b.paint.style = Paint.Style.STROKE
                b.paint.strokeWidth = rim
                b.paint.strokeJoin = Paint.Join.MITER
                b.paint.color = back
                b.draw(c)
            }
            b.paint.style = Paint.Style.FILL
            b.paint.color = ink
            b.draw(c)
            c.restore()
            y += b.height + gap
        }
    }

    /** Con las esquinas de los widgets. */
    private fun rounded(context: Context, source: Bitmap): Bitmap {
        val radius = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.resources.getDimension(android.R.dimen.system_app_widget_background_radius)
        } else {
            16 * context.resources.displayMetrics.density
        }
        val out = Bitmap.createBitmap(source.width, source.height, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP)
        }
        Canvas(out).drawRoundRect(
            RectF(0f, 0f, source.width.toFloat(), source.height.toFloat()), radius, radius, paint,
        )
        return out
    }
}
