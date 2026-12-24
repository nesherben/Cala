package io.github.nesherben.cala

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_DEFAULT
import android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_DISABLED
import android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_ENABLED
import android.os.Build
import android.util.Log
import java.io.File
import org.json.JSONObject

/**
 * El icono de la aplicación toma los colores de la hora y del tiempo de la ciudad elegida. Cada icono es un alias
 * del manifiesto y solo uno está activo. Usa la previsión guardada para el widget: ni
 * arranca Flutter ni se conecta.
 */
object WeatherIcon {
    /** El de siempre. Es el nombre que tenía la actividad: así el icono puesto no se pierde. */
    private const val USUAL = "dusk"
    private const val PACKAGE = "io.github.nesherben.cala"

    /**
     * Los nombres del índice y sus alias. No hay que quitar ninguno en otra versión: quien
     * lo tuviera activo se quedaría sin icono. Los nombres raros son los de la 1.3.0.
     */
    private val aliases = mapOf(
        USUAL to "MainActivity",
        "dawn" to "IconDawn",
        "day" to "IconClear",
        "night" to "IconMoon",
        "cloudy" to "IconCloudy",
        "cloudyNight" to "IconPartlyNight",
        "fog" to "IconFog",
        "fogNight" to "IconFogNight",
        "rain" to "IconRain",
        "rainNight" to "IconRainNight",
        "snow" to "IconSnow",
        "snowNight" to "IconSnowNight",
        "storm" to "IconStorm",
        "stormNight" to "IconStormNight",
    )

    /** Con la aplicación a la vista no se toca: el cambio se hace al salir. */
    @Volatile
    var appVisible = false

    /** Fuera del hilo principal: lee un archivo. */
    fun update(context: Context) {
        if (appVisible) return
        try {
            val now = System.currentTimeMillis()
            val (icon, next) = choose(File(context.filesDir, "widget/index.json"), now)
            show(context, icon)
            val alarms = context.getSystemService(AlarmManager::class.java)
            // Sin despertar al móvil: si la pantalla está apagada, espera.
            if (next == null) alarms.cancel(alarm(context))
            else alarms.setWindow(AlarmManager.RTC, next, 600_000, alarm(context))
        } catch (e: Exception) {
            Log.w("Cala", "Icono sin actualizar", e)
        }
    }

    /** El icono de ahora y cuándo toca otro. Sin datos recientes, el de siempre. */
    private fun choose(file: File, now: Long): Pair<String, Long?> {
        if (!file.exists()) return USUAL to null
        val index = JSONObject(file.readText())
        val stale = index.optLong("staleFrom")
        if (now >= stale) return USUAL to null
        val list = index.getJSONArray("hours")
        val hours = List(list.length()) { list.getJSONObject(it) }
        val current = hours.indexOfLast { it.getLong("time") <= now }
        if (current < 0) return USUAL to null
        val icon = hours[current].optString("icon", USUAL)
        val change = hours.drop(current + 1).firstOrNull { it.optString("icon", USUAL) != icon }
        return icon to minOf(change?.getLong("time") ?: stale, stale)
    }

    private fun show(context: Context, icon: String) {
        val packages = context.packageManager
        val wanted = if (icon in aliases) icon else USUAL
        fun component(name: String) = ComponentName(context, "$PACKAGE.${aliases[name]}")
        fun enabled(name: String) = when (packages.getComponentEnabledSetting(component(name))) {
            COMPONENT_ENABLED_STATE_ENABLED -> true
            COMPONENT_ENABLED_STATE_DEFAULT -> name == USUAL
            else -> false
        }
        // Primero se activa el nuevo: nunca puede quedarse sin ninguno.
        val changes = aliases.keys.sortedByDescending { it == wanted }
            .filter { enabled(it) != (it == wanted) }
            .map {
                component(it) to
                    if (it == wanted) COMPONENT_ENABLED_STATE_ENABLED
                    else COMPONENT_ENABLED_STATE_DISABLED
            }
        if (changes.isEmpty()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // De una vez, para que el lanzador no vea dos iconos.
            packages.setComponentEnabledSettings(changes.map { (component, state) ->
                PackageManager.ComponentEnabledSetting(component, state, PackageManager.DONT_KILL_APP)
            })
        } else {
            changes.forEach { (component, state) ->
                packages.setComponentEnabledSetting(component, state, PackageManager.DONT_KILL_APP)
            }
        }
    }

    private fun alarm(context: Context) = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, IconReceiver::class.java),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
}

/** La hora en la que toca otro icono. */
class IconReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        CalaWidget.worker.execute {
            WeatherIcon.update(context.applicationContext)
            pending.finish()
        }
    }
}
