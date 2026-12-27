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
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Actualizaciones con la aplicación cerrada: solo si hay un widget puesto, el fondo de Cala,
 * la notificación del tiempo o los avisos de lluvia. Sin nada de eso, Cala no hace nada cuando no se usa.
 */
object Background {
    private const val JOB = 1
    private const val JOB_NOW = 2
    private const val HOUR = 3_600_000L
    private const val CHANNEL = "rain"
    private const val NOTICE = 1

    private fun prefs(context: Context) =
        context.getSharedPreferences("background", Context.MODE_PRIVATE)

    fun alertsOn(context: Context) =
        prefs(context).getBoolean("alerts", false) && canNotify(context)

    fun setAlerts(context: Context, on: Boolean) {
        prefs(context).edit().putBoolean("alerts", on).apply()
        plan(context)
    }

    /** Con el permiso quitado en los ajustes, los avisos cuentan como apagados. */
    fun canNotify(context: Context): Boolean {
        val asked = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        return asked && context.getSystemService(NotificationManager::class.java)
            .areNotificationsEnabled()
    }

    private fun needed(context: Context) = CalaWidget.anyPlaced(context) ||
        CalaWallpaper.followsWeather(context) || WeatherNotice.isOn(context)

    /** Cada hora con avisos; cada tres solo para lo que se ve fuera de la aplicación. No reinicia la cuenta. */
    fun plan(context: Context) {
        try {
            val jobs = context.getSystemService(JobScheduler::class.java)
            val alerts = alertsOn(context)
            if (!alerts && !needed(context)) {
                jobs.cancel(JOB)
                return
            }
            val every = if (alerts) HOUR else 3 * HOUR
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
            "rainAlerts" -> result.success(alertsOn(context))
            "weatherNotice" -> result.success(WeatherNotice.isOn(context))
            "lastRainAlert" -> result.success(prefs(context).getLong("last", 0))
            "showRainAlert" -> {
                show(context, call)
                result.success(null)
            }
            else -> return false
        }
        return true
    }

    private fun show(context: Context, call: MethodCall) {
        if (!alertsOn(context)) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    call.argument<String>("channel"),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val start = call.argument<Number>("start")!!.toLong()
        builder
            .setSmallIcon(R.drawable.ic_drop)
            .setContentTitle(call.argument<String>("title"))
            .setContentText(call.argument<String>("text"))
            .setContentIntent(CalaWidget.openIntent(context))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setAutoCancel(true)
        // Ya empezada la lluvia, el aviso no sirve.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder.setTimeoutAfter(maxOf(HOUR, start + HOUR - System.currentTimeMillis()))
        }
        manager.notify(NOTICE, builder.build())
        prefs(context).edit().putLong("last", start).apply()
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
