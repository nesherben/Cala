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
import android.util.SizeF
import android.widget.RemoteViews

/**
 * Widget de inicio. Enseña la hora actual de la previsión que dejó guardada la
 * aplicación: ni arranca Flutter ni se conecta.
 */
class CalaWidget : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_HOUR, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED ->
                updateAll(context)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { draw(context, manager, it) }
        scheduleNextHour(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = draw(context, manager, id)

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java).cancel(hourIntent(context))
    }

    companion object {
        private const val ACTION_HOUR = "io.github.nesherben.cala.HOUR"
        private const val HOUR = 3_600_000L

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, CalaWidget::class.java))
            if (ids.isEmpty()) return
            ids.forEach { draw(context, manager, it) }
            scheduleNextHour(context)
        }

        private fun draw(context: Context, manager: AppWidgetManager, id: Int) {
            val options = manager.getAppWidgetOptions(id)
            val painter = WidgetPainter(context, System.currentTimeMillis())
            fun views(size: SizeFCompat) =
                RemoteViews(context.packageName, R.layout.cala_widget).apply {
                    setImageViewBitmap(
                        android.R.id.background,
                        painter.draw(size.width, size.height),
                    )
                    setContentDescription(android.R.id.background, painter.description)
                    setOnClickPendingIntent(android.R.id.background, openIntent(context))
                }

            // Desde Android 12 el lanzador da los tamaños exactos que va a usar.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                @Suppress("DEPRECATION")
                val sizes = options
                    .getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
                if (!sizes.isNullOrEmpty()) {
                    val all = sizes.distinct().take(4)
                        .associateWith { views(SizeFCompat(it.width, it.height)) }
                    manager.updateAppWidget(id, RemoteViews(all))
                    return
                }
            }
            // En vertical, el ancho es el mínimo y el alto, el máximo.
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
            manager.updateAppWidget(
                id,
                views(
                    SizeFCompat(
                        (if (width > 0) width else 150).toFloat(),
                        (if (height > 0) height else 70).toFloat(),
                    ),
                ),
            )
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
        private fun scheduleNextHour(context: Context) {
            val next = (System.currentTimeMillis() / HOUR + 1) * HOUR
            context.getSystemService(AlarmManager::class.java)
                .setWindow(AlarmManager.RTC, next, HOUR / 6, hourIntent(context))
        }
    }
}

/** Tamaño en dp; SizeF no existe en las versiones antiguas de RemoteViews. */
class SizeFCompat(val width: Float, val height: Float)
