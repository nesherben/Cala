package io.github.nesherben.cala

import android.app.Activity
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * Versión de GitHub: baja el APK con el gestor de descargas de Android, que sigue aunque
 * se cierre la aplicación, y abre el instalador cuando se le pide.
 */
object Updates {
    private const val APK = "application/vnd.android.package-archive"
    private val worker = Executors.newSingleThreadExecutor()

    fun register(activity: Activity, messenger: BinaryMessenger) {
        val main = Handler(Looper.getMainLooper())
        MethodChannel(messenger, "cala/update").setMethodCallHandler { call, result ->
            // Comprobar el archivo lleva su tiempo: fuera del hilo principal.
            worker.execute {
                val answer = runCatching { handle(activity, call) }
                main.post {
                    // Flutter no entiende `Unit`, lo que devuelven las órdenes sin respuesta.
                    answer.fold({ result.success(it.takeIf { it != Unit }) }) {
                        result.error("update", it.message, null)
                    }
                }
            }
        }
    }

    private fun handle(activity: Activity, call: MethodCall): Any? {
        val context = activity.applicationContext
        return when (call.method) {
            "installed" -> context.packageManager.getPackageInfo(context.packageName, 0).versionName
            "arm64" -> Build.SUPPORTED_ABIS.firstOrNull() == "arm64-v8a"
            "start" -> start(
                context,
                call.argument<String>("url")!!,
                call.argument<String>("version")!!,
                call.argument<String>("sha256")!!,
            )
            "status" -> status(context)
            "clear" -> clear(context)
            "install" -> install(activity)
            else -> throw IllegalArgumentException(call.method)
        }
    }

    private fun store(context: Context) = context.getSharedPreferences("update", Context.MODE_PRIVATE)
    private fun manager(context: Context) = context.getSystemService(DownloadManager::class.java)
    private fun file(context: Context) =
        File(context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), "cala.apk")

    private fun start(context: Context, url: String, version: String, sha256: String) {
        clear(context)
        val id = manager(context).enqueue(
            DownloadManager.Request(Uri.parse(url))
                .setTitle("Cala $version")
                .setMimeType(APK)
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE)
                .setDestinationUri(Uri.fromFile(file(context))),
        )
        store(context).edit()
            .putLong("id", id).putString("version", version).putString("sha256", sha256).apply()
    }

    /** `null` si no hay ninguna descarga, o si se canceló desde la notificación. */
    private fun status(context: Context): Map<String, Any?>? {
        val saved = store(context)
        val id = saved.getLong("id", -1)
        if (id < 0) return null
        fun answer(state: String, progress: Double? = null) =
            mapOf("state" to state, "version" to saved.getString("version", ""), "progress" to progress)
        if (saved.getBoolean("checked", false) && file(context).exists()) return answer("ready")
        manager(context).query(DownloadManager.Query().setFilterById(id))?.use { c ->
            if (!c.moveToFirst()) return@use
            fun long(column: String) = c.getLong(c.getColumnIndexOrThrow(column))
            return when (long(DownloadManager.COLUMN_STATUS).toInt()) {
                DownloadManager.STATUS_SUCCESSFUL ->
                    if (isOurs(context, saved.getString("sha256", ""))) {
                        saved.edit().putBoolean("checked", true).apply()
                        answer("ready")
                    } else {
                        answer("failed")
                    }
                DownloadManager.STATUS_FAILED -> answer("failed")
                else -> {
                    // Sin conexión, Android la detiene y la sigue solo cuando vuelve.
                    val paused = long(DownloadManager.COLUMN_STATUS).toInt() == DownloadManager.STATUS_PAUSED
                    val total = long(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)
                    val done = long(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR)
                    answer(if (paused) "waiting" else "downloading", if (total > 0) done.toDouble() / total else null)
                }
            }
        }
        clear(context)
        return null
    }

    /** Ni una descarga cortada ni otro archivo se ofrecen para instalar. */
    private fun isOurs(context: Context, sha256: String?): Boolean {
        val file = file(context)
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(1 shl 16)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                digest.update(buffer, 0, n)
            }
        }
        val hex = digest.digest().joinToString("") { "%02x".format(java.util.Locale.ROOT, it) }
        return hex == sha256 &&
            context.packageManager.getPackageArchiveInfo(file.path, 0)?.packageName == context.packageName
    }

    private fun clear(context: Context) {
        val id = store(context).getLong("id", -1)
        if (id >= 0) manager(context).remove(id)
        file(context).delete()
        store(context).edit().clear().apply()
    }

    /** Android pide el permiso de instalar la primera vez, y siempre la confirmación. */
    private fun install(activity: Activity) {
        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.share", file(activity))
        activity.startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, APK)
                // En su propia tarea: en la de Cala, «Abrir» volvía a la pantalla de inicio.
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }
}
