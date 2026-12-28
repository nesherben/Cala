package io.github.nesherben.cala

import android.content.Context
import android.location.Address
import android.location.Geocoder
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import kotlin.concurrent.thread

/** Los nombres de los sitios, según el servicio de mapas del móvil. */
object PlaceNames {
    /** El pueblo o la ciudad de unas coordenadas, o `null`. Contesta una sola vez. */
    fun find(context: Context, args: List<*>, result: MethodChannel.Result) {
        val main = Handler(Looper.getMainLooper())
        fun reply(found: List<Address>?) = main.post {
            // La primera puede ser una carretera o un paraje, sin ciudad.
            val a = found?.firstOrNull { it.locality != null } ?: found?.firstOrNull()
            result.success(a?.locality ?: a?.subAdminArea ?: a?.adminArea)
        }
        if (!Geocoder.isPresent()) {
            reply(null)
            return
        }
        val lat = args[0] as Double
        val lon = args[1] as Double
        val geocoder = Geocoder(context, Locale.forLanguageTag(args[2] as String))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            geocoder.getFromLocation(lat, lon, 5, object : Geocoder.GeocodeListener {
                override fun onGeocode(addresses: MutableList<Address>) {
                    reply(addresses)
                }

                override fun onError(errorMessage: String?) {
                    reply(null)
                }
            })
            return
        }
        // Hasta Android 12 espera a la red: fuera del hilo principal.
        thread {
            @Suppress("DEPRECATION")
            val found = try {
                geocoder.getFromLocation(lat, lon, 5)
            } catch (_: Exception) {
                null
            }
            reply(found)
        }
    }
}
