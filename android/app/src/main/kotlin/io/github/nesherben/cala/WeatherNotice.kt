package io.github.nesherben.cala

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.drawable.Icon
import android.os.Build
import java.util.Calendar

/**
 * El tiempo de ahora en una notificación callada: los grados en la barra de estado y, al
 * desplegarla, la escena con las horas siguientes. Se rehace con los widgets y con sus mismas
 * imágenes. Quien la quita no la vuelve a ver hasta el día siguiente.
 */
object WeatherNotice {
    const val ACTION_GONE = "io.github.nesherben.cala.NOTICE_GONE"
    private const val CHANNEL = "weather"
    private const val NOTICE = 2

    private fun prefs(context: Context) =
        context.getSharedPreferences("background", Context.MODE_PRIVATE)

    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    /** Con el permiso o su canal quitados en los ajustes del móvil, cuenta como apagada. */
    fun isOn(context: Context) = prefs(context).getBoolean("notice", false) && works(context)

    fun works(context: Context) = Background.canNotify(context) && (
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            manager(context).getNotificationChannel(CHANNEL)?.importance !=
            NotificationManager.IMPORTANCE_NONE
        )

    fun set(context: Context, on: Boolean) {
        prefs(context).edit().putBoolean("notice", on).remove("noticeGone").apply()
        Background.plan(context)
        if (!on) manager(context).cancel(NOTICE)
    }

    private fun today() = Calendar.getInstance().let { it.get(Calendar.YEAR) * 1000 + it.get(Calendar.DAY_OF_YEAR) }

    fun gone(context: Context) = prefs(context).edit().putInt("noticeGone", today()).apply()

    fun show(context: Context, painter: WidgetPainter) {
        val now = painter.notice() ?: return
        if (prefs(context).getInt("noticeGone", 0) == today()) return
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager(context).createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    context.getString(R.string.notice_channel),
                    NotificationManager.IMPORTANCE_LOW,
                ).apply { setShowBadge(false) },
            )
            // Si no llegan datos nuevos, que no se quede para siempre.
            Notification.Builder(context, CHANNEL).setTimeoutAfter(12 * 3_600_000L)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_LOW)
        }
        builder
            .setSmallIcon(Icon.createWithBitmap(now.degrees))
            .setColor(now.color)
            .setContentTitle(now.title)
            .setContentText(now.text)
            .setLargeIcon(now.cat)
            .setStyle(
                Notification.BigPictureStyle()
                    .bigPicture(now.scene)
                    .bigLargeIcon(null as Bitmap?)
                    .setSummaryText(now.text)
                    .apply {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            setContentDescription(painter.description)
                        }
                    },
            )
            .setContentIntent(CalaWidget.openIntent(context))
            .setDeleteIntent(
                PendingIntent.getBroadcast(
                    context,
                    0,
                    Intent(context, CalaWidget::class.java).setAction(ACTION_GONE),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(Notification.CATEGORY_STATUS)
            .setOnlyAlertOnce(true)
            .setGroup(CHANNEL)
            .setShowWhen(false)
        manager(context).notify(NOTICE, builder.build())
    }

    class Content(
        val title: String,
        val text: String,
        val color: Int,
        val degrees: Bitmap,
        val cat: Bitmap?,
        val scene: Bitmap,
    )
}
