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
        val open = Intent(this, CalaActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        // Recién actualizada, en su tarea puede quedar solo el instalador, que al cerrarse
        // llevaría a la pantalla de inicio: se empieza de cero.
        if (!CalaActivity.alive) open.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TASK)
        // Desde un acceso rápido: a la aplicación que ya hay, quitando lo que tenga encima.
        intent.getStringExtra(EXTRA)?.let {
            open.putExtra(EXTRA, it)
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        startActivity(open)
        finish()
    }

    companion object {
        /** La pantalla que abre un acceso rápido. El nombre también está en `shortcuts.xml`. */
        const val EXTRA = "io.github.nesherben.cala.OPEN"
    }
}
