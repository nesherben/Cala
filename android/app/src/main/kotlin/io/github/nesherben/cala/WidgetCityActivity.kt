package io.github.nesherben.cala

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.view.Gravity
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** Elige la ciudad de un widget, entre las guardadas en la aplicación. */
class WidgetCityActivity : Activity() {
    private var id = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return finish()
        // Salir sin elegir también vale: el widget sigue a la aplicación.
        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id))
        show()
    }

    /** Hasta Android 11 le toca a esta pantalla dibujar el widget nuevo, se elija o no. */
    override fun onStop() {
        super.onStop()
        if (isFinishing) CalaWidget.updateAll(applicationContext) {}
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    /** Con los colores de la hora y la escena arriba, como las pantallas de la aplicación. */
    private fun show() {
        val painter = WidgetPainter(this, System.currentTimeMillis())
        val font = try {
            Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/CalaPixel-Regular.ttf")
        } catch (_: RuntimeException) {
            Typeface.MONOSPACE
        }
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(16), dp(16), dp(16))
        }
        fun add(view: android.view.View, gap: Int) = column.addView(
            view,
            LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { bottomMargin = dp(gap) },
        )
        if (painter.hasPet) {
            val width = resources.displayMetrics.widthPixels - dp(32)
            val image = painter.page(width, dp(120), dp(120), "") {}
            add(ImageView(this).apply { setImageBitmap(image); adjustViewBounds = true }, 16)
        }
        add(
            TextView(this).apply {
                text = getString(R.string.widget_city)
                typeface = font
                textSize = 24f
                setTextColor(painter.panelInk)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) isAccessibilityHeading = true
            },
            12,
        )
        val chosen = WidgetPins.chosen(this, id)
        fun option(city: String?, name: String, note: String?) {
            val on = city == chosen
            add(
                Button(this).apply {
                    typeface = font
                    isAllCaps = false
                    textSize = 18f
                    minHeight = dp(52)
                    stateListAnimator = null
                    gravity = Gravity.START or Gravity.CENTER_VERTICAL
                    setPadding(dp(14), dp(10), dp(14), dp(10))
                    setTextColor(painter.panelInk)
                    text = SpannableStringBuilder(name).apply {
                        if (note == null) return@apply
                        val from = length
                        append("\n$note")
                        setSpan(RelativeSizeSpan(.8f), from, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                        setSpan(ForegroundColorSpan(painter.panelSoft), from, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                    }
                    if (on) contentDescription = getString(R.string.city_chosen, name)
                    background = GradientDrawable().apply {
                        setColor(painter.panel)
                        setStroke(painter.dot * if (on) 2 else 1, if (on) painter.panelInk else painter.panelDim)
                    }
                    setOnClickListener { choose(city) }
                },
                10,
            )
        }
        option(null, getString(R.string.app_city), getString(R.string.app_city_note))
        WidgetPins.cities(this).forEach { option(it.id, it.name, null) }
        add(
            TextView(this).apply {
                text = getString(R.string.more_cities)
                typeface = font
                textSize = 15f
                setTextColor(painter.panelSoft)
            },
            0,
        )
        val scroll = ScrollView(this).apply {
            setBackgroundColor(painter.panel)
            clipToPadding = false
            addView(column)
            setOnApplyWindowInsetsListener { view, insets ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    val bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
                    view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
                } else {
                    @Suppress("DEPRECATION")
                    view.setPadding(
                        insets.systemWindowInsetLeft, insets.systemWindowInsetTop,
                        insets.systemWindowInsetRight, insets.systemWindowInsetBottom,
                    )
                }
                insets
            }
        }
        setContentView(scroll)
    }

    private fun choose(city: String?) {
        val app = applicationContext
        val old = WidgetPins.chosen(this, id)
        WidgetPins.choose(app, id, city)
        if (city != null && city != old) {
            // Abierta desde la aplicación, lo hace ella: la tarea queda por si se cierra antes.
            if (intent.getBooleanExtra(FROM_APP, false)) Background.finishLater(app) else Background.refreshNow(app)
        }
        finish()
    }

    companion object {
        const val FROM_APP = "fromApp"
    }
}
