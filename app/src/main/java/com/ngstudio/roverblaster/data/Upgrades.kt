package com.ngstudio.roverblaster.data

/** Port of game/meta/upgrades.gd: Power, Fire Rate, Armor, Magnet, Crit, Coin Bonus. */
class Upgrades internal constructor(private val g: GameData) {

    data class Def(val key: String, val name: String, val icon: String, val desc: String)

    companion object {
        val LIST = listOf(
            Def("power", "POWER", "target", "Damage per bolt"),
            Def("rate", "FIRE RATE", "lightning", "Bolts per second · extra streams at 12/24/36"),
            Def("armor", "ARMOR", "heart", "+1 heart"),
            Def("magnet", "MAGNET", "coin", "Pickup range"),
            Def("crit", "CRIT", "flame", "Chance of double damage"),
            Def("coin", "COIN BONUS", "gift", "More coins from every level"),
        )

        fun maxLevel(key: String): Int = when (key) {
            "rate" -> Econ.RATE_MAX
            "armor" -> Econ.ARMOR_MAX
            "magnet" -> Econ.MAGNET_MAX
            "crit" -> Econ.CRIT_MAX
            "coin" -> Econ.COINBONUS_MAX
            else -> Econ.POWER_MAX
        }

        /** Cost of the next level when the upgrade is at level `l`. */
        fun costAt(key: String, l: Int): Long = when (key) {
            "power" -> Econ.costPower(l)
            "rate" -> Econ.costRate(l)
            "armor" -> Econ.costArmor(l)
            "magnet" -> Econ.costMagnet(l)
            "crit" -> Econ.costCrit(l)
            "coin" -> Econ.costCoinBonus(l)
            else -> 0L
        }

        /** Upgrades.value_text(key, l): what the garage card shows for level `l`. */
        fun valueText(key: String, l: Int): String = when (key) {
            "power" -> if (Econ.dmgAt(l) >= 100.0) Fmt.num(Econ.dmgAt(l) * 10.0) else Gd.fixed(Econ.dmgAt(l), 1)
            "rate" -> Gd.fixed(Econ.rateAt(l), 1) + "/s ×" + Econ.streamsAt(l)
            "armor" -> "${2 + l} ♥"
            "magnet" -> "${Econ.magnetRadius(l).toInt()}"
            "crit" -> "${(Econ.critChance(l) * 100.0).toInt()}%"
            "coin" -> "+${(Econ.coinBonus(l) * 100.0).toInt()}%"
            else -> ""
        }

        /** The upgrade (power or rate) that adds the most DPS per coin at power `n` / rate `m`. */
        fun bestTipKey(n: Int, m: Int): String {
            val p = Econ.dmgAt(n) * Econ.rateAt(m) * Econ.streamsAt(m)
            val gp = (Econ.dmgAt(n + 1) * Econ.rateAt(m) * Econ.streamsAt(m) - p) / Econ.costPower(n).toDouble()
            var gr = -1.0
            if (m < Econ.RATE_MAX) gr = (Econ.dmgAt(n) * Econ.rateAt(m + 1) * Econ.streamsAt(m + 1) - p) / Econ.costRate(m).toDouble()
            return if (gr > gp) "rate" else "power"
        }

        fun def(key: String): Def? = LIST.firstOrNull { it.key == key }
    }

    fun level(key: String): Int = g.save.upgrade(key)

    fun maxed(key: String): Boolean = level(key) >= maxLevel(key)

    fun cost(key: String): Long = costAt(key, level(key))

    /** Upgrades.buy(key): false when maxed or not enough coins. Tracks the "upgrade" mission. */
    fun buy(key: String): Boolean = g.action {
        if (maxed(key)) return@action false
        if (!g.save.spend("coins", cost(key))) return@action false
        g.save.setUpgrade(key, level(key) + 1)
        g.missions.track("upgrade", 1)
        true
    }

    /** Upgrades.best_tip(): {"key", "name"} of the best next upgrade (power or rate). */
    fun bestTip(): Def {
        val key = bestTipKey(level("power"), level("rate"))
        return if (key == "rate") Def("rate", "FIRE RATE", "lightning", LIST[1].desc) else Def("power", "POWER", "target", LIST[0].desc)
    }
}
