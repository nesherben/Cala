package io.github.nesherben.cala

import android.app.Activity
import io.flutter.plugin.common.BinaryMessenger

/** En la versión de Google Play solo actualiza la tienda: aquí no hay nada. */
object Updates {
    @Suppress("UNUSED_PARAMETER")
    fun register(activity: Activity, messenger: BinaryMessenger) = Unit
}
