package com.ngstudio.roverblaster.data

import java.io.File
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The shared save file: format, checksum, merge, migration, atomic write, Godot interop. */
class SaveFormatTest {

    private fun copyGodotSave(dir: File, main: Boolean = true, backup: Boolean = true) {
        if (main) Fixtures.file("godot_save.json").copyTo(File(dir, SaveStore.FILE_NAME), overwrite = true)
        if (backup) Fixtures.file("godot_save.bak").copyTo(File(dir, SaveStore.BACKUP_NAME), overwrite = true)
    }

    @Test
    fun loadsARealSaveWrittenByGodot() {
        val dir = tempDir()
        copyGodotSave(dir)
        val exp = Fixtures.json("godot_save_expect.json")
        val writtenAt = exp["data"]!!.obj["factory"]!!.obj["last_claim"]!!.d
        val (g, _) = gameAt(writtenAt, dir)
        assertEquals("file", g.save.loadedFrom)
        assertTreeEquals("data", exp["data"]!!, g.save.data)
        assertEquals(exp["coins"]!!.l, g.coins())
        assertEquals(exp["gems"]!!.l, g.gems())
        assertEquals(exp["current_level"]!!.i, g.currentLevel())
        assertEquals(exp["highest_done"]!!.i, g.highestDone())
        assertEquals(exp["total_stars"]!!.i, g.totalStars())
        for (row in exp["levels"]!!.arr) {
            val r = row.arr
            val l = r[0].i
            assertEquals("done $l", r[1].b, g.isDone(l))
            assertEquals("open $l", r[2].b, g.isOpen(l))
            assertEquals("mask $l", r[3].i, g.starsMask(l))
            assertEquals("count $l", r[4].i, g.starCount(l))
        }
        assertEquals(exp["missions_claimable"]!!.i, g.missions.claimable())
        assertEquals(exp["login_index"]!!.i, g.loginIndex())
        assertEquals(exp["free_chest_ready"]!!.b, g.rewards.freeChestReady())
        assertEquals(exp["factory_amount"]!!.l, g.rewards.factoryAmount())
        assertEquals(exp["player_level"]!!.i, g.playerLevel())
        val lo = exp["loadout"]!!.obj
        assertEquals(lo["dmg"]!!.d, g.loadout().dmg, 0.0)
        assertEquals(lo["weapon"]!!.s, g.loadout().weapon)
        // what the Godot run did, seen through the Kotlin API
        assertEquals(2, g.catalog.cannonStars("twin_spread"))
        assertEquals("rose", g.equipped(Group.TRAILS))
        assertEquals(3, g.avatarId())
        assertEquals(Settings(0.35, 0.9, 2, "low", 90, true, true, false, "en"), g.settings())
        assertTrue(g.onboardingDone())
        assertTrue(g.flag("v2_theme"))
        assertEquals(3, g.save.upgrade("power"))
        assertFalse("Godot's missions are today's: no regeneration", g.ensureToday())
    }

    @Test
    fun brokenMainFileFallsBackToTheGodotBackup() {
        val dir = tempDir()
        copyGodotSave(dir)
        val f = File(dir, SaveStore.FILE_NAME)
        val original = f.readText()
        // coin totals come from the Godot scenario (fixtures/godot_save*.*), so read them instead of hard-coding
        fun coinsOf(name: String) = Json.parseToJsonElement(Fixtures.json(name)["body"]!!.s).jsonObject["coins"]!!.l
        val mainCoins = coinsOf("godot_save.json")
        val backupCoins = coinsOf("godot_save.bak")
        val broken = original.replace("\"coins\\\":$mainCoins", "\"coins\\\":99999")
        assertNotEquals(original, broken)
        f.writeText(broken)
        val g = GameData(dir)
        assertEquals("backup", g.save.loadedFrom)
        assertEquals(backupCoins, g.coins())
        // both broken -> defaults
        File(dir, SaveStore.BACKUP_NAME).writeText("{nope")
        val g2 = GameData(dir)
        assertEquals("defaults", g2.save.loadedFrom)
        assertEquals(0L, g2.coins())
        assertTrue(g2.isOpen(1))
        assertFalse(g2.isOpen(2))
    }

    @Test
    fun roundTripKeepsEverything() {
        val dir = tempDir()
        copyGodotSave(dir)
        val g = GameData(dir)
        g.save.data["custom_future_key"] = linkedMapOf<String, Any?>("x" to 1.5, "s" to "q\"\\/\n\té×♥🚀", "n" to null, "l" to mutableListOf<Any?>(1L, true, "a"))
        g.save.complete(500, 7)
        assertTrue(g.flush())
        val before = Json.parseToJsonElement(g.save.bodyText())
        val g2 = GameData(dir)
        assertEquals("file", g2.save.loadedFrom)
        assertTreeEquals("round trip", before, g2.save.data)
        assertArrayEquals(g.save.levels, g2.save.levels)
        assertTrue(g2.isDone(500))
        assertEquals(7, g2.starsMask(500))
        assertTrue(g2.isOpen(501))
    }

    @Test
    fun fileFormatIsGodots() {
        val dir = tempDir()
        val g = GameData(dir)
        g.debugAddCoins(1234)
        val raw = File(dir, SaveStore.FILE_NAME).readText()
        assertTrue(raw.startsWith("{\"body\":\""))
        val doc = Json.parseToJsonElement(raw).jsonObject
        assertEquals(listOf("body", "sum"), doc.keys.toList())
        val body = doc["body"]!!.jsonPrimitive.content
        assertEquals(SaveStore.checksum(body), doc["sum"]!!.jsonPrimitive.content)
        assertEquals(16, doc["sum"]!!.jsonPrimitive.content.length)
        val b = Json.parseToJsonElement(body).jsonObject
        assertEquals(b.keys.sorted(), b.keys.toList())
        val b64 = b["levels_b64"]!!.jsonPrimitive.content
        assertEquals(13336, b64.length)
        assertEquals(10001, Base64Codec.decode(b64)!!.size)
        assertEquals(java.util.Base64.getEncoder().encodeToString(g.save.levels), b64)
        assertFalse(File(dir, SaveStore.FILE_NAME + ".tmp").exists())
        // second write keeps the previous file as backup
        g.debugAddGems(5)
        val bak = SaveStore(tempDir()).read(File(dir, SaveStore.BACKUP_NAME))
        assertEquals(1234L, Gd.toLong(bak["coins"]))
        assertEquals(0L, Gd.toLong(bak["gems"]))
        assertEquals("0.8", Json.parseToJsonElement(g.save.bodyText()).jsonObject["settings"]!!.jsonObject["music"].toString())
    }

    @Test
    fun checksumIsSha256Prefix() {
        assertEquals("e3b0c44298fc1c14", SaveStore.checksum(""))
        assertEquals("2cf24dba5fb0a30e", SaveStore.checksum("hello"))
    }

    @Test
    fun base64MatchesJava() {
        for (n in listOf(0, 1, 2, 3, 4, 5, 10001)) {
            val b = ByteArray(n) { (it * 37 + 11).toByte() }
            val s = Base64Codec.encode(b)
            assertEquals(java.util.Base64.getEncoder().encodeToString(b), s)
            assertArrayEquals(b, Base64Codec.decode(s))
        }
        assertEquals(null, Base64Codec.decode("abc"))
        assertEquals(null, Base64Codec.decode("ab!d"))
    }

    @Test
    fun mergeAndThemeMigration() {
        val dir = tempDir()
        val s = SaveStore(dir)
        // an old save: galaxy theme equipped, sky not owned, no v2_theme flag, partial dictionaries
        val old = linkedMapOf<String, Any?>(
            "coins" to 50.0,
            "owned" to linkedMapOf<String, Any?>("ui_themes" to mutableListOf<Any?>("galaxy")),
            "equipped" to linkedMapOf<String, Any?>("ui_theme" to "galaxy"),
            "flags" to linkedMapOf<String, Any?>("onboarding_done" to true),
            "ach_seen" to linkedMapOf<String, Any?>("pops" to 1.0),
        )
        val text = Gd.toJson(old).toString()
        File(dir, SaveStore.FILE_NAME).writeText(
            kotlinx.serialization.json.JsonObject(mapOf("body" to kotlinx.serialization.json.JsonPrimitive(text),
                "sum" to kotlinx.serialization.json.JsonPrimitive(SaveStore.checksum(text)))).toString())
        s.load()
        assertEquals("file", s.loadedFrom)
        assertEquals(50L, s.coins())
        assertEquals(listOf("galaxy", "sky"), Gd.dictAt(s.data, "owned")["ui_themes"])
        assertEquals("sky", Gd.dictAt(s.data, "equipped")["ui_theme"])
        assertEquals("blaster", Gd.dictAt(s.data, "equipped")["cannon"])
        assertEquals(listOf("classic_zip"), Gd.dictAt(s.data, "owned")["rovers"])
        assertTrue(s.flag("v2_theme"))
        assertTrue(s.flag("onboarding_done"))
        assertFalse(s.flag("garage_tip"))
        assertEquals(linkedMapOf<String, Any?>("pops" to 1.0), s.data["ach_seen"])
        // levels_b64 missing -> fresh levels with level 1 open
        assertTrue(s.isOpen(1))
        assertEquals(0, s.highestDone())
        // with the flag set, galaxy stays
        Gd.dictAt(s.data, "equipped")["ui_theme"] = "galaxy"
        s.flush()
        s.load()
        assertEquals("galaxy", Gd.dictAt(s.data, "equipped")["ui_theme"])
    }

    @Test
    fun levelBitsLikeSaveGd() {
        val s = SaveStore(tempDir())
        assertTrue(s.isOpen(1))
        assertEquals(1, s.complete(1, 1))
        assertEquals(2, s.currentLevel())
        assertEquals(6, s.complete(1, 7))
        assertEquals(0, s.complete(1, 3))
        assertEquals(3, s.starCount(1))
        s.complete(3, 1)
        assertEquals(4, s.currentLevel())
        s.complete(2, 2)
        assertEquals(4, s.currentLevel())
        assertEquals(3, s.highestDone())
        assertEquals(5, s.totalStars())
        assertFalse(s.isOpen(50))
        s.unlock(50)
        assertTrue(s.isOpen(50))
        assertFalse(s.isDone(50))
        s.complete(10000, 7)
        assertEquals(10000, s.currentLevel())
        assertFalse(s.isOpen(0))
        assertFalse(s.isOpen(10001))
        s.resetAll()
        assertEquals(0, s.highestDone())
        assertEquals(1, s.currentLevel())
        assertFalse(s.flag("v2_theme"))
    }

    @Test
    fun spendAndCoinsEarned() {
        val s = SaveStore(tempDir())
        s.addCoins(100)
        assertFalse(s.spend("coins", 101))
        assertTrue(s.spend("coins", 40))
        assertEquals(60L, s.coins())
        assertEquals(100L, s.stat("coins_earned"))
        s.addGems(-5)
        assertEquals(0L, s.gems())
        assertTrue(s.spend("gems", 0))
    }

    // ------------------------------------------------------------ Kotlin -> Godot -> Kotlin

    /** A deterministic save built only through the Kotlin API. */
    private fun kotlinScenario(dir: File): GameData {
        val (g, _) = gameAt(Fixtures.now.toDouble(), dir)
        g.debugAddCoins(100000)
        g.debugAddGems(200)
        for (l in 1..35) g.save.complete(l, if (l % 4 == 0) 7 else 1)
        repeat(5) { g.buyUpgrade("power") }
        repeat(3) { g.buyUpgrade("rate") }
        repeat(2) { g.buyUpgrade("magnet") }
        g.buy(Group.CANNONS, "twin_spread")
        g.starUpCannon("twin_spread")
        g.buy(Group.ROVERS, "monster_wheels")
        g.buy(Group.TRAILS, "rose")
        g.buy(Group.THEMES, "planet_0")
        g.buy(Group.UI_THEMES, "candy")
        g.deals().firstOrNull { !it.owned }?.let { g.buyDeal(it) }
        g.openFreeChest()
        g.factory()
        g.claimDailyGift()
        g.ensureToday()
        g.missions.track("pops", 7)
        for (a in g.achievements()) if (a.claimable) g.claimAchievement(a.def.id)
        g.setMusic(0.42)
        g.setVibration(0)
        g.setQuality("high")
        g.setFps(90)
        g.setReducedMotion(true)
        g.setAvatar(1)
        g.completeOnboarding()
        g.unlockLevelByAd(40)
        g.save.data["port_test_note"] = "quote \" backslash \\ newline \n tab \t é × ♥ 🚀"
        g.save.markDirty()
        g.flush()
        return g
    }

    @Test
    fun kotlinScenarioIsDeterministicAndReadable() {
        val a = kotlinScenario(tempDir())
        val b = kotlinScenario(tempDir())
        assertEquals(a.save.bodyText(), b.save.bodyText())
        assertEquals("twin_spread", a.equipped(Group.CANNONS))
        assertEquals(2, a.catalog.cannonStars("twin_spread"))
        assertEquals("candy", a.equipped(Group.UI_THEMES))
        assertTrue(a.isOpen(40))
        // hand the file to Godot manually (see README "Verifying against Godot")
        val out = File(System.getProperty("java.io.tmpdir"), "blobfall_kotlin_save").apply { mkdirs() }
        a.save.file.copyTo(File(out, SaveStore.FILE_NAME), overwrite = true)
        println("KOTLIN_SAVE_FOR_GODOT " + out.absolutePath)
    }

    /**
     * fixtures/godot_read_kotlin.json: Godot loaded the scenario file, checked the checksum,
     * called Missions.track (must not regenerate), simulated a battle end and flushed
     * (fixtures/godot_after_kotlin.json). Kotlin must read Godot's result back.
     */
    @Test
    fun godotReadsKotlinSaveAndKotlinReadsGodotsBattleResult() {
        val readBack = Fixtures.json("godot_read_kotlin.json")
        val g = kotlinScenario(tempDir())
        assertTrue("Godot accepted the checksum", readBack["main_file_ok"]!!.b)
        assertFalse("Godot kept the Kotlin missions", readBack["regenerated"]!!.b)
        assertTreeEquals("godot view", readBack["data_after_load"]!!, Gd.dict(Json.parseToJsonElement(g.save.bodyText()).let { Gd.fromJson(it) }))
        assertEquals(readBack["coins"]!!.l, g.coins())
        assertEquals(readBack["highest_done"]!!.i, g.highestDone())
        assertEquals(readBack["current_level"]!!.i, g.currentLevel())
        assertEquals(readBack["firepower"]!!.s, Fmt.num(g.loadout().firepower))

        // Godot's battle result file -> native reload
        val dir = g.dir
        val coinsBefore = g.coins()
        g.prepareBattle()
        assertTrue(g.battleRunning)
        Fixtures.file("godot_after_kotlin.json").copyTo(File(dir, SaveStore.FILE_NAME), overwrite = true)
        g.battleFinished()
        assertFalse(g.battleRunning)
        assertEquals("file", g.save.loadedFrom)
        assertEquals(coinsBefore + 77, g.coins())
        assertTrue(g.isDone(36))
        assertEquals(5, g.starsMask(36))
        assertEquals(37, g.currentLevel())
        val pops = g.missions().firstOrNull { it.kind == "pops" }
        if (pops != null) assertEquals(minOf(pops.goal, 10L), pops.progress)
        assertNotEquals(0L, g.version)
    }
}
