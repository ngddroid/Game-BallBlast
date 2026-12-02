package com.ngstudio.roverblaster.data

import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/**
 * Port of game/meta/econ.gd: upgrade formulas and costs, coins per level and the expected-power
 * table (a "sensible spender" over all 10,000 levels). Pure functions; the table is built once.
 */
object Econ {
    const val RATE_MAX = 43
    const val POWER_MAX = 3000
    const val ARMOR_MAX = 1
    const val MAGNET_MAX = 20
    const val CRIT_MAX = 20
    const val COINBONUS_MAX = 25

    /** One row of the expected-player table: [p] DPS, [n] power level, [m] rate level, [hp] level HP, [income] coins. */
    data class Expected(val p: Double, val n: Int, val m: Int, val hp: Double, val income: Int)

    fun dmgAt(n: Int): Double = 1.0 + 0.6 * n + 0.012 * n * n

    fun rateAt(m: Int): Double = min(22.0, 6.5 + 0.36 * m)

    fun streamsAt(m: Int): Int = min(4, 1 + m / 12)

    fun costPower(n: Int): Long = Gd.round(10.0 + 6.0 * n.toDouble().pow(1.45)).toLong()

    fun costRate(m: Int): Long = Gd.round(15.0 + 12.0 * m.toDouble().pow(1.6)).toLong()

    fun costArmor(a: Int): Long = if (a < ARMOR_MAX) longArrayOf(6000L)[a] else 0L

    fun costMagnet(k: Int): Long = Gd.round(120.0 * 1.35.pow(k)).toLong()

    fun costCrit(k: Int): Long = Gd.round(400.0 * 1.4.pow(k)).toLong()

    fun costCoinBonus(k: Int): Long = Gd.round(300.0 * 1.33.pow(k)).toLong()

    fun magnetRadius(k: Int): Double = 170.0 + 22.0 * k

    fun critChance(k: Int): Double = 0.02 * k

    fun coinBonus(k: Int): Double = 0.04 * k

    fun incomeFor(hp: Double, dv: Double): Int =
        Gd.round((20.0 + max(hp, 1.0).pow(0.42) * 3.0) * (1.0 + 0.5 * dv)).toInt()

    private val table: Array<Expected> by lazy { build() }

    private fun build(): Array<Expected> {
        val out = arrayOfNulls<Expected>(Difficulty.MAX_LEVEL + 1)
        var n = 0
        var m = 0
        var coins = 0L
        for (level in 1..Difficulty.MAX_LEVEL) {
            val dv = Difficulty.d(level)
            var p = dmgAt(n) * rateAt(m) * streamsAt(m)
            val hp = if (level <= 10) StarterLevels.totalHp(level) else Difficulty.pressure(dv) * p * Difficulty.targetSeconds(dv)
            val income = incomeFor(hp, dv)
            out[level] = Expected(p, n, m, hp, income)
            coins += income
            while (true) {
                val cp = costPower(n)
                val cr = if (m < RATE_MAX) costRate(m) else 1L shl 60
                val gp = (dmgAt(n + 1) * rateAt(m) * streamsAt(m) - p) / cp.toDouble()
                val gr = if (m < RATE_MAX) (dmgAt(n) * rateAt(m + 1) * streamsAt(m + 1) - p) / cr.toDouble() else -1.0
                if (gp >= gr && coins >= cp) {
                    coins -= cp
                    n += 1
                } else if (gr > gp && coins >= cr) {
                    coins -= cr
                    m += 1
                } else {
                    break
                }
                p = dmgAt(n) * rateAt(m) * streamsAt(m)
            }
        }
        out[0] = out[1]
        @Suppress("UNCHECKED_CAST")
        return out as Array<Expected>
    }

    fun expected(level: Int): Expected = table[level.coerceIn(1, Difficulty.MAX_LEVEL)]

    fun expectedDps(level: Int): Double = expected(level).p

    fun levelHp(level: Int): Double = expected(level).hp

    fun levelIncome(level: Int): Int = expected(level).income
}
