package io.github.nesherben.cala

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

/**
 * Actualizaciones con la aplicación cerrada: solo si hay un widget puesto, el fondo de Cala,
 * la notificación del tiempo o los avisos. Sin nada de eso, Cala no hace nada cuando no se usa.
 */
object Background {
    private const val JOB = 1
    private const val JOB_NOW = 2
    private const val HOUR = 3_600_000L
    private const val CHANNEL = "news"
    private const val NOTICE = 1
    private const val NEWS = 3
    private const val DAILY = 4

    private fun prefs(context: Context) =
        context.getSharedPreferences("background", Context.MODE_PRIVATE)

    /** Los avisos del tiempo. Hasta la 1.21.0 los de lluvia («alerts») iban aparte. */
    fun alertsOn(context: Context) = prefs(context).let {
        it.getBoolean("news", false) || it.getBoolean("alerts", false)
    } && canNotify(context)

    fun setAlerts(context: Context, on: Boolean) {
        prefs(context).edit().putBoolean("news", on).remove("alerts").apply()
        plan(context)
    }

    /** Si Android frena a Cala con la app cerrada, y si todo el móvil está ahorrando. */
    private fun battery(context: Context): Map<String, Boolean> {
        val power = context.getSystemService(PowerManager::class.java)
        return mapOf(
            "held" to !power.isIgnoringBatteryOptimizations(context.packageName),
            "saving" to power.isPowerSaveMode,
        )
    }

    /** Con el permiso quitado en los ajustes, los avisos cuentan como apagados. */
    fun canNotify(context: Context): Boolean {
        val asked = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        return asked && context.getSystemService(NotificationManager::class.java)
            .areNotificationsEnabled()
    }

    private fun granted(context: Context, permission: String) =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    fun canLocate(context: Context) =
        granted(context, Manifest.permission.ACCESS_COARSE_LOCATION) ||
            granted(context, Manifest.permission.ACCESS_FINE_LOCATION)

    /** También con la aplicación cerrada: desde Android 10 es un permiso aparte. */
    fun canLocateClosed(context: Context) = canLocate(context) &&
        (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            granted(context, Manifest.permission.ACCESS_BACKGROUND_LOCATION))

    /** «Seguir mi ubicación». Con el permiso quitado cuenta como apagado. */
    fun followsHere(context: Context) =
        prefs(context).getBoolean("follow", false) && canLocateClosed(context)

    fun setFollow(context: Context, on: Boolean) {
        prefs(context).edit().putBoolean("follow", on && canLocateClosed(context)).apply()
        plan(context)
    }

    private fun needed(context: Context) = CalaWidget.anyPlaced(context) ||
        CalaWallpaper.followsWeather(context) || WeatherNotice.isOn(context)

    /** Cada hora con los avisos o si se sigue al móvil; cada tres para lo demás. No reinicia la cuenta. */
    fun plan(context: Context) {
        try {
            val jobs = context.getSystemService(JobScheduler::class.java)
            val alerts = alertsOn(context)
            if (!alerts && !needed(context)) {
                jobs.cancel(JOB)
                return
            }
            val every = if (alerts || followsHere(context)) HOUR else 3 * HOUR
            if (jobs.getPendingJob(JOB)?.intervalMillis == every) return
            jobs.schedule(
                JobInfo.Builder(JOB, ComponentName(context, RefreshJob::class.java))
                    .setPeriodic(every)
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .setPersisted(true)
                    .build(),
            )
        } catch (e: Exception) {
            Log.w("Cala", "Sin programar", e)
        }
    }

    /** Una vez y en cuanto haya red: un widget acaba de estrenar ciudad. */
    fun refreshNow(context: Context) {
        try {
            context.getSystemService(JobScheduler::class.java).schedule(
                JobInfo.Builder(JOB_NOW, ComponentName(context, RefreshJob::class.java))
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .build(),
            )
        } catch (e: Exception) {
            Log.w("Cala", "Sin programar", e)
        }
    }

    /** Recién actualizada la aplicación: imágenes nuevas, si algo las enseña. */
    fun renew(context: Context) {
        if (needed(context)) refreshNow(context)
    }

    /** Lo que piden por igual la aplicación abierta y la cerrada. `false` si no es de aquí. */
    fun answer(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            "updateWidget" -> {
                val main = Handler(Looper.getMainLooper())
                CalaWidget.updateAll(context) { main.post { result.success(null) } }
            }
            "timezone" -> result.success(TimeZone.getDefault().id)
            "placeName" -> PlaceNames.find(context, call.arguments as List<*>, result)
            "followHere" -> result.success(followsHere(context))
            "weatherNotice" -> result.success(WeatherNotice.isOn(context))
            "lastRainAlert" -> result.success(prefs(context).getLong("last", 0))
            "showRainAlert" -> {
                showRain(context, call)
                result.success(null)
            }
            "battery" -> result.success(battery(context))
            "weatherAlerts" -> result.success(alertsOn(context))
            "lastWeatherNews" -> result.success(prefs(context).getString("lastNews", null))
            "alertPlan" -> result.success(prefs(context).getString("plan", null))
            "setAlertPlan" -> {
                prefs(context).edit().putString("plan", call.arguments as String).apply()
                result.success(null)
            }
            "lastDailyWeather" -> result.success(prefs(context).getString("lastDaily", null))
            "showDailyWeather" -> {
                showUntil(context, call, DAILY, "lastDaily")
                result.success(null)
            }
            "showWeatherNews" -> {
                showUntil(context, call, NEWS, "lastNews")
                result.success(null)
            }
            else -> return false
        }
        return true
    }

    private fun showRain(context: Context, call: MethodCall) {
        if (!alertsOn(context)) return
        val start = call.argument<Number>("start")!!.toLong()
        // Ya empezada la lluvia, el aviso no sirve.
        show(context, call, NOTICE, R.drawable.ic_drop, start + HOUR)
        prefs(context).edit().putLong("last", start).apply()
    }

    /** Enseña el aviso y anota en [key] cuál ha sido. */
    private fun showUntil(context: Context, call: MethodCall, id: Int, key: String) {
        if (!alertsOn(context)) return
        val until = call.argument<Number>("until")!!.toLong()
        show(context, call, id, R.drawable.ic_cat, until)
        prefs(context).edit().putString(key, call.argument<String>("last")).apply()
    }

    private fun show(context: Context, call: MethodCall, id: Int, icon: Int, until: Long) {
        val manager = context.getSystemService(NotificationManager::class.java)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    call.argument<String>("channel"),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
            // El de los avisos de lluvia de antes de la 1.21.1.
            manager.deleteNotificationChannel("rain")
            Notification.Builder(context, CHANNEL)
                .setTimeoutAfter(maxOf(HOUR, until - System.currentTimeMillis()))
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        builder
            .setSmallIcon(icon)
            .setContentIntent(CalaWidget.openIntent(context))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setAutoCancel(true)
            // Cada uno con su grupo: juntos, Android los deja en una línea y sin dibujo.
            .setGroup("$CHANNEL$id")
        call.argument<Number>("color")?.let { builder.setColor(it.toInt()) }
        val title = call.argument<String>("title").orEmpty()
        val text = call.argument<String>("text").orEmpty()
        fun image(name: String) =
            call.argument<ByteArray>(name)?.let { BitmapFactory.decodeByteArray(it, 0, it.size) }
        val scene = image("scene")
        val small = image("small")
        if (scene == null || small == null) {
            builder.setContentTitle(title).setContentText(text)
        } else {
            val ink = call.argument<Number>("ink")!!.toInt()
            val back = call.argument<Number>("back")!!.toInt()
            NoticeCard.put(
                context, builder, title, text,
                NoticeCard.strip(context, small, title, null, ink, back),
                NoticeCard.card(context, scene, title, text, ink, back),
            )
        }
        manager.notify(id, builder.build())
    }
}

/** Arranca Cala sin pantalla, espera a que diga que ha acabado y la cierra. */
class RefreshJob : JobService() {
    private var engine: FlutterEngine? = null
    private var running = 0

    override fun onStartJob(params: JobParameters): Boolean {
        // Con la aplicación a la vista ya lo hace ella.
        if (WeatherIcon.appVisible) return false
        // El de cada hora y el de una ciudad nueva comparten servicio: de uno en uno.
        if (engine != null) {
            jobFinished(params, true)
            return true
        }
        running = params.jobId
        return try {
            val engine = FlutterEngine(applicationContext).also { this.engine = it }
            MethodChannel(engine.dartExecutor.binaryMessenger, "cala/platform")
                .setMethodCallHandler { call, result ->
                    if (call.method == "done") {
                        result.success(null)
                        // Después de contestar: no se puede cerrar desde dentro.
                        Handler(Looper.getMainLooper()).post {
                            close()
                            jobFinished(params, false)
                        }
                    } else if (!Background.answer(applicationContext, call, result)) {
                        result.notImplemented()
                    }
                }
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    FlutterInjector.instance().flutterLoader().findAppBundlePath(),
                    "refreshInBackground",
                ),
            )
            true
        } catch (e: Exception) {
            Log.w("Cala", "Sin actualizar con la app cerrada", e)
            close()
            false
        }
    }

    /** Android lo corta: sin red o por tiempo. Ya tocará la próxima vez. */
    override fun onStopJob(params: JobParameters): Boolean {
        if (params.jobId == running) close()
        return false
    }

    private fun close() {
        engine?.destroy()
        engine = null
    }
}
