package io.github.nesherben.cala

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import android.view.View
import android.widget.RemoteViews

/**
 * El gato de Cala, con la hora y el tiempo arriba. Cada sitio que se toca es un juego: la
 * cabeza, el aire, el cuerpo y el suelo. Si se insiste, se cansa y se echa una siesta.
 */
class PetWidget : CalaWidget() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_TOUCH) return super.onReceive(context, intent)
        val app = context.applicationContext
        val pending = goAsync()
        val now = SystemClock.elapsedRealtime()
        // Recién dormido no se entera: los últimos toques de la tanda no lo despiertan.
        if (eager >= TIRED && now - last < DROWSY_MILLIS) return pending.finish()
        // Después, tocarlo lo despierta.
        eager = if (now - last > CALM_MILLIS || eager >= TIRED) 1 else eager + 1
        last = now
        val nap = eager >= TIRED
        val mood = if (nap) NAP else intent.getIntExtra(EXTRA_MOOD, 1).coerceIn(1, NAP - 1)
        val turn = ++taps
        worker.execute {
            // Con muchos toques seguidos solo cuenta el último.
            if (turn == taps) draw(app, mood)
            // Hasta que esto acaba, Android no entrega el toque siguiente.
            pending.finish()
        }
        rest.removeCallbacksAndMessages(null)
        rest.postDelayed({
            worker.execute { if (turn == taps) draw(app, RESTING) }
        }, if (nap) NAP_MILLIS else PLAY_MILLIS)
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
        private const val EXTRA_MOOD = "mood"

        /** Cuántos hay en la tira de `pet_strip.dart`, contando el reposo. */
        const val MOODS = 6
        private const val RESTING = 0
        private const val NAP = 5

        /** Toques seguidos que lo cansan, y cuánto rato sin tocarlo se le pasa. */
        private const val TIRED = 7
        private const val CALM_MILLIS = 8000L
        private const val NAP_MILLIS = 7000L
        private const val DROWSY_MILLIS = 2000L

        /** Dónde se toca, a qué juega y cómo se dice. */
        private val zones = listOf(
            Triple(R.id.pet_head, 1, R.string.pet_stroke),
            Triple(R.id.pet_sky, 2, R.string.pet_butterfly),
            Triple(R.id.pet_left, 2, 0),
            Triple(R.id.pet_right, 2, 0),
            Triple(R.id.pet_body, 3, R.string.pet_yarn),
            Triple(R.id.pet_ground, 4, R.string.pet_fish),
        )

        /** Dos vueltas de las cuatro imágenes del juego, a 380 ms. */
        private const val PLAY_MILLIS = 3040L
        private val frames = listOf(R.id.pet_0, R.id.pet_1, R.id.pet_2, R.id.pet_3)

        @Volatile
        private var taps = 0
        private var eager = 0
        private var last = 0L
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
                        setImageViewBitmap(view, images[if (still) (if (mood == RESTING) 0 else 1) % images.size else i % images.size])
                    }
                    setTextColor(R.id.pet_time, painter.clockColor)
                    // La letra del sistema no admite contorno: va sobre una placa lisa.
                    setInt(R.id.pet_time, "setBackgroundColor", painter.plateColor)
                    // Sin gato se ve el aviso o el widget normal, que ocupan ese sitio.
                    setViewVisibility(R.id.pet_time, if (playful) View.VISIBLE else View.GONE)
                    setContentDescription(R.id.pet_top, painter.description)
                    setContentDescription(
                        R.id.pet_frames,
                        if (playful) context.getString(R.string.pet_label) else painter.description,
                    )
                    setViewVisibility(R.id.pet_zones, if (playful) View.VISIBLE else View.GONE)
                    for ((view, game, name) in zones) {
                        setOnClickPendingIntent(view, touchIntent(context, game))
                        if (name != 0) setContentDescription(view, context.getString(name))
                    }
                    setOnClickPendingIntent(R.id.pet_top, openIntent(context, painter.pin))
                    setOnClickPendingIntent(R.id.pet_frames, openIntent(context, painter.pin))
                }
                manager.updateAppWidget(id, views)
            }
        }

        private fun touchIntent(context: Context, game: Int) = PendingIntent.getBroadcast(
            context,
            // Uno por juego: Android los distingue por este número.
            game,
            Intent(context, PetWidget::class.java).setAction(ACTION_TOUCH).putExtra(EXTRA_MOOD, game)
                .addFlags(Intent.FLAG_RECEIVER_FOREGROUND),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}
