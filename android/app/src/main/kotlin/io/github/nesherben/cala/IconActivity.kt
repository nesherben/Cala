package io.github.nesherben.cala

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * La puerta de todos los iconos: abre la aplicación y desaparece sin verse. Al desactivar
 * un icono, Android quita de «recientes» lo que se abrió con él; así solo quita esto.
 */
class IconActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startActivity(
            Intent(this, CalaActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        finish()
    }
}
