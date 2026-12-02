package com.ngstudio.roverblaster.data

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The facade: menu actions with the GDScript flows, notifications, battle handover. */
class GameDataTest {

    private fun win(g: GameData, upTo: Int) {
        for (l in 1..upTo) g.save.complete(l, 1)
    }

    @Test
    fun freshSaveDefaults() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        assertEquals(0L, g.coins())
        assertEquals(1, g.currentLevel())
        assertEquals(1, g.playerLevel())
        assertEquals("blaster", g.equipped(Group.CANNONS))
        assertEquals("sky", g.uiTheme().id)
        assertEquals(Settings(0.8, 0.9, 1, "auto", 60, false, true, false, "en"), g.settings())
        assertFalse(g.onboardingDone())
        assertTrue(g.rewards.freeChestReady())
        assertEquals(0, g.loginIndex())
        assertFalse(g.shouldShowDailyGiftPopup())
        val p = g.playTab()
        assertEquals("LEVEL 1  ·  DAY", p.titleTop)
        assertEquals("Candy Moon", p.titleName)
        assertEquals("BOSS AT LEVEL 10", p.pathLabel)
        assertEquals("POWER +1", p.tipTitle)
        assertEquals("10 coins", p.tipSub)
        assertEquals("0 of 3 open", p.modesHint)
        assertEquals("Ready!", p.rewardsHint)
        assertEquals(10, p.path.size)
        assertTrue(p.path[0].current)
        assertTrue(p.path[9].boss)
    }

    @Test
    fun upgradesSpendTrackAndMax() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        assertEquals(ActionResult.NotEnough("coins"), g.buyUpgrade("power"))
        g.debugAddCoins(100000)
        g.ensureToday()
        val before = g.coins()
        assertTrue(g.buyUpgrade("power").ok)
        assertEquals(before - 10, g.coins())
        assertEquals(1, g.save.upgrade("power"))
        assertTrue(g.buyUpgrade("armor").ok)
        assertEquals(ActionResult.Maxed, g.buyUpgrade("armor"))
        assertEquals(ActionResult.Invalid, g.buyUpgrade("nope"))
        val card = g.upgradeCards().first { it.def.key == "armor" }
        assertEquals("MAX", card.buttonText)
        assertEquals("Lv 1   3 ♥\n+1 heart", card.subtitle)
        val pw = g.upgradeCards().first { it.def.key == "power" }
        assertEquals("Lv 1   1.6  →  2.2\nDamage per bolt", pw.subtitle)
        assertEquals("16", pw.buttonText)
        // the "upgrade" mission (if today has one) counted both purchases
        g.missions().firstOrNull { it.kind == "upgrade" }?.let { assertEquals(minOf(2L, it.goal), it.progress) }
    }

    @Test
    fun garageBuyLockEquipAndStars() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        val r = g.buy(Group.CANNONS, "twin_spread")
        assertEquals(ActionResult.Locked(20, "Reach Level 20 to unlock Twin Spread"), r)
        assertEquals(ItemState.LOCKED, g.items(Group.CANNONS).first { it.item.id == "twin_spread" }.state)
        assertEquals("LV 20", g.items(Group.CANNONS).first { it.item.id == "twin_spread" }.buttonText)
        win(g, 19)
        assertEquals(ItemState.BUYABLE, g.items(Group.CANNONS).first { it.item.id == "twin_spread" }.state)
        assertEquals(ActionResult.NotEnough("coins"), g.buy(Group.CANNONS, "twin_spread"))
        g.debugAddCoins(50000)
        g.debugAddGems(100)
        val ok = g.buy(Group.CANNONS, "twin_spread") as ActionResult.Ok
        assertEquals("UNLOCKED!", ok.title)
        assertEquals("Twin Spread is yours and equipped.", ok.message)
        assertEquals("twin_spread", g.equipped(Group.CANNONS))
        assertEquals(50000L - 2500, g.coins())
        val card = g.items(Group.CANNONS).first { it.item.id == "twin_spread" }
        assertEquals(ItemState.EQUIPPED, card.state)
        assertEquals("Twin Spread  ★", card.title)
        assertEquals(3000L to 3L, card.starCost)
        assertEquals("★ 3K", card.starButtonText)
        assertEquals(ItemState.OWNED, g.items(Group.CANNONS)[0].state)
        assertEquals("EQUIP", g.items(Group.CANNONS)[0].buttonText)
        val star = g.starUpCannon("twin_spread") as ActionResult.Ok
        assertEquals("Cannon star up! +6% damage", star.message)
        assertEquals(2, g.catalog.cannonStars("twin_spread"))
        assertEquals(100L - 3, g.gems())
        assertEquals(1.06, g.loadout().dmg, 1e-12)
        assertTrue(g.equip(Group.CANNONS, "blaster").ok)
        assertEquals(ActionResult.Invalid, g.equip(Group.CANNONS, "rocket_pod"))
        // pets: "No pet" is always owned and equipped by default
        val pets = g.items(Group.PETS)
        assertEquals("No pet", pets[0].item.name)
        assertEquals(ItemState.EQUIPPED, pets[0].state)
        // gem items
        win(g, 99)
        g.debugAddGems(100)
        assertTrue(g.buy(Group.ROVERS, "star_shuttle").ok)
        assertEquals(197L - 60, g.gems())
        assertEquals(170.0 * 1.35, g.loadout().magnet, 1e-9)
    }

    @Test
    fun unlockItemByAdPersistsAcrossReload() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        assertEquals(ItemState.LOCKED, g.items(Group.CANNONS).first { it.item.id == "scatter_gun" }.state)
        assertEquals(ItemState.LOCKED, g.items(Group.CANNONS).first { it.item.id == "spiral_blaster" }.state)

        val ok1 = g.unlockItemByAd(Group.CANNONS, "scatter_gun") as ActionResult.Ok
        assertEquals("UNLOCKED!", ok1.title)
        assertEquals("Scatter Gun is yours and equipped.", ok1.message)
        assertEquals(ItemState.EQUIPPED, g.items(Group.CANNONS).first { it.item.id == "scatter_gun" }.state)

        // Simulate returning from a battle (reload save from disk)
        g.prepareBattle()
        g.battleFinished()
        assertTrue(g.catalog.owned(Group.CANNONS, "scatter_gun"))
        assertEquals(ItemState.EQUIPPED, g.items(Group.CANNONS).first { it.item.id == "scatter_gun" }.state)

        assertTrue(g.unlockItemByAd(Group.CANNONS, "spiral_blaster").ok)
        g.prepareBattle()
        g.battleFinished()
        assertEquals(ItemState.OWNED, g.items(Group.CANNONS).first { it.item.id == "scatter_gun" }.state)
        assertEquals(ItemState.EQUIPPED, g.items(Group.CANNONS).first { it.item.id == "spiral_blaster" }.state)
    }

    @Test
    fun shopThemesTrailsAndUiThemes() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        g.debugAddCoins(20000)
        val themes = g.items(Group.THEMES)
        assertEquals("✓ ON", themes[0].buttonText)
        assertEquals("1.5K", themes[1].buttonText)
        assertEquals("LV 51", themes[2].buttonText)
        assertEquals(ActionResult.Locked(51, "Reach Coral Lagoon (Level 51) first"), g.buy(Group.THEMES, "planet_1"))
        assertTrue(g.buy(Group.THEMES, "planet_0").ok)
        assertEquals("planet_0", g.equipped(Group.THEMES))
        assertEquals("USE", g.items(Group.THEMES)[0].buttonText)
        assertTrue(g.equip(Group.THEMES, "").ok)
        assertTrue(g.buy(Group.TRAILS, "rose").ok)
        assertEquals("rose", g.equipped(Group.TRAILS))
        assertEquals(listOf("USE", "IN USE", "4K", "6K", "30"), g.items(Group.TRAILS).map { it.buttonText })
        assertEquals(ActionResult.NotEnough("gems"), g.buy(Group.TRAILS, "rainbow"))
        assertTrue(g.buy(Group.UI_THEMES, "ocean").ok)
        assertEquals("ocean", g.uiTheme().id)
        assertEquals(listOf("", "1.5K", "2.5K", "✓", "6K", "6K"), g.items(Group.UI_THEMES).map { it.buttonText })
        assertEquals(20000L - 1500 - 2000 - 4000, g.coins())
    }

    @Test
    fun dealsAreThirtyPercentOff() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        win(g, 40)
        g.debugAddCoins(100000)
        g.debugAddGems(100)
        val deals = g.deals()
        assertEquals(3, deals.size)
        val d = deals.first()
        assertEquals((d.item.price * 0.7).toLong(), d.price)
        val coins = g.coins()
        val gems = g.gems()
        val r = g.buyDeal(d) as ActionResult.Ok
        assertEquals("DEAL!", r.title)
        assertEquals("${d.item.name} unlocked. Equip it in the Garage.", r.message)
        if (d.item.currency == "coins") assertEquals(coins - d.price, g.coins()) else assertEquals(gems - d.price, g.gems())
        assertTrue(g.deals().first().owned)
        assertEquals(ActionResult.Invalid, g.buyDeal(d))
        assertTrue(g.deals()[1].subtitle.startsWith("-30% today only · "))
    }

    @Test
    fun freeChestFactoryExchange() {
        val (g, clock) = gameAt(Fixtures.now.toDouble())
        val chest = g.freeChest()
        assertEquals("OPEN", chest.buttonText)
        assertEquals("Contains 120 coins + 1 gem", chest.subtitle)
        val r = g.openFreeChest() as ActionResult.Ok
        assertEquals(Loot(120, 1), r.loot)
        assertEquals("4h 00m", g.freeChest().buttonText)
        assertEquals(ActionResult.NotReady("Next free chest in 4h 00m"), g.openFreeChest())
        clock.advance(4 * 3600.0)
        assertTrue(g.openFreeChest().ok)
        assertEquals(2L, Gd.toLong(g.save.data["chests_opened"]))

        // factory: the first look starts it
        assertEquals(0L, g.factory().amount)
        assertEquals(ActionResult.NotReady("The Coin Factory is still working…"), g.claimFactory())
        clock.advance(1800.0)
        assertEquals(20L, g.factory().amount)
        assertFalse(g.factory().claimReady)
        clock.advance(100 * 3600.0)
        assertEquals(320L, g.factory().amount) // capped at 8 h * 40/h
        assertEquals("Makes 40 coins per hour (up to 8 h). Upgrade: +25%", g.factory().subtitle)
        val coins = g.coins()
        assertEquals(ActionResult.Ok("+320 coins from the factory!", Loot(320, 0)), g.claimFactory())
        assertEquals(coins + 320, g.coins())
        assertEquals(ActionResult.NotEnough("gems"), g.upgradeFactory())
        g.debugAddGems(30)
        assertTrue(g.upgradeFactory().ok)
        assertEquals(2, g.factory().level)
        assertEquals(50L, g.factory().upgradeCost)
        assertEquals(50.0, g.factory().ratePerHour, 0.0)
        // exchange 10 gems -> max(500, income * 6)
        g.debugAddGems(10)
        assertEquals("Trade 10 gems for 500 coins", g.exchange().subtitle)
        val c2 = g.coins()
        assertTrue(g.exchangeGems().ok)
        assertEquals(c2 + 500, g.coins())
        assertEquals(ActionResult.NotEnough("gems"), g.exchangeGems())
    }

    @Test
    fun dailyGiftStreak() {
        val (g, clock) = gameAt(Fixtures.now.toDouble())
        val r1 = g.claimDailyGift() as ActionResult.Ok
        assertEquals("DAY 1 GIFT", r1.title)
        assertEquals(Loot(150, 0), r1.loot)
        assertEquals(ActionResult.NotReady("Gift claimed today. See you tomorrow!"), g.claimDailyGift())
        clock.advance(86400.0)
        assertEquals(Loot(0, 2), (g.claimDailyGift() as ActionResult.Ok).loot)
        clock.advance(2 * 86400.0) // missed a day: back to day 1
        assertEquals("DAY 1 GIFT", (g.claimDailyGift() as ActionResult.Ok).title)
        win(g, 1)
        clock.advance(86400.0)
        assertTrue(g.shouldShowDailyGiftPopup())
        assertTrue(g.badges().quests >= 1)
    }

    @Test
    fun avatarsAndPlayerLevel() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        assertEquals(ActionResult.Locked(4, "Reach player level 4 to unlock"), g.setAvatar(2))
        g.save.data["xp"] = 360L // level 4
        assertEquals(4, g.playerLevel())
        assertEquals(0.0, g.playerLevelFraction(), 0.0)
        assertTrue(g.setAvatar(2).ok)
        assertEquals(2, g.avatarId())
        assertEquals(listOf(true, true, false), g.avatars().take(3).map { it.unlocked })
        assertEquals("LV7", g.avatars()[2].lockedLabel)
        g.save.data["xp"] = 370L
        assertEquals(10.0 / 280.0, g.playerLevelFraction(), 1e-12)
    }

    @Test
    fun settingsKeepGodotTypes() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        g.setMusic(0.5)
        g.setVibration(2)
        g.setQuality("low")
        g.setFps(90)
        g.setFocus(true)
        val st = Gd.dictAt(g.save.data, "settings")
        assertEquals(0.5, st["music"])
        assertEquals(2L, st["vibration"])
        assertEquals("low", st["quality"])
        assertEquals(90L, st["fps"])
        assertEquals(true, st["focus"])
        g.toggleQuickSetting("music")
        assertEquals(0.0, st["music"])
        g.toggleQuickSetting("music")
        assertEquals(0.85, st["music"])
        g.toggleQuickSetting("vibration")
        assertEquals(0L, st["vibration"])
        // persisted
        val g2 = GameData(g.dir)
        assertEquals(Settings(0.85, 0.9, 0, "low", 90, true, true, false, "en"), g2.settings())
    }

    @Test
    fun modesUnlockAndDailyChallenge() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        assertEquals(ActionResult.NotReady("Daily Challenge unlocks at Level 12"), g.canStartMode("daily"))
        assertEquals("Unlocks at Level 15", g.modes()[1].subtitle)
        win(g, 30)
        assertTrue(g.canStartMode("daily").ok)
        assertEquals("Daily ready!", g.playTab().modesHint)
        assertTrue(g.badges().modes)
        assertEquals("A new hand-picked level every day", g.modes()[0].subtitle)
        g.daily.markDone()
        assertEquals(ActionResult.NotReady("Today's challenge is done. Come back tomorrow!"), g.canStartMode("daily"))
        assertEquals("3 of 3 open", g.playTab().modesHint)
        val c = g.dailyChallenge()
        val d = Fixtures.today
        var base = (30 + 3 + (d % 7).toInt()).coerceIn(11, 10000)
        if (base % 10 == 0) base -= 1
        assertEquals(base, c.baseLevel)
        assertEquals(Daily.TWISTS[(d % 5).toInt()], c.twist)
        assertEquals((d % 8).toInt(), c.planet)
        assertEquals(listOf(10, 20, 30), g.bossRush.levels())
        val p = g.playTab()
        assertEquals("LEVEL 31  ·  DAY", p.titleTop)
        assertEquals("BOSS AT LEVEL 40", p.pathLabel)
        val boss = g.level(40)
        assertEquals("Mecha Gloob", boss.bossName)
        assertTrue(g.dashUnlocked())
    }

    @Test
    fun statsRows() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        g.save.statAdd("shots", 100)
        g.save.statAdd("hits", 120)
        g.save.statAdd("play_seconds", 3 * 3600 + 7 * 60)
        g.save.statAdd("pops", 1234567)
        val rows = g.stats().associate { it.label to it.value }
        assertEquals("75%", rows["Accuracy"])
        assertEquals("3h 07m", rows["Play time"])
        assertEquals("1,234,567", rows["Gloobs popped"])
        assertEquals("0", rows["Best Endless wave"])
        assertEquals("Levels won: 0   ·   Stars: 0   ·   Bosses: 0", g.profileStatsLine())
    }

    @Test
    fun listenersVersionAndAutoFlush() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        val seen = ArrayList<Set<String>>()
        g.addListener { _, keys -> seen.add(keys) }
        val v0 = g.version
        g.missions() // getter: may write today's missions, but must not notify
        assertEquals(v0, g.version)
        assertTrue(seen.isEmpty())
        g.debugAddCoins(500)
        assertEquals(v0 + 1, g.version)
        assertEquals(1, seen.size)
        assertTrue("coins" in seen[0])
        assertFalse(g.save.dirty)
        assertEquals(500L, Gd.toLong(SaveStore(tempDir()).read(g.save.file)["coins"]))
        // one action = one notification, even when it touches many keys
        g.openFreeChest()
        assertEquals(2, seen.size)
        g.autoFlush = false
        g.debugAddGems(1)
        assertTrue(g.save.dirty)
        assertTrue(g.flush())
        assertFalse(g.save.dirty)
    }

    @Test
    fun battleHandoverLocksActionsAndReloads() {
        val dir = tempDir()
        val (g, _) = gameAt(Fixtures.now.toDouble(), dir)
        g.debugAddCoins(1000)
        assertTrue(g.prepareBattle())
        assertTrue(g.battleRunning)
        val day = Gd.toLong(Gd.dictAt(g.save.data, "daily")["mission_day"])
        assertEquals(Fixtures.today, day)
        assertEquals(ActionResult.BattleRunning, g.buyUpgrade("power"))
        assertEquals(ActionResult.BattleRunning, g.debugAddCoins(5))
        // "Godot" writes the file at the end of the battle
        val other = SaveStore(dir)
        other.addCoins(250)
        other.complete(1, 7)
        Gd.dictAt(other.data, "stats")["pops"] = 42L
        assertTrue(other.flush())
        var notified = false
        g.addListener { _, keys -> notified = "all" in keys }
        val newTiers = g.battleFinished()
        assertEquals(emptyList<Pair<AchievementDef, Int>>(), newTiers)
        assertFalse(g.battleRunning)
        assertTrue(notified)
        assertEquals(1250L, g.coins())
        assertEquals(7, g.starsMask(1))
        assertEquals(42L, g.stat("pops"))
        assertTrue(g.buyUpgrade("power").ok)
        // a battle that reaches the Bronze "Goo Getter" tier
        g.prepareBattle()
        val godot = SaveStore(dir)
        godot.statAdd("pops", 100)
        godot.flush()
        assertEquals(listOf(Achievements.def("pops")!! to 1), g.battleFinished())
    }

    @Test
    fun onboardingUnlockAndReset() {
        val dir = tempDir()
        val (g, _) = gameAt(Fixtures.now.toDouble(), dir)
        g.autoFlush = false
        assertTrue(g.completeOnboarding().ok)
        assertTrue(GameData(dir).onboardingDone()) // flushed even without auto flush
        assertFalse(g.isOpen(77))
        assertEquals(ActionResult.Ok("Level 77 unlocked!"), g.unlockLevelByAd(77))
        assertTrue(GameData(dir).isOpen(77))
        g.debugAddCoins(5)
        assertTrue(g.resetProgress().ok)
        val g2 = GameData(dir)
        assertEquals(0L, g2.coins())
        assertFalse(g2.isOpen(77))
        assertFalse(g2.onboardingDone())
        assertTrue(File(dir, SaveStore.BACKUP_NAME).exists())
    }

    @Test
    fun achievementClaimThroughFacade() {
        val (g, _) = gameAt(Fixtures.now.toDouble())
        assertEquals(ActionResult.Invalid, g.claimAchievement("pops"))
        g.save.statAdd("pops", 2000)
        assertEquals(1, g.achievements.claimableCount())
        assertEquals(ActionResult.Ok("+11 gems", Loot(0, 11)), g.claimAchievement("pops"))
        assertEquals(11L, g.gems())
        assertEquals(ActionResult.Invalid, g.claimAchievement("pops"))
        assertNull(Achievements.def("nope"))
        assertEquals("Achievement: Goo Getter Silver", Texts.achievementReached("Goo Getter", 2))
        assertEquals(listOf(Achievements.def("pops")!! to 2), g.achievements.check())
        assertTrue(g.achievements.check().isEmpty())
    }
}
