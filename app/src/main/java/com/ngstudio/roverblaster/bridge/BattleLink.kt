package com.ngstudio.roverblaster.bridge

import android.os.Handler
import android.os.Looper
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.jsonObject

/**
 * The only connection between the native app and the Godot playground.
 *
 * Native -> Godot: [send] (start, pause, resume, restart, quit, revive, decline_revive, super, settings).
 * Godot -> native: HUD state ([onState]) and events ([onEvent]), delivered on the main thread to [listener].
 *
 * Save file handover: before "start" the native app flushes the save; Godot reloads it, owns it during the battle,
 * writes it once when the battle ends ("finished") or is left ("closed"); the native app then reloads it.
 */
object BattleLink {
    interface Listener {
        fun onReady() {}
        fun onState(state: JsonObject) {}
        fun onEvent(kind: String, data: JsonObject) {}
    }

    @Volatile var ready = false
        private set
    var listener: Listener? = null
    private var bridge: BlastBridge? = null
    private val main = Handler(Looper.getMainLooper())
    private val json = Json { ignoreUnknownKeys = true }
    private var pendingStart: Pair<String, String>? = null

    internal fun attach(b: BlastBridge) {
        bridge = b
    }

    fun send(name: String, payload: JsonObject = JsonObject(emptyMap())) {
        val text = payload.toString()
        if (name == "start" && !ready) {
            pendingStart = name to text
            return
        }
        bridge?.sendCommand(name, text)
    }

    /** Debug: battles are played by the bot (Settings → AUTOPLAY). */
    var autoplay = false

    /** [trial]: gear to try for this one battle (Garage TRY), slot to id, e.g. "cannon" to "rail_gun". */
    fun start(mode: String, level: Int, trial: Map<String, String> = emptyMap()) = send("start", buildJsonObject {
        put("mode", JsonPrimitive(mode))
        put("level", JsonPrimitive(level))
        if (autoplay) put("autoplay", JsonPrimitive(true))
        if (trial.isNotEmpty()) put("trial", buildJsonObject { trial.forEach { (k, v) -> put(k, JsonPrimitive(v)) } })
    })

    internal fun onGodotReady() {
        ready = true
        main.post {
            pendingStart?.let { (n, t) -> bridge?.sendCommand(n, t) }
            pendingStart = null
            listener?.onReady()
        }
    }

    internal fun onState(text: String) {
        val o = parse(text) ?: return
        main.post { listener?.onState(o) }
    }

    internal fun onEvent(kind: String, text: String) {
        val o = parse(text) ?: JsonObject(emptyMap())
        main.post { listener?.onEvent(kind, o) }
    }

    private fun parse(text: String): JsonObject? =
        runCatching { json.parseToJsonElement(text).jsonObject }.getOrNull()
}
