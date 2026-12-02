package com.ngstudio.roverblaster.data

import kotlin.math.max
import kotlin.math.min

/** One achievement definition: [id, name, stat key, tier goals, icon]. */
data class AchievementDef(val id: String, val name: String, val stat: String, val goals: List<Long>, val icon: String)

/** What the quests tab shows for one achievement. */
data class AchievementView(
    val def: AchievementDef,
    /** Tiers reached (0..3). */
    val tier: Int,
    /** Tiers already claimed (0..3). */
    val claimed: Int,
    val value: Long,
    val nextGoal: Long,
    /** "", "Bronze", "Silver" or "Gold". */
    val tierName: String,
    /** "Bronze · 2.5K / 25K" or "Completed!". */
    val subtitle: String,
    /** Gems waiting to be claimed (0 when nothing to claim). */
    val claimGems: Long,
    /** Button text when nothing is claimable: "42%" or "MAX". */
    val progressText: String,
) {
    val claimable: Boolean get() = tier > claimed
}

/** Port of game/meta/achievements.gd: 14 achievements x 3 tiers with gem rewards. */
class Achievements internal constructor(private val g: GameData) {

    companion object {
        val DEFS = listOf(
            AchievementDef("pops", "Goo Getter", "pops", goals(100, 2000, 25000), "target"),
            AchievementDef("levels", "Star Traveller", "levels_won", goals(10, 100, 1000), "route"),
            AchievementDef("bosses", "Boss Buster", "bosses", goals(1, 10, 100), "crown"),
            AchievementDef("perfect", "Perfectionist", "perfect", goals(5, 50, 300), "star"),
            AchievementDef("coins", "Coin Collector", "coins_earned", goals(5000, 100000, 2000000), "coin"),
            AchievementDef("fever", "Fever Pitch", "fevers", goals(5, 50, 400), "flame"),
            AchievementDef("dash", "Dash Master", "dashes", goals(20, 200, 1500), "rocket"),
            AchievementDef("supers", "Super Star", "supers", goals(5, 60, 500), "lightning"),
            AchievementDef("time", "Dedicated", "play_seconds", goals(1800, 18000, 180000), "clock"),
            AchievementDef("shots", "Trigger Happy", "shots", goals(5000, 100000, 1000000), "target"),
            AchievementDef("chests", "Treasure Hunter", "chests", goals(3, 25, 150), "chest_gold"),
            AchievementDef("upgrades", "Tinkerer", "upgrades", goals(10, 100, 600), "garage"),
            AchievementDef("planets", "Explorer", "planets", goals(2, 5, 8), "route"),
            AchievementDef("stars", "Starlight", "stars", goals(30, 300, 3000), "star"),
        )

        val REWARD = listOf(3L, 8L, 20L)
        val TIER_NAMES = listOf("", "Bronze", "Silver", "Gold")

        fun def(id: String): AchievementDef? = DEFS.firstOrNull { it.id == id }

        private fun goals(vararg v: Int): List<Long> = v.map { it.toLong() }
    }

    fun value(stat: String): Long = when (stat) {
        "chests" -> Gd.toLong(g.save.data["chests_opened"] ?: 0L)
        "upgrades" -> Gd.dictAt(g.save.data, "upgrades").values.sumOf { Gd.toLong(it) }
        "planets" -> min(8, g.save.highestDone() / 50 + 1).toLong()
        "stars" -> g.save.totalStars().toLong()
        else -> g.save.stat(stat)
    }

    /** Highest tier reached (0..3). */
    fun tier(def: AchievementDef): Int {
        val v = value(def.stat)
        return def.goals.count { v >= it }
    }

    fun claimed(def: AchievementDef): Int = Gd.toInt(Gd.dictAt(g.save.data, "achievements")[def.id] ?: 0L)

    fun claimableCount(): Int = DEFS.count { tier(it) > claimed(it) }

    /** Achievements.claim(def): grants every reached-but-unclaimed tier; returns the gems. */
    fun claim(def: AchievementDef): Long = g.action {
        val t = tier(def)
        var c = claimed(def)
        var gems = 0L
        while (c < t) {
            gems += REWARD[c]
            c += 1
        }
        Gd.dictAt(g.save.data, "achievements")[def.id] = c.toLong()
        if (gems > 0) g.save.addGems(gems)
        gems
    }

    /**
     * Achievements.check(): tiers reached since the last check (Godot toasts
     * "Achievement: <name> <Bronze|Silver|Gold>"). Updates `ach_seen`. Godot runs this after every
     * battle, so the menus normally get an empty list.
     */
    fun check(): List<Pair<AchievementDef, Int>> {
        val seen = Gd.dict(g.save.data["ach_seen"]) ?: LinkedHashMap()
        val out = ArrayList<Pair<AchievementDef, Int>>()
        for (d in DEFS) {
            val t = tier(d)
            if (t > Gd.toInt(seen[d.id] ?: 0L)) {
                seen[d.id] = t.toLong()
                out.add(d to t)
            }
        }
        g.save.data["ach_seen"] = seen
        return out
    }

    fun view(def: AchievementDef): AchievementView {
        val t = tier(def)
        val c = claimed(def)
        val nextGoal = def.goals[min(t, 2)]
        val v = value(def.stat)
        val tierName = TIER_NAMES[t]
        var sub = if (t < 3) "${Fmt.num(v)} / ${Fmt.num(nextGoal)}" else "Completed!"
        if (tierName != "") sub = "$tierName · $sub"
        var gems = 0L
        for (k in c until t) gems += REWARD[k]
        val pct = if (t < 3) "${(100.0 * min(1.0, v.toDouble() / max(1.0, nextGoal.toDouble()))).toInt()}%" else "MAX"
        return AchievementView(def, t, c, v, nextGoal, tierName, sub, gems, pct)
    }

    fun views(): List<AchievementView> = DEFS.map { view(it) }
}
