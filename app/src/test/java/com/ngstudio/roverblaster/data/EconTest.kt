package com.ngstudio.roverblaster.data

import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.security.MessageDigest
import org.junit.Assert.assertEquals
import org.junit.Test

/** Economy, upgrade costs/values and number formatting vs values dumped from the GDScript. */
class EconTest {

    private fun hex(b: ByteArray) = b.joinToString("") { "%02x".format(it.toInt() and 0xFF) }

    @Test
    fun expectedTableMatchesGodotExactly() {
        // All 10,000 rows: (n, m, income) must match exactly (everything the menus use is an int
        // derived from them). The (p, hp, d) doubles can differ by 1 ulp on a desktop JVM because
        // HotSpot's Math.exp/pow are not the C library's (ART on Android calls bionic libm like
        // Godot), so they are compared with a tiny tolerance; the Godot hash is kept for reference.
        val buf = ByteBuffer.allocate(10000 * 3 * 8).order(ByteOrder.LITTLE_ENDIAN)
        val ints = StringBuilder()
        for (l in 1..10000) {
            val e = Econ.expected(l)
            buf.putDouble(e.p).putDouble(e.hp).putDouble(Difficulty.d(l))
            ints.append("${e.n},${e.m},${e.income};")
        }
        val sha = MessageDigest.getInstance("SHA-256")
        assertEquals(Fixtures.dump["econ_ints_sha256"]!!.s, hex(sha.digest(ints.toString().toByteArray())))
        val bitExact = Fixtures.dump["econ_doubles_sha256"]!!.s == hex(sha.digest(buf.array()))
        println("econ doubles bit-exact with Godot on this JVM: $bitExact")
        for (row in Fixtures.dump["econ_samples"]!!.arr) {
            val r = row.arr
            val l = r[0].i
            val e = Econ.expected(l)
            assertEquals("p $l", r[1].d, e.p, 1e-12 * Math.abs(r[1].d))
            assertEquals("n $l", r[2].i, e.n)
            assertEquals("m $l", r[3].i, e.m)
            assertEquals("hp $l", r[4].d, e.hp, 1e-12 * Math.abs(r[4].d))
            assertEquals("income $l", r[5].i, e.income)
            assertEquals("income $l", r[5].i, Econ.levelIncome(l))
            assertEquals("d $l", r[6].d, Difficulty.d(l), 1e-12 * Math.abs(r[6].d))
        }
        assertEquals(Econ.expected(1), Econ.expected(-5))
        assertEquals(Econ.expected(10000), Econ.expected(20000))
    }

    @Test
    fun costsMatchGodot() {
        val c = Fixtures.dump["costs"]!!.obj
        c["power"]!!.arr.forEachIndexed { n, v -> assertEquals("power $n", v.l, Econ.costPower(n)) }
        c["rate"]!!.arr.forEachIndexed { n, v -> assertEquals("rate $n", v.l, Econ.costRate(n)) }
        c["magnet"]!!.arr.forEachIndexed { n, v -> assertEquals("magnet $n", v.l, Econ.costMagnet(n)) }
        c["crit"]!!.arr.forEachIndexed { n, v -> assertEquals("crit $n", v.l, Econ.costCrit(n)) }
        c["coinbonus"]!!.arr.forEachIndexed { n, v -> assertEquals("coin $n", v.l, Econ.costCoinBonus(n)) }
        c["armor"]!!.arr.forEachIndexed { n, v -> assertEquals("armor $n", v.l, Econ.costArmor(minOf(n, 1))) }
        assertEquals(6000L, Econ.costArmor(0))
        assertEquals(10L, Econ.costPower(0))
        assertEquals(15L, Econ.costRate(0))
    }

    @Test
    fun valuesMatchGodot() {
        for (row in Fixtures.dump["econ_vals"]!!.arr) {
            val r = row.arr
            val n = r[0].i
            assertEquals(r[1].d, Econ.dmgAt(n), 0.0)
            assertEquals(r[2].d, Econ.rateAt(n), 0.0)
            assertEquals(r[3].i, Econ.streamsAt(n))
            assertEquals(r[4].d, Econ.magnetRadius(n), 0.0)
            assertEquals(r[5].d, Econ.critChance(n), 0.0)
            assertEquals(r[6].d, Econ.coinBonus(n), 0.0)
        }
        for (row in Fixtures.dump["income_for"]!!.arr) {
            val r = row.arr
            assertEquals(r[2].i, Econ.incomeFor(r[0].d, r[1].d))
        }
    }

    @Test
    fun upgradeTextsCostsAndMaxMatchGodot() {
        val g = gameAt(Fixtures.now.toDouble()).first
        for (row in Fixtures.dump["value_text"]!!.arr) {
            val r = row.arr
            val key = r[0].s
            val l = r[1].i
            assertEquals("$key $l text", r[2].s, Upgrades.valueText(key, l))
            g.save.data.let { Gd.dictAt(it, "upgrades")[key] = l.toLong() }
            assertEquals("$key $l cost", r[3].l, g.upgrades.cost(key))
            assertEquals("$key $l maxed", r[4].b, g.upgrades.maxed(key))
            Gd.dictAt(g.save.data, "upgrades")[key] = 0L
        }
        for (row in Fixtures.dump["best_tip"]!!.arr) {
            val r = row.arr
            Gd.dictAt(g.save.data, "upgrades")["power"] = r[0].l
            Gd.dictAt(g.save.data, "upgrades")["rate"] = r[1].l
            assertEquals("tip ${r[0]} ${r[1]}", r[2].s, g.upgrades.bestTip().key)
        }
    }

    @Test
    fun numberFormattingMatchesUiKit() {
        for (row in Fixtures.dump["num"]!!.arr) {
            val r = row.arr
            assertEquals("num(${r[0]})", r[1].s, Fmt.num(r[0].d))
        }
        for (row in Fixtures.dump["commas"]!!.arr) {
            val r = row.arr
            assertEquals(r[1].s, Fmt.commas(r[0].l))
        }
        assertEquals("1.2", Gd.fixed(1.25, 1))
        assertEquals("0.2", Gd.fixed(0.25, 1))
        assertEquals("2.4", Gd.fixed(2.35, 1))
        assertEquals("0.12", Gd.fixed(0.125, 2))
        assertEquals("3h 05m", Fmt.hmShop(3 * 3600 + 5 * 60 + 59))
        assertEquals("1m", Fmt.hmShop(20))
        assertEquals("3h05", Fmt.hmPlay(3 * 3600 + 5 * 60))
        assertEquals("59m", Fmt.hmPlay(3599))
        assertEquals("12h 07m", Fmt.playTime(12 * 3600 + 7 * 60 + 3))
    }

    @Test
    fun gdRoundIsHalfAwayFromZero() {
        assertEquals(3.0, Gd.round(2.5), 0.0)
        assertEquals(-3.0, Gd.round(-2.5), 0.0)
        assertEquals(0.0, Gd.round(0.49999999999999994), 0.0)
        assertEquals(2.0, Gd.round(1.5), 0.0)
    }

    @Test
    fun catalogHelpersMatchGodot() {
        Fixtures.dump["cannon_star_cost"]!!.arr.forEachIndexed { s, v ->
            assertEquals("stars $s", v.arr[0].l to v.arr[1].l, Catalog.cannonStarCost(s))
        }
        val pt = Fixtures.dump["planet_themes"]!!.arr
        assertEquals(pt.size, Catalog.PLANET_THEMES.size)
        pt.forEachIndexed { i, v ->
            val it = Catalog.PLANET_THEMES[i]
            assertEquals(v.obj["id"]!!.s, it.id)
            assertEquals(v.obj["name"]!!.s, it.name)
            assertEquals(v.obj["price"]!!.l, it.price)
            assertEquals(v.obj["planet"]!!.i, it.planet)
            assertEquals(v.obj["level"]?.i ?: 1, it.level)
        }
        val ut = Fixtures.dump["ui_themes"]!!.arr
        assertEquals(ut.map { it.obj["id"]!!.s }, Catalog.UI_THEMES.map { it.id })
        assertEquals(ut.map { it.obj["name"]!!.s }, Catalog.UI_THEMES.map { it.name })
        assertEquals(ut.map { it.obj["price"]!!.l }, Catalog.UI_THEMES.map { it.price })
    }

    @Test
    fun difficultyHelpersMatchGodot() {
        for (row in Fixtures.dump["difficulty"]!!.arr) {
            val r = row.arr
            val l = r[0].i
            assertEquals(r[1].i, Difficulty.row(l))
            assertEquals(r[2].i, Difficulty.pos(l))
            assertEquals(r[3].b, Difficulty.isBoss(l))
            assertEquals(r[4].i, Difficulty.planet(l))
            assertEquals(r[5].i, Difficulty.tod(l))
            assertEquals(r[6].i, Difficulty.bossKind(l))
            assertEquals(r[7].i, Difficulty.bossTier(l))
            assertEquals(r[8].s, Difficulty.planetName(l))
            assertEquals(r[9].d, Difficulty.d(l), 0.0)
            assertEquals(r[10].arr.map { it.s }, Difficulty.unlockedTypes(l))
            assertEquals(r[11].arr.map { it.s }, Difficulty.unlockedDrops(l))
            val intro = r[12].obj
            assertEquals(if (intro.isEmpty()) null else intro["kind"]!!.s to intro["id"]!!.s, Difficulty.introAt(l))
        }
        assertEquals(Fixtures.dump["boss_names"]!!.arr.map { it.s }, Difficulty.BOSS_NAMES)
        assertEquals("King Gloop", Difficulty.bossName(10))
        assertEquals("Nebula Titan", Difficulty.bossName(80))
        assertEquals("King Gloop", Difficulty.bossName(90))
    }
}
