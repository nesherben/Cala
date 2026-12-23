package io.github.nesherben.cala

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.util.SizeF
import android.widget.RemoteViews
import java.util.concurrent.Executors
import kotlin.math.min
import kotlin.math.sqrt

/**
 * Widget de inicio. Enseña la hora actual de la previsión que dejó guardada la
 * aplicación: ni arranca Flutter ni se conecta.
 */
class CalaWidget : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_HOUR, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED ->
                redraw(context)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        redraw(context)

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = redraw(context)

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java).cancel(hourIntent(context))
    }

    /** Dibujar lleva su tiempo: fuera del hilo principal, sin que Android lo corte. */
    private fun redraw(context: Context) {
        val pending = goAsync()
        updateAll(context.applicationContext) { pending.finish() }
    }

    companion object {
        private const val ACTION_HOUR = "io.github.nesherben.cala.HOUR"
        private const val HOUR = 3_600_000L
        private val worker = Executors.newSingleThreadExecutor()

        fun updateAll(context: Context, done: () -> Unit) {
            worker.execute {
                try {
                    val manager = AppWidgetManager.getInstance(context)
                    val ids = manager
                        ?.getAppWidgetIds(ComponentName(context, CalaWidget::class.java))
                    if (ids != null && ids.isNotEmpty()) {
                        val painter = WidgetPainter(context, System.currentTimeMillis())
                        ids.forEach { show(context, manager, it, painter) }
                        painter.saveSizes()
                        schedule(context, painter.nextChange)
                    }
                } catch (e: Exception) {
                    Log.w("Cala", "Widget sin actualizar", e)
                } catch (e: OutOfMemoryError) {
                    // También puede pasar con la aplicación abierta: no debe cerrarla.
                    Log.w("Cala", "Widget sin memoria", e)
                } finally {
                    done()
                }
            }
        }

        private fun show(
            context: Context,
            manager: AppWidgetManager,
            id: Int,
            painter: WidgetPainter,
        ) {
            val options = manager.getAppWidgetOptions(id)
            try {
                manager.updateAppWidget(id, views(context, options, painter, 1f))
            } catch (e: IllegalArgumentException) {
                // El lanzador pide más de lo que Android deja enviar.
                Log.w("Cala", "Widget demasiado grande", e)
                manager.updateAppWidget(id, views(context, options, painter, .25f))
            } catch (e: OutOfMemoryError) {
                Log.w("Cala", "Widget sin memoria", e)
                manager.updateAppWidget(id, views(context, options, painter, .25f))
            }
        }

        private fun views(
            context: Context,
            options: Bundle,
            painter: WidgetPainter,
            share: Float,
        ): RemoteViews {
            val screen = context.resources.displayMetrics
            // Android admite 1,5 pantallas en total; aquí, como mucho una.
            val budget = screen.widthPixels.toFloat() * screen.heightPixels * share
            fun detail(sizes: List<Pair<Float, Float>>): Float {
                val total = sizes.fold(0f) { sum, s -> sum + s.first * s.second }
                return min(1f, sqrt(budget / (total * screen.density * screen.density)))
            }

            fun view(width: Float, height: Float, detail: Float) =
                RemoteViews(context.packageName, R.layout.cala_widget).apply {
                    setImageViewBitmap(
                        android.R.id.background,
                        painter.draw(width, height, detail),
                    )
                    setContentDescription(android.R.id.background, painter.description)
                    setOnClickPendingIntent(android.R.id.background, openIntent(context))
                }

            // Desde Android 12 el lanzador da los tamaños exactos que va a usar.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                @Suppress("DEPRECATION")
                val sizes = options
                    .getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
                    ?.filter { it.width > 0 && it.height > 0 }?.distinct()?.take(4)
                if (!sizes.isNullOrEmpty()) {
                    val detail = detail(sizes.map { it.width to it.height })
                    return RemoteViews(sizes.associateWith { view(it.width, it.height, detail) })
                }
            }
            fun size(key: String, other: Int) =
                options.getInt(key).let { if (it > 0) it else other }.toFloat()

            val narrow = size(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 150)
            val tall = size(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 70)
            val wide = size(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 150)
            val low = size(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 70)
            val detail = detail(listOf(narrow to tall, wide to low))
            // Primero el apaisado y después el vertical.
            return RemoteViews(view(wide, low, detail), view(narrow, tall, detail))
        }

        private fun openIntent(context: Context) = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        private fun hourIntent(context: Context) = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, CalaWidget::class.java).setAction(ACTION_HOUR),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        /** Sin despertar al móvil: si la pantalla está apagada, espera. */
        private fun schedule(context: Context, change: Long?) {
            val next = change ?: ((System.currentTimeMillis() / HOUR + 1) * HOUR)
            context.getSystemService(AlarmManager::class.java)
                .setWindow(AlarmManager.RTC, next, HOUR / 6, hourIntent(context))
        }
    }
}
