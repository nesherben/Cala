package io.github.nesherben.cala

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.SoundPool
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.random.Random

/**
 * Los sonidos de la cala, por capas: cada una sube o baja poco a poco hasta la fuerza que
 * pide la aplicación. Suenan por el canal multimedia y solo con Cala a la vista. Se generan
 * con `tool/make_sounds.py`.
 */
class Ambience(private val context: Context, messenger: BinaryMessenger) {
    private class Loop(val file: Int) {
        var sound = 0
        var stream = 0
        var level = 0f
        var target = 0f
    }

    /** Un sonido suelto que se repite cada tanto, al azar entre [from] y [to] milisegundos. */
    private class Shot(val files: List<Int>, val from: Long, val to: Long) {
        var sounds = listOf<Int>()
        var target = 0f
        var next = 0L
    }

    private val loops = mapOf(
        "waves" to Loop(R.raw.sound_waves),
        "wind" to Loop(R.raw.sound_wind),
        "rain" to Loop(R.raw.sound_rain),
        "crickets" to Loop(R.raw.sound_crickets),
    )
    private val shots = mapOf(
        "thunder" to Shot(listOf(R.raw.sound_thunder_near, R.raw.sound_thunder_far), 8_000, 19_000),
        "horn" to Shot(listOf(R.raw.sound_horn), 22_000, 34_000),
    )

    private val audio = context.getSystemService(AudioManager::class.java)
    private val main = Handler(Looper.getMainLooper())
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()
    private val loaded = mutableSetOf<Int>()
    private var pool: SoundPool? = null
    private var visible = false
    private var focused = false

    /** Otra aplicación tiene el sonido, o se han quitado los auriculares. */
    private var held = false
    private var ticking = false

    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        when (change) {
            AudioManager.AUDIOFOCUS_GAIN -> hold(false)
            AudioManager.AUDIOFOCUS_LOSS -> {
                focused = false
                hold(true)
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> hold(true)
        }
    }
    private val focusRequest by lazy {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) null
        else AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
            .setAudioAttributes(attributes)
            .setOnAudioFocusChangeListener(focusListener, main)
            .build()
    }

    /** Al quitar los auriculares no debe empezar a sonar el altavoz. */
    private val unplugged = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = hold(true)
    }

    init {
        MethodChannel(messenger, "cala/sound").setMethodCallHandler { call, result ->
            when (call.method) {
                "mix" -> {
                    @Suppress("UNCHECKED_CAST")
                    mix(call.arguments as Map<String, Double>)
                    result.success(null)
                }
                "showVolume" -> {
                    held = false
                    audio.adjustStreamVolume(
                        AudioManager.STREAM_MUSIC,
                        AudioManager.ADJUST_SAME,
                        AudioManager.FLAG_SHOW_UI,
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Lo que falta en [levels] se calla. */
    private fun mix(levels: Map<String, Double>) {
        fun level(name: String) = (levels[name] ?: 0.0).toFloat().coerceIn(0f, 1f)
        loops.forEach { (name, loop) -> loop.target = level(name) }
        shots.forEach { (name, shot) ->
            val before = shot.target
            shot.target = level(name)
            // El primero, al poco de empezar.
            if (before == 0f) shot.next = SystemClock.elapsedRealtime() + Random.nextLong(1_500, 4_000)
        }
        resume()
    }

    private val wanted
        get() = loops.values.any { it.target > 0 } || shots.values.any { it.target > 0 }

    fun onStart() {
        visible = true
        held = false
        context.registerReceiver(unplugged, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY))
        resume()
    }

    fun onStop() {
        visible = false
        context.unregisterReceiver(unplugged)
        pause()
        leaveFocus()
    }

    fun release() {
        pause()
        leaveFocus()
        pool?.release()
        pool = null
        loaded.clear()
        loops.values.forEach { it.stream = 0 }
    }

    private fun hold(on: Boolean) {
        held = on
        if (on) pause() else resume()
    }

    private fun resume() {
        if (ticking || !visible || held || !wanted) return
        if (!takeFocus()) {
            held = true
            return
        }
        open().autoResume()
        ticking = true
        main.post(tick)
    }

    private fun pause() {
        ticking = false
        main.removeCallbacks(tick)
        pool?.autoPause()
    }

    /** Se carga la primera vez que hace falta: con el sonido apagado no ocupa memoria. */
    private fun open(): SoundPool = pool ?: SoundPool.Builder()
        .setMaxStreams(loops.size + 3)
        .setAudioAttributes(attributes)
        .build()
        .also { new ->
            pool = new
            new.setOnLoadCompleteListener { _, sound, status -> if (status == 0) loaded += sound }
            loops.values.forEach { it.sound = new.load(context, it.file, 1) }
            shots.values.forEach { shot -> shot.sounds = shot.files.map { new.load(context, it, 1) } }
        }

    private val tick = object : Runnable {
        override fun run() {
            val pool = pool ?: return
            var alive = wanted
            for (loop in loops.values) {
                // Se acerca al valor nuevo en un par de segundos.
                loop.level += (loop.target - loop.level) * .05f
                if (loop.target == 0f && loop.level < .004f) loop.level = 0f
                if (loop.level > 0f) alive = true
                if (loop.stream != 0 && loop.level == 0f) {
                    pool.stop(loop.stream)
                    loop.stream = 0
                } else if (loop.stream != 0) {
                    pool.setVolume(loop.stream, loop.level, loop.level)
                } else if (loop.level > 0f && loop.sound in loaded) {
                    // Aún sin cargar no se ha oído nada: empieza desde abajo.
                    loop.level = minOf(loop.level, .05f)
                    loop.stream = pool.play(loop.sound, loop.level, loop.level, 1, -1, 1f)
                }
            }
            val now = SystemClock.elapsedRealtime()
            for (shot in shots.values) {
                if (shot.target == 0f || now < shot.next) continue
                val sound = shot.sounds.random()
                if (sound !in loaded) continue
                shot.next = now + Random.nextLong(shot.from, shot.to)
                // Cada vez a una distancia y por un lado.
                val far = shot.target * (.55f + .45f * Random.nextFloat())
                val side = Random.nextFloat() * .5f
                val (left, right) = if (Random.nextBoolean()) far to far * (1 - side) else far * (1 - side) to far
                pool.play(sound, left, right, 2, 0, .92f + .14f * Random.nextFloat())
            }
            if (alive) {
                main.postDelayed(this, 50)
            } else {
                ticking = false
                leaveFocus()
            }
        }
    }

    /**
     * Si ya sonaba otra música, la cala la acompaña sin cortarla. Si no, pide el sonido, para
     * callarse con una llamada o cuando empiece otra aplicación.
     */
    private fun takeFocus(): Boolean {
        if (focused || audio.isMusicActive) return true
        val request = focusRequest
        val answer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && request != null) {
            audio.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(
                focusListener,
                AudioManager.STREAM_MUSIC,
                AudioManager.AUDIOFOCUS_GAIN,
            )
        }
        focused = answer == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        return focused
    }

    private fun leaveFocus() {
        if (!focused) return
        focused = false
        val request = focusRequest
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && request != null) {
            audio.abandonAudioFocusRequest(request)
        } else {
            @Suppress("DEPRECATION")
            audio.abandonAudioFocus(focusListener)
        }
    }
}
