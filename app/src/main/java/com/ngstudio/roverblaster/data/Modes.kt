package com.ngstudio.roverblaster.data

/**
 * Port of game/meta/modes.gd (Daily Challenge), the unlock rules of endless.gd / boss_rush.gd and
 * BossRush.levels(). The levels themselves are built and played in Godot.
 */
class Daily internal constructor(private val g: GameData) {

    /** What today's challenge is built from (Godot builds the actual level). */
    data class Challenge(val baseLevel: Int, val twist: String, val planet: Int) {
        val planetName: String get() = Difficulty.PLANETS[planet]
    }

    companion object {
        const val UNLOCK_LEVEL = 12
        const val REWARD_GEMS = 5L
        val TWISTS = listOf("lowgrav", "wind", "ice", "night", "wrap")
    }

    fun today(): Long = (g.clock.unixSeconds() / 86400.0).toLong()

    fun doneToday(): Boolean = Gd.toLong(Gd.dictAt(g.save.data, "daily")["challenge_day"] ?: -1L) == today()

    /** Daily.mark_done() (normally Godot does this when the challenge is won). */
    fun markDone() = g.action {
        Gd.dictAt(g.save.data, "daily")["challenge_day"] = today()
        g.save.markDirty("daily")
    }

    fun unlocked(): Boolean = g.save.highestDone() >= UNLOCK_LEVEL

    /** Base level, twist and planet of Daily.challenge_level() for today. */
    fun challenge(): Challenge {
        val d = today()
        var base = (g.save.highestDone() + 3 + (d % 7).toInt()).coerceIn(11, Difficulty.MAX_LEVEL)
        if (Difficulty.isBoss(base)) base -= 1
        return Challenge(base, TWISTS[(d % TWISTS.size).toInt()], (d % 8).toInt())
    }
}

class Endless internal constructor(private val g: GameData) {
    companion object {
        const val UNLOCK_LEVEL = 15
    }

    fun unlocked(): Boolean = g.save.highestDone() >= UNLOCK_LEVEL

    fun bestWave(): Long = Gd.toLong(Gd.dictAt(g.save.data, "best")["endless_wave"])
}

class BossRush internal constructor(private val g: GameData) {
    companion object {
        const val UNLOCK_LEVEL = 30
    }

    fun unlocked(): Boolean = g.save.highestDone() >= UNLOCK_LEVEL

    fun best(): Long = Gd.toLong(Gd.dictAt(g.save.data, "best")["boss_rush"])

    /** BossRush.levels(): up to 5 beaten boss levels, ascending (or [10] when none). */
    fun levels(): List<Int> {
        val h = g.save.highestDone()
        val out = ArrayList<Int>()
        var l = (h / 10) * 10
        while (l >= 10 && out.size < 5) {
            if (g.save.isDone(l)) out.add(0, l)
            l -= 10
        }
        if (out.isEmpty()) out.add(10)
        return out
    }
}
