package com.ngstudio.roverblaster.data

import java.io.File
import java.nio.file.Files
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.double
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.long
import org.junit.Assert.assertEquals
import org.junit.Assert.fail

/** Reference data dumped from the real GDScript by Godot 4.7.2 (see fixtures/README in data/README.md). */
object Fixtures {
    val dir: File = listOf(
        "src/test/java/com/ngstudio/roverblaster/data/fixtures",
        "app/src/test/java/com/ngstudio/roverblaster/data/fixtures",
    ).map { File(it) }.firstOrNull { it.isDirectory } ?: error("fixtures folder not found from " + File(".").absolutePath)

    fun file(name: String) = File(dir, name)

    fun json(name: String): JsonObject = Json.parseToJsonElement(file(name).readText()).jsonObject

    val dump: JsonObject by lazy { json("godot_dump.json") }

    /** The dump's day and time (the clock the GDScript used). */
    val today: Long get() = dump["today"]!!.jsonPrimitive.long
    val now: Long get() = dump["now"]!!.jsonPrimitive.long
}

fun tempDir(): File = Files.createTempDirectory("blobfall_test").toFile().also { it.deleteOnExit() }

class FakeClock(var seconds: Double) : GameClock {
    override fun unixSeconds(): Double = seconds
    fun advance(s: Double) {
        seconds += s
    }
}

fun gameAt(seconds: Double, dir: File = tempDir()): Pair<GameData, FakeClock> {
    val c = FakeClock(seconds)
    return GameData(dir, c) to c
}

val JsonElement.l: Long get() = jsonPrimitive.content.let { it.toLongOrNull() ?: it.toDouble().toLong() }
val JsonElement.i: Int get() = l.toInt()
val JsonElement.d: Double get() = jsonPrimitive.double
val JsonElement.s: String get() = jsonPrimitive.content
val JsonElement.b: Boolean get() = jsonPrimitive.booleanOrNull ?: error("not a bool: $this")
val JsonElement.arr: JsonArray get() = jsonArray
val JsonElement.obj: JsonObject get() = jsonObject

/**
 * Compares a Godot JSON value with a Kotlin save tree. Numbers compare by value (Godot reads
 * every JSON number as float, Kotlin keeps "5" as Long).
 */
fun assertTreeEquals(path: String, expected: JsonElement, actual: Any?) {
    when (expected) {
        is JsonNull -> if (actual != null) fail("$path: expected null, got $actual")
        is JsonObject -> {
            val m = actual as? Map<*, *> ?: return fail("$path: expected object, got $actual")
            assertEquals("$path keys", expected.keys.toSortedSet(), m.keys.map { it.toString() }.toSortedSet())
            for ((k, v) in expected) assertTreeEquals("$path.$k", v, m[k])
        }
        is JsonArray -> {
            val l = actual as? List<*> ?: return fail("$path: expected array, got $actual")
            assertEquals("$path size", expected.size, l.size)
            expected.forEachIndexed { i, v -> assertTreeEquals("$path[$i]", v, l[i]) }
        }
        is JsonPrimitive -> when {
            expected.isString -> assertEquals(path, expected.content, actual)
            expected.booleanOrNull != null -> assertEquals(path, expected.booleanOrNull, actual)
            else -> {
                val n = actual as? Number ?: return fail("$path: expected number ${expected.content}, got $actual")
                assertEquals(path, expected.double, n.toDouble(), 0.0)
            }
        }
    }
}
