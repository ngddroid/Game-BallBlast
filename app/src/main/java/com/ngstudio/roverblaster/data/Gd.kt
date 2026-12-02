package com.ngstudio.roverblaster.data

import java.math.BigDecimal
import java.math.RoundingMode
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlin.math.abs

/**
 * The save is kept as a mutable tree that behaves like GDScript's Variant data:
 * `MutableMap<String, Any?>` (insertion ordered), `MutableList<Any?>`, String, Long, Double,
 * Boolean and null. Numbers keep the type they had in the file ("5" -> Long, "5.0" -> Double);
 * the coercion helpers below behave like GDScript's int()/float()/bool()/str().
 */
typealias Dict = MutableMap<String, Any?>
typealias GdList = MutableList<Any?>

internal object Gd {

    // ------------------------------------------------------------ JSON <-> tree

    fun fromJson(e: JsonElement): Any? = when (e) {
        is JsonNull -> null
        is JsonObject -> LinkedHashMap<String, Any?>().also { m -> e.forEach { (k, v) -> m[k] = fromJson(v) } }
        is JsonArray -> ArrayList<Any?>(e.size).also { l -> e.forEach { l.add(fromJson(it)) } }
        is JsonPrimitive -> when {
            e.isString -> e.content
            else -> e.booleanOrNull ?: e.content.toLongOrNull() ?: e.content.toDoubleOrNull() ?: e.content
        }
    }

    /** Tree -> JSON with keys sorted like Godot's `JSON.stringify(data)` (sort_keys = true). */
    fun toJson(v: Any?): JsonElement = when (v) {
        null -> JsonNull
        is JsonElement -> v
        is String -> JsonPrimitive(v)
        is Boolean -> JsonPrimitive(v)
        is Int -> JsonPrimitive(v.toLong())
        is Long -> JsonPrimitive(v)
        is Float -> doubleJson(v.toDouble())
        is Double -> doubleJson(v)
        is Number -> JsonPrimitive(v.toLong())
        is Map<*, *> -> JsonObject(
            v.entries.map { (k, x) -> k.toString() to toJson(x) }.sortedWith { a, b -> a.first.compareTo(b.first) }
                .associateTo(LinkedHashMap()) { it }
        )
        is Iterable<*> -> JsonArray(v.map { toJson(it) })
        is Array<*> -> JsonArray(v.map { toJson(it) })
        else -> JsonPrimitive(v.toString())
    }

    /** Whole doubles are written as "5.0" (like Godot); others in plain (non-exponent) notation. */
    private fun doubleJson(d: Double): JsonElement {
        if (d.isNaN() || d.isInfinite()) return JsonPrimitive(0L)
        if (d == Math.rint(d) && abs(d) < 1e15) return JsonPrimitive(BigDecimal(d.toLong()).setScale(1))
        return JsonPrimitive(BigDecimal(d.toString()))
    }

    fun deepCopy(v: Any?): Any? = when (v) {
        is Map<*, *> -> LinkedHashMap<String, Any?>().also { m -> v.forEach { (k, x) -> m[k.toString()] = deepCopy(x) } }
        is List<*> -> ArrayList<Any?>(v.size).also { l -> v.forEach { l.add(deepCopy(it)) } }
        else -> v
    }

    // ------------------------------------------------------------ coercion (GDScript semantics)

    /** int(x): floats truncate toward zero, bools are 0/1, numeric strings parse. */
    fun toLong(v: Any?, fallback: Long = 0L): Long = when (v) {
        is Long -> v
        is Int -> v.toLong()
        is Double -> if (v.isNaN()) 0L else v.toLong()
        is Float -> v.toLong()
        is Number -> v.toLong()
        is Boolean -> if (v) 1L else 0L
        is String -> v.trim().toLongOrNull() ?: v.trim().toDoubleOrNull()?.toLong() ?: fallback
        else -> fallback
    }

    fun toInt(v: Any?, fallback: Int = 0): Int = toLong(v, fallback.toLong()).toInt()

    fun toDouble(v: Any?, fallback: Double = 0.0): Double = when (v) {
        is Double -> v
        is Number -> v.toDouble()
        is Boolean -> if (v) 1.0 else 0.0
        is String -> v.trim().toDoubleOrNull() ?: fallback
        else -> fallback
    }

    /** bool(x) / truthiness. */
    fun truthy(v: Any?): Boolean = when (v) {
        null -> false
        is Boolean -> v
        is Long -> v != 0L
        is Int -> v != 0
        is Double -> v != 0.0
        is Number -> v.toDouble() != 0.0
        is String -> v.isNotEmpty()
        is Map<*, *> -> v.isNotEmpty()
        is Collection<*> -> v.isNotEmpty()
        else -> true
    }

    fun str(v: Any?): String = when (v) {
        null -> "<null>"
        is String -> v
        else -> v.toString()
    }

    /** Variant equality for the values found in the save (1 == 1.0 like Godot). */
    fun eq(a: Any?, b: Any?): Boolean {
        if (a is Number && b is Number) return a.toDouble() == b.toDouble()
        return a == b
    }

    @Suppress("UNCHECKED_CAST")
    fun dict(v: Any?): Dict? = v as? MutableMap<String, Any?>

    @Suppress("UNCHECKED_CAST")
    fun list(v: Any?): GdList? = v as? MutableList<Any?>

    /** `parent[key]` as a dictionary, creating it when missing or of the wrong type. */
    fun dictAt(parent: Dict, key: String): Dict {
        dict(parent[key])?.let { return it }
        val d = LinkedHashMap<String, Any?>()
        parent[key] = d
        return d
    }

    /** `parent[key]` as an array, creating it when missing or of the wrong type. */
    fun listAt(parent: Dict, key: String): GdList {
        list(parent[key])?.let { return it }
        val l = ArrayList<Any?>()
        parent[key] = l
        return l
    }

    // ------------------------------------------------------------ math helpers

    /** GDScript round(): half away from zero (C round()). */
    fun round(x: Double): Double {
        if (x.isNaN() || x.isInfinite() || abs(x) >= 4.503599627370496E15) return x
        return Math.copySign(Math.round(abs(x)).toDouble(), x)
    }

    /** C printf "%.Nf" (exact binary value, ties to even), as used by Godot's "%.1f" % x. */
    fun fixed(x: Double, decimals: Int): String {
        if (x.isNaN()) return "nan"
        if (x.isInfinite()) return if (x > 0) "inf" else "-inf"
        val s = BigDecimal(x).setScale(decimals, RoundingMode.HALF_EVEN).toPlainString()
        return if (x < 0 || (x == 0.0 && 1.0 / x < 0)) {
            if (s.startsWith("-")) s else "-$s"
        } else s
    }
}
