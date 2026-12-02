package com.ngstudio.roverblaster.data

import kotlin.math.max
import kotlin.math.min

/** A reward line: kind "coins" | "gems" | "chest" and an amount. */
data class RewardSpec(val kind: String, val amount: Long)

/** One daily mission as stored in the save (`daily.missions[i]`). */
data class Mission(
    val index: Int,
    val kind: String,
    val text: String,
    val goal: Long,
    val progress: Long,
    val reward: RewardSpec,
    val claimed: Boolean,
) {
    val done: Boolean get() = progress >= goal
    val claimable: Boolean get() = !claimed && done
    val fraction: Double get() = progress.toDouble() / max(1.0, goal.toDouble())
    /** Quests card subtitle: "40 / 60   ·   reward 180 coins". */
    val subtitle: String get() = "$progress / $goal   ·   reward ${Fmt.commas(reward.amount)} ${reward.kind}"
    /** Toast after claiming: "+180 coins". */
    val claimToast: String get() = "+${Fmt.commas(reward.amount)} ${reward.kind}"
}

/** One tile of the 7-day login track. */
data class LoginTile(val day: Int, val reward: RewardSpec, val got: Boolean, val now: Boolean) {
    /** "D1".."D7". */
    val label: String get() = "D$day"
    /** Amount shown on the tile ("★" for the chest). */
    val amountText: String get() = if (reward.kind != "chest") Fmt.num(reward.amount) else "★"
    /** Icon name used by the Godot UI: coin, gem or chest_gold. */
    val icon: String get() = if (reward.kind == "coins") "coin" else if (reward.kind == "gems") "gem" else "chest_gold"
}

/** Port of game/meta/missions.gd: 3 daily missions from a template pool and the 7-day login track. */
class Missions internal constructor(private val g: GameData) {

    data class Template(val kind: String, val text: String, val goals: IntArray, val rewardKind: String, val rewardValue: Double)

    companion object {
        val TEMPLATES = listOf(
            Template("pops", "Pop %d Gloobs", intArrayOf(60, 150, 300), "coins", 1.0),
            Template("levels", "Win %d levels", intArrayOf(2, 4, 6), "coins", 1.5),
            Template("coins", "Collect %d coins", intArrayOf(300, 1000, 3000), "gems", 2.0),
            Template("flawless", "Win %d levels without losing a heart", intArrayOf(1, 2, 3), "gems", 3.0),
            Template("boss", "Defeat %d boss", intArrayOf(1, 1, 2), "gems", 4.0),
            Template("fever", "Trigger FEVER %d times", intArrayOf(2, 4, 6), "coins", 1.2),
            Template("dash", "Dash %d times", intArrayOf(5, 12, 25), "coins", 1.0),
            Template("super", "Use your Super %d times", intArrayOf(2, 4, 8), "coins", 1.3),
            Template("upgrade", "Buy %d upgrades", intArrayOf(2, 4, 8), "coins", 1.0),
        )

        val LOGIN_REWARDS = listOf(
            RewardSpec("coins", 150), RewardSpec("gems", 2), RewardSpec("coins", 400), RewardSpec("gems", 4),
            RewardSpec("coins", 900), RewardSpec("chest", 1), RewardSpec("gems", 12),
        )

        /**
         * The missions Missions.refresh() creates for UTC day `t` when the player's highest
         * completed level is `highest` (seed t * 31 + 7, Godot PCG32). Same dictionaries as GDScript.
         */
        fun generate(t: Long, highest: Int): GdList {
            val rng = GodotRandom()
            rng.seed = t * 31 + 7
            var pool = TEMPLATES.toMutableList()
            if (highest < 10) pool = pool.filter { it.kind != "boss" && it.kind != "flawless" }.toMutableList()
            val tier = if (highest < 40) 0 else if (highest < 300) 1 else 2
            val list = ArrayList<Any?>()
            repeat(3) {
                val k = (rng.randi() % pool.size).toInt()
                val tpl = pool.removeAt(k)
                val goal = tpl.goals[tier]
                val amount: Long = if (tpl.rewardKind == "coins") {
                    (Gd.round(max(150.0, Econ.levelIncome(max(1, highest)) * 3.0) * tpl.rewardValue / 10.0) * 10).toLong()
                } else {
                    tpl.rewardValue.toLong()
                }
                list.add(linkedMapOf<String, Any?>(
                    "kind" to tpl.kind, "text" to tpl.text.replace("%d", goal.toString()), "goal" to goal.toLong(),
                    "progress" to 0L, "reward" to mutableListOf<Any?>(tpl.rewardKind, amount), "claimed" to false,
                ))
            }
            return list
        }
    }

    /** Missions.today(): the UTC day number int(unix_time / 86400). */
    fun today(): Long = (g.clock.unixSeconds() / 86400.0).toLong()

    private fun daily(): Dict = Gd.dictAt(g.save.data, "daily")

    private fun missionDicts(): GdList = Gd.listAt(daily(), "missions")

    /** Missions.refresh(): regenerates today's missions if the stored day differs. Returns true if it did. */
    fun refresh(): Boolean {
        val d = daily()
        val t = today()
        if (Gd.toLong(d["mission_day"] ?: -1L) == t && missionDicts().isNotEmpty()) return false
        d["missions"] = generate(t, g.save.highestDone())
        d["mission_day"] = t
        g.save.markDirty("missions")
        return true
    }

    /** Missions.track(kind, n). In the menus only "upgrade" is tracked (Upgrades.buy). */
    fun track(kind: String, n: Long) {
        refresh()
        for (m in missionDicts()) {
            val md = Gd.dict(m) ?: continue
            if (md["kind"] == kind && !Gd.truthy(md["claimed"])) {
                md["progress"] = min(Gd.toLong(md["goal"]), Gd.toLong(md["progress"]) + n)
            }
        }
        g.save.markDirty("missions")
    }

    /** Today's missions (refreshes first, like the Quests tab). */
    fun list(): List<Mission> {
        refresh()
        return missionDicts().mapIndexedNotNull { i, m -> Gd.dict(m)?.let { toMission(i, it) } }
    }

    private fun toMission(i: Int, m: Dict): Mission {
        val rw = Gd.list(m["reward"]) ?: mutableListOf()
        return Mission(
            i, Gd.str(m["kind"] ?: ""), Gd.str(m["text"] ?: ""), Gd.toLong(m["goal"]), Gd.toLong(m["progress"]),
            RewardSpec(Gd.str(rw.getOrNull(0) ?: ""), Gd.toLong(rw.getOrNull(1))), Gd.truthy(m["claimed"]),
        )
    }

    fun claimable(): Int {
        refresh()
        return missionDicts().count { m -> Gd.dict(m)?.let { !Gd.truthy(it["claimed"]) && Gd.toLong(it["progress"]) >= Gd.toLong(it["goal"]) } == true }
    }

    /** Missions.claim(m): returns the granted reward, or null if not claimable. */
    fun claim(index: Int): RewardSpec? = g.action {
        val m = Gd.dict(missionDicts().getOrNull(index)) ?: return@action null
        if (Gd.truthy(m["claimed"]) || Gd.toLong(m["progress"]) < Gd.toLong(m["goal"])) return@action null
        m["claimed"] = true
        val rw = Gd.list(m["reward"]) ?: mutableListOf()
        val spec = RewardSpec(Gd.str(rw.getOrNull(0) ?: ""), Gd.toLong(rw.getOrNull(1)))
        g.rewards.grant(spec.kind, spec.amount)
        spec
    }

    // ---------------------------------------------------------------- login track

    /** Index (0..6) of today's login reward, or -1 when already claimed today. */
    fun loginIndex(): Int {
        val d = daily()
        val t = today()
        if (Gd.toLong(d["login_claimed"] ?: -1L) == t) return -1
        val last = Gd.toLong(d["login_day"] ?: -1L)
        val streak = Gd.toLong(d["login_streak"] ?: 0L)
        if (last == t - 1) return (streak % 7).toInt()
        return 0
    }

    /** Missions.claim_login(): grants today's reward; null when already claimed today. */
    fun claimLogin(): RewardSpec? = g.action {
        val idx = loginIndex()
        if (idx < 0) return@action null
        val d = daily()
        val t = today()
        d["login_streak"] = (idx + 1).toLong()
        d["login_day"] = t
        d["login_claimed"] = t
        val rw = LOGIN_REWARDS[idx]
        g.rewards.grant(rw.kind, rw.amount)
        rw
    }

    /** The quests tab's LoginTrack tiles (which days are collected / ready now). */
    fun loginTrack(): List<LoginTile> {
        val idx = loginIndex()
        val claimedToday = idx < 0
        val streak = Gd.toLong(daily()["login_streak"] ?: 0L)
        val cur = if (idx >= 0) idx.toLong() else (streak - 1) % 7
        return (0 until 7).map { i ->
            LoginTile(i + 1, LOGIN_REWARDS[i], i < cur || (claimedToday && i.toLong() == cur), i.toLong() == cur && !claimedToday)
        }
    }
}
