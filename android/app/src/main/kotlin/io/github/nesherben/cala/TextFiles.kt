package io.github.nesherben.cala

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Guarda y lee un texto donde diga la persona, con las ventanas de Android: sin permisos y
 * sin ver ningún otro archivo.
 */
object TextFiles {
    private const val SAVE = 4103
    private const val OPEN = 4104

    /** Un diario de cien años no llega a esto. */
    private const val MOST = 16 * 1024 * 1024

    private var asking: MethodChannel.Result? = null
    private var text = ""

    fun save(activity: Activity, name: String, content: String, result: MethodChannel.Result) {
        val window = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/json")
            .putExtra(Intent.EXTRA_TITLE, name)
        ask(activity, window, SAVE, result) { text = content }
    }

    fun open(activity: Activity, result: MethodChannel.Result) {
        // Muchos gestores no reconocen el tipo de un .json: se dejan elegir todos.
        val window = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
        ask(activity, window, OPEN, result) {}
    }

    private fun ask(
        activity: Activity,
        window: Intent,
        code: Int,
        result: MethodChannel.Result,
        ready: () -> Unit,
    ) {
        asking?.success(null)
        asking = result
        ready()
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(window, code)
        } catch (e: ActivityNotFoundException) {
            asking = null
            result.error("file", e.message, null)
        }
    }

    fun onResult(activity: Activity, code: Int, data: Intent?) {
        if (code != SAVE && code != OPEN) return
        val result = asking ?: return
        asking = null
        val content = text
        text = ""
        val uri = data?.data
        if (uri == null) {
            result.success(null)
            return
        }
        val files = activity.applicationContext.contentResolver
        thread {
            val done = runCatching {
                if (code == SAVE) {
                    // «wt»: si se elige un archivo que ya estaba, no queda la cola del viejo.
                    files.openOutputStream(uri, "wt")!!.use { it.write(content.toByteArray()) }
                    true
                } else {
                    read(files.openInputStream(uri)!!)
                }
            }
            Handler(Looper.getMainLooper()).post {
                done.fold({ result.success(it) }, { result.error("file", it.message, null) })
            }
        }
    }

    private fun read(stream: java.io.InputStream): String = stream.use {
        val out = java.io.ByteArrayOutputStream()
        val part = ByteArray(64 * 1024)
        while (true) {
            val n = it.read(part)
            if (n < 0) break
            out.write(part, 0, n)
            require(out.size() <= MOST) { "Demasiado grande" }
        }
        out.toString("UTF-8")
    }

    fun release() {
        asking = null
        text = ""
    }
}
