package io.github.nesherben.cala

import android.content.Context
import android.util.Log
import java.io.File
import org.json.JSONArray
import org.json.JSONObject

/**
 * Qué ciudad sigue cada widget: la de la aplicación, si no se ha elegido otra. Las imágenes
 * de cada una las deja `widget_cities.dart`. Vale para una sola vez que se dibuje.
 */
class WidgetPins(private val context: Context) {
    private val now = System.currentTimeMillis()
    private val pins = read(context)
    private val saved = cities(context).map { it.id }.toSet()
    private val painters = HashMap<String?, WidgetPainter>()

    val app get() = with(null)
    val used get() = painters.values

    /** De una ciudad quitada de la lista ya no hay previsión: vuelve a la de la aplicación. */
    fun of(id: Int) = with(pins.optString("$id").takeIf { it in saved })

    private fun with(city: String?) = painters.getOrPut(city) { WidgetPainter(context, now, city) }

    class City(val id: String, val name: String)

    companion object {
        /** Con qué ciudad se abre la aplicación. */
        const val EXTRA = "io.github.nesherben.cala.CITY"

        private fun file(context: Context) = File(context.filesDir, "widget_pins.json")

        private fun read(context: Context) = try {
            JSONObject(file(context).readText())
        } catch (_: Exception) {
            JSONObject()
        }

        fun cities(context: Context): List<City> = try {
            val list = JSONArray(File(context.filesDir, "widget_cities.json").readText())
            List(list.length()) { i -> list.getJSONObject(i).let { City(it.getString("id"), it.getString("name")) } }
        } catch (_: Exception) {
            emptyList()
        }

        fun chosen(context: Context, id: Int): String? =
            read(context).optString("$id").takeIf { pin -> cities(context).any { it.id == pin } }

        /** Con [city] a `null`, sigue a la de la aplicación. */
        fun choose(context: Context, id: Int, city: String?) =
            edit(context) { if (city == null) it.remove("$id") else it.put("$id", city) }

        fun remove(context: Context, ids: IntArray) = edit(context) { all -> ids.forEach { all.remove("$it") } }

        @Synchronized
        private fun edit(context: Context, change: (JSONObject) -> Unit) {
            try {
                val pins = read(context)
                change(pins)
                val draft = File(context.filesDir, "widget_pins.json.tmp")
                draft.writeText(pins.toString())
                draft.renameTo(file(context))
            } catch (e: Exception) {
                Log.w("Cala", "Ciudad del widget sin guardar", e)
            }
        }
    }
}
