package io.github.nesherben.cala

import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger

/** La copia en Google Drive es solo de la versión de Google Play: aquí no hay nada. */
@Suppress("UNUSED_PARAMETER")
object Drive {
    fun register(activity: Activity, messenger: BinaryMessenger) = Unit

    fun onResult(activity: Activity, code: Int, data: Intent?) = Unit

    fun release() = Unit
}
