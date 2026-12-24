package io.github.nesherben.cala

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import kotlin.math.min

/** El gato de Cala: al tocarlo juega, y arriba van la hora y el tiempo. */
class PetWidget : CalaWidget() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_TOUCH) return super.onReceive(context, intent)
        val app = context.applicationContext
        val pending = goAsync()
        // Una vez mimos y otra mariposa.
        val mood = 1 + taps++ % 2
        val turn = taps
        worker.execute {
            // Con muchos toques seguidos solo cuenta el último.
            if (turn == taps) draw(app, mood)
            // Hasta que esto acaba, Android no entrega el toque siguiente.
            pending.finish()
        }
        rest.removeCallbacksAndMessages(null)
        rest.postDelayed({
            worker.execute { if (turn == taps) draw(app, RESTING) }
        }, PLAY_MILLIS)
    }

    private fun draw(context: Context, mood: Int) = try {
        update(context, WidgetPins(context), mood)
    } catch (e: Exception) {
        Log.w("Cala", "Mascota sin actualizar", e)
    } catch (e: OutOfMemoryError) {
        Log.w("Cala", "Mascota sin memoria", e)
    }

    companion object {
        private const val ACTION_TOUCH = "io.github.nesherben.cala.TOUCH"
        private const val RESTING = 0

        /** Dos vueltas de las cuatro imágenes del juego, a 380 ms. */
        private const val PLAY_MILLIS = 3040L
        private val frames = listOf(R.id.pet_0, R.id.pet_1, R.id.pet_2, R.id.pet_3)

        @Volatile
        private var taps = 0
        private val rest = Handler(Looper.getMainLooper())

        fun update(context: Context, painters: WidgetPins, mood: Int = RESTING) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val still = Settings.Global.getFloat(
                context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f,
            ) == 0f
            for (id in manager.getAppWidgetIds(ComponentName(context, PetWidget::class.java))) {
                val painter = painters.of(id)
                val options = manager.getAppWidgetOptions(id)
                fun size(key: String) = options.getInt(key).let { if (it > 0) it else 160 }.toFloat()
                // En vertical: el ancho menor y el alto mayor.
                val images = painter.pet(
                    size(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH),
                    size(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT),
                    mood,
                )
                val playful = painter.hasPet
                val layout = if (mood == RESTING) R.layout.cala_pet else R.layout.cala_pet_play
                val views = RemoteViews(context.packageName, layout).apply {
                    // Sin animaciones, siempre la misma imagen: jugando, la del centro.
                    frames.forEachIndexed { i, view ->
                        setImageViewBitmap(view, images[if (still) min(mood, images.size - 1) else i % images.size])
                    }
                    setTextColor(R.id.pet_time, painter.clockColor)
                    // La letra del sistema no admite contorno: va sobre una placa lisa.
                    setInt(R.id.pet_time, "setBackgroundColor", painter.plateColor)
                    // Sin gato se ve el aviso o el widget normal, que ocupan ese sitio.
                    setViewVisibility(R.id.pet_time, if (playful) View.VISIBLE else View.GONE)
                    setContentDescription(R.id.pet_top, painter.description)
                    setContentDescription(
                        R.id.pet_frames,
                        if (playful) context.getString(R.string.pet_touch) else painter.description,
                    )
                    setOnClickPendingIntent(R.id.pet_top, openIntent(context, painter.pin))
                    setOnClickPendingIntent(
                        R.id.pet_frames,
                        if (playful) touchIntent(context) else openIntent(context, painter.pin),
                    )
                }
                manager.updateAppWidget(id, views)
            }
        }

        private fun touchIntent(context: Context) = PendingIntent.getBroadcast(
            context,
            1,
            Intent(context, PetWidget::class.java).setAction(ACTION_TOUCH)
                .addFlags(Intent.FLAG_RECEIVER_FOREGROUND),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}
