package com.ngstudio.roverblaster.data

import kotlin.math.ceil
import kotlin.math.exp
import kotlin.math.pow

/** Menu-facing parts of game/levels/difficulty.gd (plus the knobs Econ needs) and sim.gd BOSS_NAMES. */
object Difficulty {
    const val MAX_LEVEL = 10000
    private val WAVE = doubleArrayOf(-0.030, -0.015, 0.0, 0.010, -0.005, 0.015, 0.025, 0.010, 0.035, 0.080)
    private val STARTER = doubleArrayOf(0.02, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10, 0.12)

    val PLANETS = listOf("Candy Moon", "Coral Lagoon", "Lava Forge", "Frost Comet", "Neon City", "Jungle Ruins", "Desert Mirage", "Nebula Core")
    val TOD_NAMES = listOf("Day", "Sunset", "Night")
    /** game/core/sim.gd BOSS_NAMES, indexed by [bossKind]. */
    val BOSS_NAMES = listOf("King Gloop", "Magma Belly", "Frost Warden", "Mecha Gloob", "Twin Gloobs", "Hive Queen", "Void Eye", "Nebula Titan")

    /** Level where each Gloob type first appears (insertion order matters, like the GDScript dictionary). */
    val TYPE_INTRO: Map<String, Int> = linkedMapOf(
        "shell" to 15, "triplet" to 25, "springo" to 35, "dart" to 45, "mendy" to 60, "fizz" to 80, "wisp" to 110,
        "guardo" to 150, "magno" to 200, "frosty" to 260, "crowny" to 320, "twinlink" to 400, "chromo" to 500,
    )
    /** Level where each mode / modifier first appears. */
    val MODE_INTRO: Map<String, Int> = linkedMapOf(
        "tower" to 12, "chute" to 18, "comet" to 27, "night" to 40, "rift" to 50, "lowgrav" to 55, "wind" to 75,
        "ice" to 95, "wrap" to 130,
    )
    /** Level where each power-up starts dropping. */
    val DROP_INTRO: Map<String, Int> = linkedMapOf("rapid" to 5, "spread" to 8, "shield" to 11, "freeze" to 14, "magnet" to 16, "bomb" to 22)

    fun row(level: Int): Int = ceil(level / 10.0).toInt()

    fun pos(level: Int): Int = (level - 1) % 10

    fun base(r: Int): Double = 0.15 + 0.82 * (1.0 - exp(-(r - 2).toDouble() / 300.0)).pow(0.8)

    /** 0..~1.03 difficulty of a level. */
    fun d(level: Int): Double {
        if (level <= 10) return STARTER[level.coerceIn(1, 10) - 1]
        val b = base(row(level))
        return b + WAVE[pos(level)] * (0.6 + 0.4 * b)
    }

    fun isBoss(level: Int): Boolean = level % 10 == 0

    /** Planet index 0..7 (a new planet every 50 levels). */
    fun planet(level: Int): Int = ((level - 1) / 50) % 8

    /** Time of day 0..2 (Day, Sunset, Night; changes every 400 levels). */
    fun tod(level: Int): Int = ((level - 1) / 400) % 3

    fun bossKind(level: Int): Int = (level / 10 - 1) % 8

    fun bossTier(level: Int): Int = (level / 10 - 1) / 8

    fun planetName(level: Int): String = PLANETS[Math.floorMod(planet(level), 8)]

    fun todName(level: Int): String = TOD_NAMES[Math.floorMod(tod(level), 3)]

    /** BattleSim.BOSS_NAMES[boss_kind(level)] (GDScript negative indexes count from the end). */
    fun bossName(level: Int): String = BOSS_NAMES[Math.floorMod(bossKind(level), 8)]

    fun unlockedTypes(level: Int): List<String> = TYPE_INTRO.filter { level >= it.value }.keys.toList()

    fun unlockedDrops(level: Int): List<String> = DROP_INTRO.filter { level >= it.value }.keys.toList()

    /** The new thing introduced exactly at this level: ("type" | "mode", id), or null. */
    fun introAt(level: Int): Pair<String, String>? {
        TYPE_INTRO.entries.firstOrNull { it.value == level }?.let { return "type" to it.key }
        MODE_INTRO.entries.firstOrNull { it.value == level }?.let { return "mode" to it.key }
        return null
    }

    fun pressure(dv: Double): Double = 0.50 + 0.45 * dv

    fun targetSeconds(dv: Double): Double = 28.0 + 30.0 * dv

    fun maxOnScreen(dv: Double): Int = 2 + (7.0 * dv.coerceIn(0.0, 1.0)).toInt()

    fun speed(dv: Double): Double = 0.9 + 0.5 * dv.coerceIn(0.0, 1.0)
}

/** The parts of game/levels/starter_levels.gd the economy needs (levels 1-10). */
object StarterLevels {
    /** Level names of the hand-made Starter Orbit. */
    val NAMES = listOf("Hello Gloob", "Split!", "Coin Rain", "Two at Once", "Power Up", "Dash!", "Big One", "Color Chain", "Fever", "Baby King Gloop")

    /** Per level: the [size, hp] of every wave item, in file order. */
    private val ITEMS: List<List<IntArray>> = listOf(
        listOf(intArrayOf(1, 8), intArrayOf(1, 8)),
        listOf(intArrayOf(2, 10), intArrayOf(1, 8)),
        listOf(intArrayOf(1, 10), intArrayOf(1, 10), intArrayOf(2, 12)),
        listOf(intArrayOf(2, 12), intArrayOf(1, 10), intArrayOf(2, 12)),
        listOf(intArrayOf(2, 13), intArrayOf(2, 13), intArrayOf(3, 11)),
        listOf(intArrayOf(1, 10), intArrayOf(1, 10), intArrayOf(1, 10), intArrayOf(1, 10), intArrayOf(2, 13)),
        listOf(intArrayOf(3, 20), intArrayOf(1, 11), intArrayOf(1, 11)),
        listOf(intArrayOf(2, 12), intArrayOf(2, 12), intArrayOf(2, 12), intArrayOf(1, 10)),
        listOf(intArrayOf(1, 10), intArrayOf(1, 10), intArrayOf(1, 10), intArrayOf(2, 13), intArrayOf(2, 13), intArrayOf(1, 10), intArrayOf(1, 10)),
        listOf(intArrayOf(1, 9)),
    )
    private val BOSS_HP = doubleArrayOf(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 105.0)

    fun totalHp(level: Int): Double {
        var total = 0.0
        for (it in ITEMS[level - 1]) total += it[1].toDouble() * (it[0] + 1)
        if (BOSS_HP[level - 1] > 0.0) total += BOSS_HP[level - 1]
        return total
    }
}
