package com.ngstudio.roverblaster.data

import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

/**
 * Port of game/autoload/save.gd: the one save file shared with Godot.
 *
 * File: `<dir>/blobfall_save.json` = `{"body": <JSON text>, "sum": <first 16 hex of sha256(body)>}`,
 * backup `<dir>/blobfall_save.bak`, written atomically (temp file + rename). `dir` is Godot's
 * user:// folder, i.e. `context.filesDir` on Android.
 *
 * Not thread safe: use it from the main thread only (see [GameData]).
 */
class SaveStore(val dir: File) {

    /** The save dictionary (same keys as save.gd `data`). Mutate it, then call [markDirty]. */
    var data: Dict = defaults()
        private set

    /** One byte per level (index 0 unused): bit0 done, bit1 open, bits2..4 stars. */
    var levels: ByteArray = newLevels()
        private set

    /** True when there are changes not yet written to disk. */
    var dirty: Boolean = false
        private set

    /** Which file the last load came from: "file", "backup" or "defaults". */
    var loadedFrom: String = "defaults"
        private set

    /** Keys changed since the owner last consumed them (see [GameData]). */
    internal val pendingKeys = LinkedHashSet<String>()

    val file: File get() = File(dir, FILE_NAME)
    val backupFile: File get() = File(dir, BACKUP_NAME)
    private val tmpFile: File get() = File(dir, "$FILE_NAME.tmp")

    init {
        load()
    }

    // ---------------------------------------------------------------- defaults

    fun defaults(): Dict = linkedMapOf(
        "version" to VERSION.toLong(),
        "coins" to 0L, "gems" to 0L, "xp" to 0L,
        "current_level" to 1L,
        "upgrades" to linkedMapOf<String, Any?>("power" to 0L, "rate" to 0L, "armor" to 0L, "magnet" to 0L, "crit" to 0L, "coin" to 0L),
        "owned" to linkedMapOf<String, Any?>(
            "cannons" to linkedMapOf<String, Any?>("blaster" to 1L),
            "rovers" to mutableListOf<Any?>("classic_zip"),
            "pets" to mutableListOf<Any?>(),
            "supers" to mutableListOf<Any?>("mega_beam"),
            "sides" to mutableListOf<Any?>(),
            "themes" to mutableListOf<Any?>(),
            "ui_themes" to mutableListOf<Any?>("sky"),
            "trails" to mutableListOf<Any?>("classic"),
            "avatars" to mutableListOf<Any?>(1L),
        ),
        "equipped" to linkedMapOf<String, Any?>(
            "cannon" to "blaster", "rover" to "classic_zip", "pet" to "", "super" to "mega_beam", "side" to "",
            "theme" to "", "ui_theme" to "sky", "trail" to "classic", "avatar" to 1L,
        ),
        "settings" to linkedMapOf<String, Any?>(
            "music" to 0.8, "sfx" to 0.9, "vibration" to 1L, "quality" to "auto", "fps" to 60L,
            "focus" to false, "dmg_numbers" to true, "reduced_motion" to false, "language" to "en",
        ),
        "flags" to linkedMapOf<String, Any?>("onboarding_done" to false, "garage_tip" to false, "quality_benchmarked" to false),
        "intro_seen" to linkedMapOf<String, Any?>(),
        "starter_losses" to linkedMapOf<String, Any?>(),
        "daily" to linkedMapOf<String, Any?>(
            "login_day" to -1L, "login_streak" to 0L, "login_claimed" to -1L,
            "mission_day" to -1L, "missions" to mutableListOf<Any?>(),
            "chest_ready_at" to 0L, "deals_day" to -1L, "deals" to mutableListOf<Any?>(), "deals_bought" to mutableListOf<Any?>(),
            "challenge_day" to -1L,
        ),
        "factory" to linkedMapOf<String, Any?>("last_claim" to 0L, "level" to 1L),
        "stats" to linkedMapOf<String, Any?>(
            "pops" to 0L, "bosses" to 0L, "levels_won" to 0L, "play_seconds" to 0L, "shots" to 0L, "hits" to 0L,
            "coins_earned" to 0L, "dashes" to 0L, "fevers" to 0L, "supers" to 0L, "perfect" to 0L, "deaths" to 0L,
        ),
        "achievements" to linkedMapOf<String, Any?>(),
        "best" to linkedMapOf<String, Any?>("endless_wave" to 0L, "boss_rush" to 0L),
        "chests_opened" to 0L,
        "star_chests_claimed" to 0L,
    )

    private fun newLevels() = ByteArray(MAX_LEVEL + 1)

    // ---------------------------------------------------------------- load / save

    /** save.gd `_load()`: defaults, merged with the file (or the backup), plus the v2_theme migration. */
    fun load() {
        data = defaults()
        levels = newLevels()
        var loaded = read(file)
        loadedFrom = "file"
        if (loaded.isEmpty()) {
            loaded = read(backupFile)
            loadedFrom = if (loaded.isEmpty()) "defaults" else "backup"
        }
        if (loaded.isNotEmpty()) {
            merge(data, loaded)
            val raw = Base64Codec.decode(Gd.str(loaded["levels_b64"] ?: ""))
            if (raw != null && raw.size == MAX_LEVEL + 1) levels = raw
        }
        levels[1] = (levels[1].toInt() or B_OPEN).toByte()
        // saves from before the Daylight redesign: switch to the new default menu theme once
        val flags = Gd.dictAt(data, "flags")
        if (!Gd.truthy(flags["v2_theme"] ?: false)) {
            flags["v2_theme"] = true
            val owned = Gd.dictAt(data, "owned")
            val ui = Gd.listAt(owned, "ui_themes")
            if (ui.none { it == "sky" }) ui.add("sky")
            val eq = Gd.dictAt(data, "equipped")
            if ((eq["ui_theme"] ?: "") == "galaxy") eq["ui_theme"] = "sky"
        }
    }

    /** save.gd `reload()`: re-reads the file (after Godot wrote it at the end of a battle). */
    fun reload() {
        load()
        dirty = false
        pendingKeys.add("all")
    }

    /** save.gd `_read()`: {} when missing, unparsable, checksum mismatch or not a dictionary. */
    internal fun read(f: File): Dict {
        if (!f.isFile) return LinkedHashMap()
        return try {
            val parsed = Json.parseToJsonElement(f.readText(Charsets.UTF_8)) as? JsonObject ?: return LinkedHashMap()
            val text = parsed["body"]?.let { if (it is JsonPrimitive) it.content else it.toString() } ?: ""
            val sum = parsed["sum"]?.let { if (it is JsonPrimitive) it.content else it.toString() } ?: ""
            if (sum != checksum(text)) return LinkedHashMap()
            Gd.dict(Gd.fromJson(Json.parseToJsonElement(text))) ?: LinkedHashMap()
        } catch (e: Exception) {
            LinkedHashMap()
        }
    }

    /** save.gd `_merge()`: dictionaries merge recursively, everything else replaces. */
    internal fun merge(into: Dict, src: Map<String, Any?>) {
        for ((k, v) in src) {
            val cur = into[k]
            if (into.containsKey(k) && cur is Map<*, *> && v is Map<*, *>) {
                @Suppress("UNCHECKED_CAST")
                merge(cur as Dict, v as Map<String, Any?>)
            } else {
                into[k] = v
            }
        }
    }

    /** The exact JSON body text [flush] would write now. */
    fun bodyText(): String {
        data["levels_b64"] = Base64Codec.encode(levels)
        return Gd.toJson(data).toString()
    }

    /**
     * save.gd `flush()`: writes `<file>.tmp`, copies the current file to the backup, then renames
     * the temp file over the save. Returns false when writing failed.
     */
    fun flush(): Boolean {
        val text = bodyText()
        val doc = JsonObject(linkedMapOf("body" to JsonPrimitive(text), "sum" to JsonPrimitive(checksum(text))))
        try {
            dir.mkdirs()
            FileOutputStream(tmpFile).use { out ->
                out.write(doc.toString().toByteArray(Charsets.UTF_8))
                out.flush()
                try { out.fd.sync() } catch (_: Exception) { }
            }
            if (file.exists()) {
                try { file.copyTo(backupFile, overwrite = true) } catch (_: Exception) { }
            }
            if (!tmpFile.renameTo(file)) {
                file.delete()
                if (!tmpFile.renameTo(file)) return false
            }
        } catch (e: Exception) {
            return false
        }
        dirty = false
        return true
    }

    fun flushIfDirty(): Boolean = if (dirty) flush() else true

    /** save.gd `mark_dirty()`. Godot saves 1.5 s later; here the owner decides when to [flush]. */
    fun markDirty(key: String = "data") {
        dirty = true
        pendingKeys.add(key)
    }

    /** save.gd `reset_all()` (note: like the original, the reset data has no v2_theme flag). */
    fun resetAll() {
        data = defaults()
        levels = newLevels()
        levels[1] = B_OPEN.toByte()
        flush()
        pendingKeys.add("all")
    }

    // ---------------------------------------------------------------- accessors

    fun setting(key: String, fallback: Any? = null): Any? = Gd.dictAt(data, "settings").let { if (it.containsKey(key)) it[key] else fallback }

    fun setSetting(key: String, value: Any?) {
        Gd.dictAt(data, "settings")[key] = value
        markDirty("settings")
    }

    fun flag(key: String): Boolean = Gd.truthy(Gd.dictAt(data, "flags")[key] ?: false)

    fun setFlag(key: String, value: Boolean = true) {
        Gd.dictAt(data, "flags")[key] = value
        markDirty("flags")
    }

    fun coins(): Long = Gd.toLong(data["coins"])

    fun gems(): Long = Gd.toLong(data["gems"])

    fun addCoins(n: Long) {
        data["coins"] = maxOf(0L, coins() + n)
        if (n > 0) {
            val st = Gd.dictAt(data, "stats")
            st["coins_earned"] = Gd.toLong(st["coins_earned"]) + n
        }
        markDirty("coins")
    }

    fun addGems(n: Long) {
        data["gems"] = maxOf(0L, gems() + n)
        markDirty("gems")
    }

    /** save.gd `spend(currency, n)`: "coins" spends coins, anything else spends gems. */
    fun spend(currency: String, n: Long): Boolean {
        val have = if (currency == "coins") coins() else gems()
        if (have < n) return false
        if (currency == "coins") addCoins(-n) else addGems(-n)
        return true
    }

    fun statAdd(key: String, n: Long = 1) {
        val st = Gd.dictAt(data, "stats")
        st[key] = Gd.toLong(st[key] ?: 0L) + n
        markDirty("stats")
    }

    fun stat(key: String): Long = Gd.toLong(Gd.dictAt(data, "stats")[key] ?: 0L)

    fun upgrade(key: String): Int = Gd.toInt(Gd.dictAt(data, "upgrades")[key] ?: 0L)

    fun setUpgrade(key: String, v: Int) {
        Gd.dictAt(data, "upgrades")[key] = v.toLong()
        markDirty("upgrades")
    }

    // ---------------------------------------------------------------- levels

    private fun bits(level: Int): Int = if (level in 0..MAX_LEVEL) levels[level].toInt() and 0xFF else 0

    fun isDone(level: Int): Boolean = level in 1..MAX_LEVEL && (bits(level) and B_DONE) != 0

    fun isOpen(level: Int): Boolean = level in 1..MAX_LEVEL && (bits(level) and (B_OPEN or B_DONE)) != 0

    fun unlock(level: Int) {
        if (level in 1..MAX_LEVEL) {
            levels[level] = (bits(level) or B_OPEN).toByte()
            markDirty("levels")
        }
    }

    /** Star bits: 1 clear, 2 flawless, 4 speedy. */
    fun starsMask(level: Int): Int = (bits(level) shr 2) and 7

    fun starCount(level: Int): Int {
        val m = starsMask(level)
        return (m and 1) + ((m shr 1) and 1) + ((m shr 2) and 1)
    }

    /** Records a win (normally done by Godot); returns the stars that are new this time (bitmask). */
    fun complete(level: Int, stars: Int): Int {
        if (level !in 1..MAX_LEVEL) return 0
        val before = starsMask(level)
        val merged = before or (stars and 7)
        levels[level] = ((bits(level) and 3) or B_DONE or B_OPEN or (merged shl 2)).toByte()
        if (level < MAX_LEVEL) levels[level + 1] = (bits(level + 1) or B_OPEN).toByte()
        data["current_level"] = nextOpen(level).coerceIn(1, MAX_LEVEL).toLong()
        markDirty("levels")
        return merged and before.inv()
    }

    private fun nextOpen(level: Int): Int {
        var l = level + 1
        while (l <= MAX_LEVEL && isDone(l)) l++
        return minOf(l, MAX_LEVEL)
    }

    fun currentLevel(): Int = Gd.toInt(data["current_level"])

    fun highestDone(): Int {
        for (l in MAX_LEVEL downTo 1) if ((levels[l].toInt() and B_DONE) != 0) return l
        return 0
    }

    fun totalStars(): Int {
        var t = 0
        for (l in 1..MAX_LEVEL) {
            val m = (levels[l].toInt() shr 2) and 7
            if (m != 0) t += (m and 1) + ((m shr 1) and 1) + ((m shr 2) and 1)
        }
        return t
    }

    companion object {
        const val MAX_LEVEL = 10000
        const val FILE_NAME = "blobfall_save.json"
        const val BACKUP_NAME = "blobfall_save.bak"
        const val VERSION = 1
        const val B_DONE = 1
        const val B_OPEN = 2
        const val B_STAR_CLEAR = 4
        const val B_STAR_FLAWLESS = 8
        const val B_STAR_SPEEDY = 16

        /** First 16 hex chars of sha256(UTF-8 text), like `text.sha256_text().substr(0, 16)`. */
        fun checksum(text: String): String {
            val d = MessageDigest.getInstance("SHA-256").digest(text.toByteArray(Charsets.UTF_8))
            val sb = StringBuilder(64)
            for (b in d) {
                val v = b.toInt() and 0xFF
                sb.append(HEX[v shr 4]).append(HEX[v and 15])
            }
            return sb.substring(0, 16)
        }

        private val HEX = "0123456789abcdef".toCharArray()
    }
}

/** Standard base64 with padding (Godot's Marshalls.raw_to_base64); java.util.Base64 needs API 26. */
internal object Base64Codec {
    private const val ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    private val DECODE = IntArray(128) { -1 }.also { t -> ALPHABET.forEachIndexed { i, c -> t[c.code] = i } }

    fun encode(b: ByteArray): String {
        val sb = StringBuilder((b.size + 2) / 3 * 4)
        var i = 0
        while (i + 2 < b.size) {
            val n = ((b[i].toInt() and 0xFF) shl 16) or ((b[i + 1].toInt() and 0xFF) shl 8) or (b[i + 2].toInt() and 0xFF)
            sb.append(ALPHABET[n shr 18]).append(ALPHABET[(n shr 12) and 63]).append(ALPHABET[(n shr 6) and 63]).append(ALPHABET[n and 63])
            i += 3
        }
        val rest = b.size - i
        if (rest == 1) {
            val n = (b[i].toInt() and 0xFF) shl 16
            sb.append(ALPHABET[n shr 18]).append(ALPHABET[(n shr 12) and 63]).append("==")
        } else if (rest == 2) {
            val n = ((b[i].toInt() and 0xFF) shl 16) or ((b[i + 1].toInt() and 0xFF) shl 8)
            sb.append(ALPHABET[n shr 18]).append(ALPHABET[(n shr 12) and 63]).append(ALPHABET[(n shr 6) and 63]).append('=')
        }
        return sb.toString()
    }

    /** Null when the text is not valid base64. */
    fun decode(s: String): ByteArray? {
        val t = s.trim()
        if (t.isEmpty()) return ByteArray(0)
        if (t.length % 4 != 0) return null
        val pad = when {
            t.endsWith("==") -> 2
            t.endsWith("=") -> 1
            else -> 0
        }
        val out = ByteArray(t.length / 4 * 3 - pad)
        var o = 0
        var i = 0
        while (i < t.length) {
            var n = 0
            for (j in 0 until 4) {
                val c = t[i + j]
                val v = if (c == '=' && i + j >= t.length - pad) 0 else if (c.code < 128) DECODE[c.code] else -1
                if (v < 0) return null
                n = (n shl 6) or v
            }
            if (o < out.size) out[o++] = (n shr 16).toByte()
            if (o < out.size) out[o++] = (n shr 8).toByte()
            if (o < out.size) out[o++] = n.toByte()
            i += 4
        }
        return out
    }
}
