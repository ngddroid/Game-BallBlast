package com.ngstudio.roverblaster.data

import org.junit.Assert.assertEquals
import org.junit.Test

/** PCG32 values vs numbers dumped from Godot 4.7.2's RandomNumberGenerator. */
class GodotRandomTest {

    private val rangesI = listOf(0 to 1, 0 to 10, -5 to 5, 10 to 0, 3 to 3, -100 to -50, 0 to 2147483647, Int.MIN_VALUE to Int.MAX_VALUE, 1 to 6, 0 to 0, 7 to 2)
    private val rangesF = listOf(0.0 to 1.0, 1.0 to 2.5, 380.0 to 760.0, 160.0 to 920.0, -3.0 to 3.0, 5.0 to 1.0, 1.0 to 4.62)

    @Test
    fun matchesGodotForEverySeed() {
        val entries = Fixtures.dump["rng"]!!.arr
        assertEquals(14, entries.size)
        for (e in entries) {
            val seed = e.obj["seed"]!!.l
            val r = GodotRandom()
            r.seed = seed
            assertEquals("state0 seed=$seed", e.obj["state0"]!!.l, r.state)
            e.obj["randi"]!!.arr.forEachIndexed { k, v -> assertEquals("randi[$k] seed=$seed", v.l, r.randi()) }

            r.seed = seed
            e.obj["randf"]!!.arr.forEachIndexed { k, v -> assertEquals("randf[$k] seed=$seed", v.d, r.randf().toDouble(), 0.0) }

            r.seed = seed
            val ri = e.obj["randi_range"]!!.arr
            var k = 0
            for ((a, b) in rangesI) repeat(6) {
                assertEquals("randi_range($a,$b)#$k seed=$seed", ri[k].l, r.randiRange(a, b).toLong())
                k++
            }

            r.seed = seed
            val rf = e.obj["randf_range"]!!.arr
            k = 0
            for ((a, b) in rangesF) repeat(6) {
                assertEquals("randf_range($a,$b)#$k seed=$seed", rf[k].d, r.randfRange(a, b).toDouble(), 0.0)
                k++
            }
            assertEquals("state_end seed=$seed", e.obj["state_end"]!!.l, r.state)
        }
    }

    @Test
    fun knownSeedSeven() {
        val r = GodotRandom()
        r.seed = 7
        assertEquals(listOf(1352667803L, 3706616521L, 2188350268L, 3036842621L, 3167402247L), List(5) { r.randi() })
    }

    @Test
    fun defaultSeedIsGodotsDefault() {
        assertEquals("12047754176567800795", java.lang.Long.toUnsignedString(GodotRandom.DEFAULT_SEED))
        assertEquals(GodotRandom.DEFAULT_SEED, GodotRandom().seed)
    }
}
