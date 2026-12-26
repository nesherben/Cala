package io.github.nesherben.cala

import android.content.Context
import android.util.Log
import java.io.File
import java.io.IOException
import kotlin.math.max

/**
 * Lo que Cala pide desde el inicio: mimos, jugar o comer. Solo guarda a qué hora se le dio cada
 * cosa por última vez y cuánto cariño lleva. Si no se le hace caso, espera: no enferma, ni avisa.
 */
class PetWishes(private val context: Context) {
    private val saved = context.getSharedPreferences("pet", Context.MODE_PRIVATE)

    /** Lo que se le puede conceder. [game] y [ask], las filas de su lámina. */
    enum class Wish(val game: Int, val ask: Int, val hours: Int, val label: Int) {
        LOVE(1, 8, 3, R.string.pet_wants_love),
        YARN(3, 7, 4, R.string.pet_wants_yarn),
        FISH(4, 6, 6, R.string.pet_wants_fish),

        /** Un paquete por abrir: no va por horas, sino por el cariño. */
        GIFT(1, 9, 0, R.string.pet_gift),
    }

    private val timed = listOf(Wish.LOVE, Wish.YARN, Wish.FISH)

    /** Tiene un regalo por abrir. */
    private val gifted: Boolean
        get() {
            val opened = saved.getInt("gifts", 0)
            return opened < STEPS.size && saved.getInt("love", 0) >= STEPS[opened]
        }

    private fun given(wish: Wish) = saved.getLong(wish.name, 0)

    /** Lo que pide ahora, o `null`. Al conocerse, las tres cosas seguidas. */
    fun now(time: Long = System.currentTimeMillis()): Wish? {
        if (gifted) return Wish.GIFT
        timed.firstOrNull { given(it) == 0L }?.let { return it }
        val last = timed.maxOf { given(it) }
        // Con el reloj del móvil atrasado, como si acabara de dársele.
        if (last > time) {
            saved.edit().apply { timed.forEach { putLong(it.name, time) } }.apply()
            return null
        }
        if (time - last < CALM) return null
        // Lo que más se ha retrasado.
        return timed
            .map { it to (time - given(it)) / (it.hours * HOUR).toDouble() }
            .filter { it.second >= 1 }
            .maxByOrNull { it.second }?.first
    }

    /** Anota que ha jugado a [game]. Si era lo que pedía, [wish], suma cariño. */
    fun give(game: Int, wish: Wish?, time: Long = System.currentTimeMillis()) {
        if (wish == Wish.GIFT) return open()
        val played = timed.firstOrNull { it.game == game } ?: return
        val edit = saved.edit().putLong(played.name, max(1, time))
        if (wish != null) edit.putInt("love", saved.getInt("love", 0) + 1)
        edit.apply()
    }

    /** Estrena el regalo: queda anotado para la aplicación, que lo dibuja, y se le pide ya. */
    private fun open() {
        val gifts = saved.getInt("gifts", 0) + 1
        try {
            val file = File(context.filesDir, "pet_gifts.json")
            val draft = File(file.path + ".tmp")
            draft.writeText("$gifts")
            if (!draft.renameTo(file)) return
        } catch (e: IOException) {
            // Sin espacio: el paquete sigue ahí para otro día.
            Log.w("Cala", "Regalo sin abrir", e)
            return
        }
        saved.edit().putInt("gifts", gifts).apply()
        Background.refreshNow(context)
    }

    private companion object {
        const val HOUR = 3_600_000L
        const val CALM = HOUR * 3 / 4

        /** Cariño que hace falta para cada regalo: collar, cojín y caja (`PetGift`). */
        val STEPS = listOf(3, 10, 25)
    }
}
