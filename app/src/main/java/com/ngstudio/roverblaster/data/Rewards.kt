package com.ngstudio.roverblaster.data

import kotlin.math.max

/** Coins and gems in a chest or reward. */
data class Loot(val coins: Long, val gems: Long)

/**
 * Port of game/meta/rewards.gd: reward grants, fixed chest contents, the free chest timer and the
 * Coin Factory idle income. Also the Shop's gem exchange and factory upgrade (from shop_tab.gd).
 */
class Rewards internal constructor(private val g: GameData) {

    companion object {
        const val FREE_CHEST_SECONDS = 4 * 3600
        const val FACTORY_CAP_HOURS = 8.0
        /** Gems the Shop exchange takes. */
        const val EXCHANGE_GEMS = 10L
    }

    /** Rewards.now(): int(unix time). */
    fun now(): Long = g.clock.unixSeconds().toLong()

    private fun income(): Int = Econ.levelIncome(max(1, g.save.highestDone()))

    /** Fixed chest contents for the player's progress: "chest_wood" (default), "chest_gold", "chest_boss". */
    fun chestContents(kind: String = "chest_wood"): Loot {
        val inc = income().toLong()
        return when (kind) {
            "chest_boss" -> Loot(inc * 4, 5)
            "chest_gold" -> Loot(inc * 3, 3)
            else -> Loot(max(120L, inc * 2), 1)
        }
    }

    /** Rewards.grant(kind, amount): "coins", "gems" or "chest" (a gold chest, counts as opened). */
    fun grant(kind: String, amount: Long) = g.action {
        when (kind) {
            "coins" -> g.save.addCoins(amount)
            "gems" -> g.save.addGems(amount)
            "chest" -> {
                val c = chestContents("chest_gold")
                g.save.addCoins(c.coins)
                g.save.addGems(c.gems)
                g.save.data["chests_opened"] = Gd.toLong(g.save.data["chests_opened"]) + 1
            }
        }
        g.save.markDirty("rewards")
    }

    private fun daily(): Dict = Gd.dictAt(g.save.data, "daily")

    fun freeChestReady(): Boolean = now() >= Gd.toLong(daily()["chest_ready_at"] ?: 0L)

    /** Seconds until the next free chest (0 when ready). */
    fun freeChestLeft(): Long = max(0L, Gd.toLong(daily()["chest_ready_at"] ?: 0L) - now())

    /** Rewards.open_free_chest(): the wooden chest contents, or null when not ready yet. */
    fun openFreeChest(): Loot? = g.action {
        if (!freeChestReady()) return@action null
        val c = chestContents("chest_wood")
        g.save.addCoins(c.coins)
        g.save.addGems(c.gems)
        daily()["chest_ready_at"] = now() + FREE_CHEST_SECONDS
        g.save.data["chests_opened"] = Gd.toLong(g.save.data["chests_opened"]) + 1
        g.save.markDirty("chest")
        c
    }

    // ---------------------------------------------------------------- coin factory

    private fun factory(): Dict = Gd.dictAt(g.save.data, "factory")

    fun factoryLevel(): Int = Gd.toInt(factory()["level"] ?: 1L)

    /** Coins per hour. */
    fun factoryRate(): Double = max(40.0, income() * 0.9) * (1.0 + 0.25 * (factoryLevel() - 1))

    fun factoryCapHours(): Double = FACTORY_CAP_HOURS

    /**
     * Coins waiting in the factory. Like the GDScript, the very first call starts the factory
     * (stores last_claim = now, marks the save dirty) and returns 0.
     */
    fun factoryAmount(): Long {
        val last = Gd.toLong(factory()["last_claim"] ?: 0L)
        if (last == 0L) {
            factory()["last_claim"] = now()
            g.save.markDirty("factory")
            return 0
        }
        val hours = ((now() - last).toDouble() / 3600.0).coerceIn(0.0, factoryCapHours())
        return (hours * factoryRate()).toLong()
    }

    /** Rewards.factory_claim(): returns the coins collected (0 = nothing yet). */
    fun factoryClaim(): Long = g.action {
        val a = factoryAmount()
        if (a > 0) {
            g.save.addCoins(a)
            factory()["last_claim"] = now()
            g.save.markDirty("factory")
        }
        a
    }

    /** Gems for the next factory level. */
    fun factoryUpgradeCost(): Long = 25L * factoryLevel()

    /** Shop: spend [factoryUpgradeCost] gems for +1 factory level. */
    fun upgradeFactory(): Boolean = g.action {
        val flv = factoryLevel()
        if (!g.save.spend("gems", factoryUpgradeCost())) return@action false
        factory()["level"] = (flv + 1).toLong()
        g.save.markDirty("factory")
        true
    }

    /** Shop exchange: coins given for [EXCHANGE_GEMS] gems. */
    fun exchangeCoins(): Long = max(500, Econ.levelIncome(max(1, g.save.highestDone())) * 6).toLong()

    /** Shop exchange: 10 gems -> [exchangeCoins] coins. */
    fun exchangeGems(): Boolean = g.action {
        val coinsFor = exchangeCoins()
        if (!g.save.spend("gems", EXCHANGE_GEMS)) return@action false
        g.save.addCoins(coinsFor)
        true
    }
}
