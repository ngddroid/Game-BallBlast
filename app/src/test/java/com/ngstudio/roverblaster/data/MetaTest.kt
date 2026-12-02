package com.ngstudio.roverblaster.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Missions, deals, rewards, achievements, modes and loadout vs the real GDScript (Godot dump). */
class MetaTest {

    private fun setHighest(g: GameData, h: Int) {
        java.util.Arrays.fill(g.save.levels, 0.toByte())
        g.save.levels[1] = 2
        if (h > 0) g.save.levels[h] = 3
    }

    private fun dealsJson(list: List<Pair<Group, CatalogItem>>) = list.map { listOf(it.first.key, it.second.id, Deals.dealPrice(it.second)) }

    @Test
    fun perHighestLevelValuesMatchGodot() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        assertEquals(Fixtures.today, g.missions.today())
        for (e in Fixtures.dump["per_highest"]!!.arr) {
            val o = e.obj
            val h = o["h"]!!.i
            setHighest(g, h)
            assertEquals(o["highest"]!!.i, g.save.highestDone())
            val daily = Gd.dictAt(g.save.data, "daily")
            daily["mission_day"] = -1L
            daily["missions"] = mutableListOf<Any?>()
            assertTrue(g.missions.refresh())
            assertTreeEquals("missions h=$h", o["missions"]!!, daily["missions"])
            assertFalse("second refresh keeps today's missions", g.missions.refresh())
            val deals = g.deals.today()
            assertEquals("deals h=$h", o["deals"]!!.arr.map { d -> listOf(d.arr[0].s, d.arr[1].s, d.arr[2].l) },
                deals.map { listOf(it.group.key, it.item.id, it.price) })
            for (kind in listOf("chest_wood", "chest_gold", "chest_boss")) {
                val c = o[kind]!!.obj
                assertEquals("$kind h=$h", Loot(c["coins"]!!.l, c["gems"]!!.l), g.rewards.chestContents(kind))
            }
            val fr = o["factory"]!!.arr
            listOf(1, 2, 5).forEachIndexed { k, fl ->
                Gd.dictAt(g.save.data, "factory")["level"] = fl.toLong()
                assertEquals("factory rate h=$h lv=$fl", fr[k * 2].d, g.rewards.factoryRate(), 0.0)
                assertEquals(fr[k * 2 + 1].l, g.rewards.factoryUpgradeCost())
            }
            Gd.dictAt(g.save.data, "factory")["level"] = 1L
            assertEquals(o["daily_unlocked"]!!.b, g.daily.unlocked())
            assertEquals(o["endless_unlocked"]!!.b, g.endless.unlocked())
            assertEquals(o["bossrush_unlocked"]!!.b, g.bossRush.unlocked())
            assertEquals(o["bossrush_levels_single"]!!.arr.map { it.i }, g.bossRush.levels())
            assertEquals(o["planets_value"]!!.l, g.achievements.value("planets"))
            assertEquals(o["exchange"]!!.l, g.rewards.exchangeCoins())
        }
    }

    @Test
    fun missionsAndDealsForOtherDaysMatchGodot() {
        for (e in Fixtures.dump["missions_other_days"]!!.arr) {
            val o = e.obj
            val t = o["t"]!!.l
            val h = o["h"]!!.i
            assertTreeEquals("missions t=$t h=$h", o["missions"]!!, Missions.generate(t, h))
            assertEquals("deals t=$t h=$h", o["deals"]!!.arr.map { d -> listOf(d.arr[0].s, d.arr[1].s, d.arr[2].l) }, dealsJson(Deals.pick(t, h)))
        }
    }

    @Test
    fun loginTrackMatchesGodot() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        for (e in Fixtures.dump["login"]!!.arr) {
            val o = e.obj
            val st = o["state"]!!.arr
            val d = Gd.dictAt(g.save.data, "daily")
            d["login_day"] = st[0].l
            d["login_streak"] = st[1].l
            d["login_claimed"] = st[2].l
            assertEquals("index for $st", o["index"]!!.i, g.missions.loginIndex())
            setHighest(g, 20)
            g.save.data["coins"] = 0L
            g.save.data["gems"] = 0L
            val got = g.missions.claimLogin()
            val exp = o["got"]!!.arr
            if (exp.isEmpty()) assertNull(got) else assertEquals(RewardSpec(exp[0].s, exp[1].l), got)
            assertEquals(o["coins"]!!.l, g.coins())
            assertEquals(o["gems"]!!.l, g.gems())
            assertEquals(o["after"]!!.arr.map { it.l }, listOf(d["login_day"], d["login_streak"], d["login_claimed"]).map { Gd.toLong(it) })
            assertEquals(o["index_after"]!!.i, g.missions.loginIndex())
        }
    }

    @Test
    fun loginDaySixGivesGoldChest() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        setHighest(g, 20)
        val d = Gd.dictAt(g.save.data, "daily")
        d["login_day"] = Fixtures.today - 1
        d["login_streak"] = 5L
        val chest = g.rewards.chestContents("chest_gold")
        val r = g.claimDailyGift() as ActionResult.Ok
        assertEquals(chest, r.loot)
        assertEquals("DAY 6 GIFT", r.title)
        assertEquals(1L, Gd.toLong(g.save.data["chests_opened"]))
        assertEquals(chest.coins, g.coins())
        assertTrue(g.claimDailyGift() is ActionResult.NotReady)
        val track = g.loginTrack()
        assertEquals(listOf(true, true, true, true, true, true, false), track.map { it.got })
        assertEquals("★", track[5].amountText)
        assertEquals("150", track[0].amountText)
    }

    @Test
    fun bossRushLevelsMatchGodot() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        for (e in Fixtures.dump["bossrush"]!!.arr) {
            val r = e.arr
            setHighest(g, 0)
            for (l in r[1].arr) g.save.levels[l.i] = 3
            g.save.levels[r[0].i] = 3
            assertEquals(r[3].i, g.save.highestDone())
            assertEquals("bossrush ${r[0]}", r[2].arr.map { it.i }, g.bossRush.levels())
        }
    }

    @Test
    fun loadoutsAndPlayerLevelMatchGodot() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        for (e in Fixtures.dump["loadouts"]!!.arr) {
            val o = e.obj
            val sp = o["spec"]!!.arr
            val eq = Gd.dictAt(g.save.data, "equipped")
            eq["cannon"] = sp[0].s
            Gd.dictAt(Gd.dictAt(g.save.data, "owned"), "cannons")[sp[0].s] = sp[1].l
            eq["rover"] = sp[2].s
            eq["side"] = if (sp.size > 8) sp[8].s else ""
            val u = Gd.dictAt(g.save.data, "upgrades")
            u["power"] = sp[3].l
            u["rate"] = sp[4].l
            u["armor"] = sp[5].l
            u["magnet"] = sp[6].l
            u["crit"] = sp[7].l
            u["coin"] = sp[7].l
            val lo = g.loadout()
            val x = o["loadout"]!!.obj
            assertEquals(x["dmg"]!!.d, lo.dmg, 0.0)
            assertEquals(x["rate"]!!.d, lo.rate, 0.0)
            assertEquals(x["streams"]!!.i, lo.streams)
            assertEquals(x["crit"]!!.d, lo.crit, 0.0)
            assertEquals(x["hearts"]!!.i, lo.hearts)
            assertEquals(x["weapon"]!!.s, lo.weapon)
            assertEquals(x["magnet"]!!.d, lo.magnet, 0.0)
            assertEquals(x["super"]!!.s, lo.superId)
            assertEquals(x["pet"]!!.s, lo.pet)
            assertEquals(x["rover"]!!.s, lo.rover)
            assertEquals(x["dash_cd"]!!.d, lo.dashCd, 0.0)
            assertEquals(x["super_mul"]!!.d, lo.superMul, 0.0)
            assertEquals(x["side"]!!.s, lo.side)
            assertEquals(x["start_shield"]!!.b, lo.startShield)
            assertEquals(x["shield_every"]!!.d, lo.shieldEvery, 0.0)
            assertEquals(x["revive"]!!.i, lo.revive)
            assertEquals("FIREPOWER  " + o["firepower"]!!.s + " / sec", lo.firepowerText)
            assertEquals(o["coin_mul"]!!.d, g.player.coinMultiplier(), 0.0)
        }
        for (e in Fixtures.dump["player_level"]!!.arr) {
            assertEquals(e.arr[1].i, Player.levelForXp(e.arr[0].l))
        }
    }

    @Test
    fun achievementsMatchGodot() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        g.save.resetAll()
        setHighest(g, 120)
        for (l in 1..120) g.save.levels[l] = (if (l % 3 == 0) 3 or (7 shl 2) else 3 or (1 shl 2)).toByte()
        val st = Gd.dictAt(g.save.data, "stats")
        st["pops"] = 2500L
        st["bosses"] = 12L
        st["levels_won"] = 99L
        st["perfect"] = 5L
        st["coins_earned"] = 2000000L
        st["play_seconds"] = 18000L
        g.save.data["chests_opened"] = 26L
        Gd.dictAt(g.save.data, "upgrades")["power"] = 60L
        Gd.dictAt(g.save.data, "upgrades")["rate"] = 40L
        Gd.dictAt(g.save.data, "achievements")["pops"] = 1L
        val before = Fixtures.dump["ach_before"]!!.arr
        Achievements.DEFS.forEachIndexed { k, d ->
            val r = before[k].arr
            assertEquals(r[0].s, d.id)
            assertEquals("value ${d.id}", r[1].l, g.achievements.value(d.stat))
            assertEquals("tier ${d.id}", r[2].i, g.achievements.tier(d))
            assertEquals("claimed ${d.id}", r[3].i, g.achievements.claimed(d))
        }
        assertEquals(Fixtures.dump["ach_claimable"]!!.i, g.achievements.claimableCount())
        assertEquals(Fixtures.dump["total_stars"]!!.i, g.totalStars())
        val views = g.achievements()
        assertEquals("Silver · 2.5K / 25K", views[0].subtitle)
        assertEquals(8L, views[0].claimGems)
        assertEquals("Gold · Completed!", views.first { it.def.id == "coins" }.subtitle)
        val gems = Achievements.DEFS.map { g.achievements.claim(it) }
        assertEquals(Fixtures.dump["ach_claim_gems"]!!.arr.map { it.l }, gems)
        assertEquals(Fixtures.dump["ach_gems_after"]!!.l, g.gems())
        assertEquals(0, g.achievements.claimableCount())
        assertEquals("MAX", g.achievements().first { it.def.id == "coins" }.progressText)
    }

    @Test
    fun missionTrackingAndClaim() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        Gd.dictAt(g.save.data, "daily")["missions"] = Missions.generate(Fixtures.today, 50)
        Gd.dictAt(g.save.data, "daily")["mission_day"] = Fixtures.today
        val list = g.missions()
        val k = list.first().kind
        g.missions.track(k, 1_000_000)
        val m = g.missions().first()
        assertEquals(m.goal, m.progress)
        assertTrue(m.claimable)
        assertEquals(1, g.missions.claimable())
        val coins = g.coins()
        val gems = g.gems()
        val r = g.claimMission(0) as ActionResult.Ok
        assertEquals("+${Fmt.commas(m.reward.amount)} ${m.reward.kind}", r.message)
        if (m.reward.kind == "coins") assertEquals(coins + m.reward.amount, g.coins()) else assertEquals(gems + m.reward.amount, g.gems())
        assertTrue(g.missions().first().claimed)
        assertEquals(ActionResult.Invalid, g.claimMission(0))
        // claimed missions no longer track
        g.missions.track(k, 5)
        assertEquals(m.goal, g.missions().first().progress)
    }

    @Test
    fun missionsRegenerateOnANewDay() {
        val (g, clock) = gameAt(Fixtures.now.toDouble())
        assertTrue(g.ensureToday())
        assertFalse(g.ensureToday())
        val day1 = g.missions().map { it.text }
        clock.advance(86400.0)
        assertTrue(g.ensureToday())
        assertEquals(Fixtures.today + 1, Gd.toLong(Gd.dictAt(g.save.data, "daily")["mission_day"]))
        assertEquals(Missions.generate(Fixtures.today + 1, 0).map { Gd.dict(it)!!["text"] }, g.missions().map { it.text })
        assertTrue(day1.isNotEmpty())
    }
}
