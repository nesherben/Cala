package io.github.nesherben.cala

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.util.SizeF
import android.util.TypedValue
import android.widget.RemoteViews
import java.util.Calendar
import java.util.concurrent.Executors
import kotlin.math.min
import kotlin.math.sqrt

/**
 * Widget de inicio. Enseña la hora actual de la previsión que dejó guardada la
 * aplicación, abierta o con [RefreshJob]: él mismo ni arranca Flutter ni se conecta.
 */
open class CalaWidget : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_HOUR, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_LOCALE_CHANGED ->
                redraw(context)
            // Las imágenes son de la versión anterior: se enseñan mientras se hacen otras.
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                redraw(context)
                Background.renew(context)
            }
            WeatherNotice.ACTION_GONE -> WeatherNotice.gone(context)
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

    override fun onDeleted(context: Context, ids: IntArray) = WidgetPins.remove(context, ids)

    override fun onDisabled(context: Context) {
        // La alarma es de todos los widgets.
        Background.plan(context)
        if (anyPlaced(context) || WeatherNotice.isOn(context)) return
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
        private val providers = listOf<Class<out CalaWidget>>(CalaWidget::class.java, ClockWidget::class.java, PetWidget::class.java, JournalWidget::class.java)
        internal val worker = Executors.newSingleThreadExecutor()

        fun anyPlaced(context: Context): Boolean {
            val manager = AppWidgetManager.getInstance(context) ?: return false
            return providers.any { manager.getAppWidgetIds(ComponentName(context, it)).isNotEmpty() }
        }

        fun updateAll(context: Context, done: () -> Unit) {
            worker.execute {
                try {
                    val manager = AppWidgetManager.getInstance(context)
                    val ids = listOf(CalaWidget::class.java, ClockWidget::class.java).flatMap { provider ->
                        manager?.getAppWidgetIds(ComponentName(context, provider))
                            ?.map { it to (provider == ClockWidget::class.java) }.orEmpty()
                    }
                    val pets = manager
                        ?.getAppWidgetIds(ComponentName(context, PetWidget::class.java))?.size ?: 0
                    val journals = manager
                        ?.getAppWidgetIds(ComponentName(context, JournalWidget::class.java))?.size ?: 0
                    val notice = WeatherNotice.isOn(context)
                    if (ids.isNotEmpty() || pets > 0 || journals > 0 || notice) {
                        Background.plan(context)
                        val painters = WidgetPins(context)
                        if (pets > 0) PetWidget.update(context, painters)
                        // El diario es de todas las ciudades: sigue a la aplicación.
                        if (journals > 0) JournalWidget.update(context, painters.app)
                        ids.forEach { (id, clock) -> show(context, manager!!, id, painters.of(id), clock) }
                        if (notice) WeatherNotice.show(context, painters.app)
                        painters.used.forEach { it.saveSizes() }
                        schedule(context, painters.used.mapNotNull { it.nextChange }.minOrNull())
                    }
                } catch (e: Exception) {
                    Log.w("Cala", "Widget sin actualizar", e)
                } catch (e: OutOfMemoryError) {
                    // También puede pasar con la aplicación abierta: no debe cerrarla.
                    Log.w("Cala", "Widget sin memoria", e)
                } finally {
                    CalaWallpaper.refresh()
                    WeatherIcon.update(context)
                    done()
                }
            }
        }

        private fun show(
            context: Context,
            manager: AppWidgetManager,
            id: Int,
            painter: WidgetPainter,
            clock: Boolean,
        ) {
            val options = manager.getAppWidgetOptions(id)
            try {
                manager.updateAppWidget(id, views(context, options, painter, 1f, clock))
            } catch (e: IllegalArgumentException) {
                // El lanzador pide más de lo que Android deja enviar.
                Log.w("Cala", "Widget demasiado grande", e)
                manager.updateAppWidget(id, views(context, options, painter, .25f, clock))
            } catch (e: OutOfMemoryError) {
                Log.w("Cala", "Widget sin memoria", e)
                manager.updateAppWidget(id, views(context, options, painter, .25f, clock))
            }
        }

        private fun views(
            context: Context,
            options: Bundle,
            painter: WidgetPainter,
            share: Float,
            clock: Boolean,
        ): RemoteViews {
            val screen = context.resources.displayMetrics
            // Android admite 1,5 pantallas en total; aquí, como mucho una.
            val budget = screen.widthPixels.toFloat() * screen.heightPixels * share
            fun detail(sizes: List<Pair<Float, Float>>): Float {
                val total = sizes.fold(0f) { sum, s -> sum + s.first * s.second }
                return min(1f, sqrt(budget / (total * screen.density * screen.density)))
            }

            fun view(width: Float, height: Float, detail: Float) =
                RemoteViews(
                    context.packageName,
                    if (clock) R.layout.cala_clock else R.layout.cala_widget,
                ).apply {
                    setImageViewBitmap(
                        android.R.id.background,
                        painter.draw(width, height, detail, clock),
                    )
                    setContentDescription(android.R.id.background, painter.description)
                    if (clock) {
                        val box = painter.clockBox(width, height)
                        placeClock(box, painter.clockColor, painter.clockGrid(box))
                        setOnClickPendingIntent(R.id.clock_root, openIntent(context, painter.pin))
                    } else {
                        setOnClickPendingIntent(android.R.id.background, openIntent(context, painter.pin))
                    }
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

        private fun RemoteViews.placeClock(box: ClockBox, color: Int, grid: Bitmap) {
            setViewPadding(R.id.clock_panel, box.left, box.top, 0, 0)
            setTextViewTextSize(R.id.clock_time, TypedValue.COMPLEX_UNIT_PX, box.time)
            setTextColor(R.id.clock_time, color)
            setImageViewBitmap(R.id.clock_grid, grid)
            setViewPadding(R.id.clock_grid, box.left, box.top, 0, 0)
        }

        /** Con [city], abre esa ciudad. Android distingue los intents por su acción. */
        internal fun openIntent(context: Context, city: String? = null) = PendingIntent.getActivity(
            context,
            0,
            Intent(context, CalaActivity::class.java).apply {
                if (city != null) setAction("city:$city").putExtra(WidgetPins.EXTRA, city)
            },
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
            // A medianoche cambian la fecha del reloj y el día del diario.
            val midnight = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            val next = min(change ?: ((System.currentTimeMillis() / HOUR + 1) * HOUR), midnight)
            context.getSystemService(AlarmManager::class.java)
                .setWindow(AlarmManager.RTC, next, HOUR / 6, hourIntent(context))
        }
    }
}

/** El mismo widget con la hora y la fecha del móvil. Comparte imágenes y alarma con el otro. */
class ClockWidget : CalaWidget()
