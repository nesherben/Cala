package io.github.nesherben.cala

import android.content.Context
import kotlin.math.max

/**
 * Lo que Cala pide desde el inicio: mimos, jugar o comer. Solo guarda a qué hora se le dio cada
 * cosa por última vez. Si no se le hace caso, espera: no enferma, ni avisa.
 */
class PetWishes(context: Context) {
    private val saved = context.getSharedPreferences("pet", Context.MODE_PRIVATE)

    /** Lo que se le puede conceder. [game] y [ask], las filas de su lámina. */
    enum class Wish(val game: Int, val ask: Int, val hours: Int, val label: Int) {
        LOVE(1, 8, 3, R.string.pet_wants_love),
        YARN(3, 7, 4, R.string.pet_wants_yarn),
        FISH(4, 6, 6, R.string.pet_wants_fish),
    }

    private fun given(wish: Wish) = saved.getLong(wish.name, 0)

    /** Lo que pide ahora, o `null`. Al conocerse, las tres cosas seguidas. */
    fun now(time: Long = System.currentTimeMillis()): Wish? {
        Wish.values().firstOrNull { given(it) == 0L }?.let { return it }
        val last = Wish.values().maxOf { given(it) }
        // Con el reloj del móvil atrasado, como si acabara de dársele.
        if (last > time) {
            saved.edit().apply { Wish.values().forEach { putLong(it.name, time) } }.apply()
            return null
        }
        if (time - last < CALM) return null
        // Lo que más se ha retrasado.
        return Wish.values()
            .map { it to (time - given(it)) / (it.hours * HOUR).toDouble() }
            .filter { it.second >= 1 }
            .maxByOrNull { it.second }?.first
    }

    /** Anota que ha jugado a [game], lo pidiera o no. */
    fun give(game: Int, time: Long = System.currentTimeMillis()) {
        val wish = Wish.values().firstOrNull { it.game == game } ?: return
        saved.edit().putLong(wish.name, max(1, time)).apply()
    }

    private companion object {
        const val HOUR = 3_600_000L
        const val CALM = HOUR * 3 / 4
    }
}
