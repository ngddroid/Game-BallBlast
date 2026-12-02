package com.ngstudio.roverblaster.data

/**
 * Bit-exact port of Godot 4's `RandomNumberGenerator` (core/math/random_pcg.* + thirdparty pcg32).
 *
 * Godot keeps 64-bit unsigned state; Kotlin Longs carry the same bits (two's complement), so
 * every arithmetic step wraps exactly like the C++ code. `randi()` returns the uint32 as a
 * non-negative Long, like GDScript's int.
 */
class GodotRandom(seed: Long = DEFAULT_SEED) {

    /** pcg32 state (uint64 bits). Same as `RandomNumberGenerator.state`. */
    var state: Long = 0L
    private var inc: Long = 0L
    private var currentSeed: Long = 0L

    /** Same as `rng.seed = x` in GDScript (re-seeds with Godot's default stream). */
    var seed: Long
        get() = currentSeed
        set(value) {
            currentSeed = value
            srandom(value, DEFAULT_INC)
        }

    init {
        this.seed = seed
    }

    private fun srandom(initState: Long, initSeq: Long) {
        state = 0L
        inc = (initSeq shl 1) or 1L
        next()
        state += initState
        next()
    }

    /** pcg32_random_r: returns the uint32 output as Int bits. */
    private fun next(): Int {
        val old = state
        state = old * MULTIPLIER + inc
        val xorShifted = (((old ushr 18) xor old) ushr 27).toInt()
        val rot = (old ushr 59).toInt()
        return Integer.rotateRight(xorShifted, rot)
    }

    /** `randi()`: uniform uint32 in [0, 2^32 - 1]. */
    fun randi(): Long = next().toLong() and MASK32

    /** pcg32_boundedrand_r (bound is a uint32 held in a Long). */
    private fun boundedRand(bound: Long): Long {
        val b = bound and MASK32
        if (b == 0L) return randi() // C would divide by zero; Godot never calls it with 0
        val threshold = ((MASK32 + 1L - b) and MASK32) % b
        while (true) {
            val r = randi()
            if (r >= threshold) return r % b
        }
    }

    /** `randf()`: float in [0, 1] (Godot's real_t is 32-bit float in standard builds). */
    fun randf(): Float {
        val protoExpOffset = randi()
        if (protoExpOffset == 0L) return 0f
        val significand = randi() or 0x80000001L
        val clz = Integer.numberOfLeadingZeros(protoExpOffset.toInt())
        return Math.scalb(significand.toFloat(), -32 - clz)
    }

    /** `randf_range(from, to)`: computed in 32-bit float like Godot (`randf() * (to - from) + from`). */
    fun randfRange(from: Float, to: Float): Float = randf() * (to - from) + from

    fun randfRange(from: Double, to: Double): Float = randfRange(from.toFloat(), to.toFloat())

    /** `randi_range(from, to)`: inclusive, either order. Arguments are C++ `int` (32-bit). */
    fun randiRange(from: Int, to: Int): Int {
        if (from == to) return from
        val min = minOf(from, to).toLong()
        val max = maxOf(from, to).toLong()
        val diff = (max - min) and MASK32
        if (diff == MASK32) return (randi() + min).toInt()
        return (boundedRand(diff + 1L) + min).toInt()
    }

    companion object {
        /** RandomPCG::DEFAULT_SEED (12047754176567800795 as uint64). */
        const val DEFAULT_SEED: Long = -6398989897141750821L
        /** PCG_DEFAULT_INC_64. */
        const val DEFAULT_INC: Long = 1442695040888963407L
        private const val MULTIPLIER: Long = 6364136223846793005L
        private const val MASK32: Long = 0xFFFFFFFFL
    }
}
