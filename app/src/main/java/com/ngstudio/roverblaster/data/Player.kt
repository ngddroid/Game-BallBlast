package com.ngstudio.roverblaster.data

import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/** Player.loadout(): the battle loadout from the save (Godot computes its own copy in battle). */
data class Loadout(
    val dmg: Double,
    val rate: Double,
    val streams: Int,
    val crit: Double,
    val hearts: Int,
    val weapon: String,
    val magnet: Double,
    val superId: String,
    val pet: String,
    val rover: String,
    val dashCd: Double,
    val superMul: Double,
    /** Side weapon id ("" = none). */
    val side: String = "",
    /** Tread Tank, Bulldozer: every level starts with a shield. */
    val startShield: Boolean = false,
    /** Lunar Lander: a fresh shield every N seconds (0 = never). */
    val shieldEvery: Double = 0.0,
    /** Ambulance, Pumpkin Coach: free revives per level. */
    val revive: Int = 0,
) {
    /** Damage per second the garage shows: dmg * rate * streams. */
    val firepower: Double get() = dmg * rate * streams
    /** Garage header: "FIREPOWER  1.2K / sec". */
    val firepowerText: String get() = "FIREPOWER  ${Fmt.num(firepower)} / sec"
}

/** One avatar of the profile picker (1..8, unlocked by player level). */
data class Avatar(val id: Int, val unlockLevel: Int, val unlocked: Boolean, val equipped: Boolean) {
    /** Text on a locked avatar button: "LV4". */
    val lockedLabel: String get() = "LV$unlockLevel"
}

/**
 * Port of game/meta/player.gd, the menu parts of progress.gd (dash unlock, coin multiplier,
 * revive price) and the player level / avatar rules of profile_dialog.gd and home.gd.
 */
class Player internal constructor(private val g: GameData) {

    companion object {
        const val REVIVE_GEMS = 10L
        const val AVATAR_COUNT = 8

        /** ProfileDialog.player_level(): 1 + int(sqrt(xp / 40)). */
        fun levelForXp(xp: Long): Int = 1 + sqrt(xp / 40.0).toInt()

        /** Avatar `i` (1..8) needs player level (i - 1) * 3 + 1. */
        fun avatarUnlockLevel(i: Int): Int = (i - 1) * 3 + 1
    }

    fun loadout(): Loadout {
        val u = Gd.dictAt(g.save.data, "upgrades")
        val eq = Gd.dictAt(g.save.data, "equipped")
        val n = Gd.toInt(u["power"] ?: 0L)
        val m = Gd.toInt(u["rate"] ?: 0L)
        val cannon = Gd.str(eq["cannon"] ?: "blaster")
        val stars = Gd.toInt(Gd.dictAt(Gd.dictAt(g.save.data, "owned"), "cannons")[cannon] ?: 1L)
        val rover = Gd.str(eq["rover"] ?: "classic_zip")
        val pk = Catalog.PERKS[rover] ?: Perks()
        val hearts = 2 + Gd.toInt(u["armor"] ?: 0L) + pk.hearts
        val mag = Econ.magnetRadius(Gd.toInt(u["magnet"] ?: 0L)) * pk.magnet
        return Loadout(
            dmg = Econ.dmgAt(n) * (1.0 + 0.06 * (stars - 1)) * (1.0 + pk.dmg),
            rate = Econ.rateAt(m) * (1.0 + pk.rate),
            streams = min(5, Econ.streamsAt(m) + (if (stars >= 5) 1 else 0)),
            crit = Econ.critChance(Gd.toInt(u["crit"] ?: 0L)) + pk.crit,
            hearts = hearts,
            weapon = cannon,
            magnet = mag,
            superId = Gd.str(eq["super"] ?: "mega_beam"),
            pet = Gd.str(eq["pet"] ?: ""),
            rover = rover,
            dashCd = pk.dashCd,
            superMul = 1.0 + pk.superAdd,
            side = Gd.str(eq["side"] ?: ""),
            startShield = pk.shield,
            shieldEvery = pk.shieldEvery,
            revive = pk.revive,
        )
    }

    fun xp(): Long = Gd.toLong(g.save.data["xp"])

    fun level(): Int = levelForXp(xp())

    /** Progress (0..1) of the XP ring around the avatar (home.gd AvatarButton). */
    fun levelFraction(): Double {
        val xp = xp()
        val lvl = 1 + sqrt(xp / 40.0).toInt()
        val needNow = 40L * (lvl - 1) * (lvl - 1)
        val needNext = 40L * lvl * lvl
        return (xp - needNow).toDouble() / max(1.0, (needNext - needNow).toDouble())
    }

    fun avatarId(): Int = Gd.toInt(Gd.dictAt(g.save.data, "equipped")["avatar"] ?: 1L)

    fun avatars(): List<Avatar> {
        val lvl = level()
        val eq = avatarId()
        return (1..AVATAR_COUNT).map { i -> Avatar(i, avatarUnlockLevel(i), lvl >= avatarUnlockLevel(i), eq == i) }
    }

    /** Progress.dash_unlocked(): the double-tap dash is available from level 6. */
    fun dashUnlocked(): Boolean = g.save.isDone(5) || g.save.currentLevel() >= 6

    /** Progress.coin_multiplier(): Coin Bonus upgrade plus the Candy Cart's +10%. */
    fun coinMultiplier(): Double {
        var m = 1.0 + Econ.coinBonus(g.save.upgrade("coin"))
        m += (Catalog.PERKS[Gd.str(Gd.dictAt(g.save.data, "equipped")["rover"] ?: "")]?.coins ?: 0.0)
        return m
    }
}
