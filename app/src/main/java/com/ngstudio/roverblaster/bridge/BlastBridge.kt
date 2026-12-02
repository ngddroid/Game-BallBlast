package com.ngstudio.roverblaster.bridge

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import com.ngstudio.roverblaster.BuildConfig
import com.ngstudio.roverblaster.ads.Ads
import com.ngstudio.roverblaster.legal.LegalActivity
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/**
 * Godot plugin registered by [com.ngstudio.roverblaster.MainActivity].
 * GDScript reaches it with `Engine.get_singleton("BlastBridge")` (see game/autoload/bridge.gd).
 * Methods annotated with [UsedByGodot] run on the Godot thread.
 */
class BlastBridge(godot: Godot) : GodotPlugin(godot) {

    private val vibrator: Vibrator? by lazy {
        val ctx = activity ?: return@lazy null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    override fun getPluginName() = PLUGIN_NAME

    override fun getPluginSignals(): Set<SignalInfo> = setOf(AD_RESULT, COMMAND)

    init {
        BattleLink.attach(this)
    }

    /** Sends a command to the Godot battle (`Bridge.command` in GDScript). Safe from any thread. */
    fun sendCommand(name: String, payloadJson: String) {
        runOnRenderThread { emitSignal(COMMAND, name, payloadJson) }
    }

    /** Godot finished booting and waits (idle) for a battle. */
    @UsedByGodot
    fun godotReady() = BattleLink.onGodotReady()

    /** Live HUD values from the battle, a few times per second (JSON). */
    @UsedByGodot
    fun battleState(json: String) = BattleLink.onState(json)

    /** One-off battle moments (started, banner, hurt, boss, intro, tutorial, touch, paused, revive_offer, revived, finished, closed …). */
    @UsedByGodot
    fun battleEvent(kind: String, json: String) = BattleLink.onEvent(kind, json)

    @UsedByGodot
    fun isDebugBuild(): Boolean = BuildConfig.DEBUG

    @UsedByGodot
    fun appVersion(): String = BuildConfig.VERSION_NAME

    /** True when a rewarded ad can be shown (debug: fake ad; release: none until an SDK is added). */
    @UsedByGodot
    fun adsAvailable(): Boolean = Ads.gateway.isAvailable

    /** Short haptic pulse. [amplitude] 1..255 (ignored on phones without amplitude control). */
    @UsedByGodot
    fun vibrate(ms: Int, amplitude: Int) {
        val v = vibrator ?: return
        if (!v.hasVibrator()) return
        val duration = ms.coerceIn(5, 400).toLong()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val amp = if (v.hasAmplitudeControl()) amplitude.coerceIn(1, 255) else VibrationEffect.DEFAULT_AMPLITUDE
            v.vibrate(VibrationEffect.createOneShot(duration, amp))
        } else {
            @Suppress("DEPRECATION")
            v.vibrate(duration)
        }
    }

    /** Opens the themed Terms of Use ("terms") or Privacy Policy ("privacy") page. */
    @UsedByGodot
    fun openLegal(page: String) {
        val act = activity ?: return
        runOnHostThread { act.startActivity(LegalActivity.intent(act, page)) }
    }

    /** Shows a rewarded ad; the answer arrives as the `ad_result(placement, payload, rewarded)` signal. */
    @UsedByGodot
    fun showRewarded(placement: String, payload: String) {
        val act = activity
        if (act == null || !Ads.gateway.isAvailable) {
            emitSignal(AD_RESULT, placement, payload, false)
            return
        }
        runOnHostThread {
            Ads.gateway.showRewarded(act, placement) { rewarded ->
                emitSignal(AD_RESULT, placement, payload, rewarded)
            }
        }
    }

    /**
     * Safe area in physical pixels as [top, bottom, left, right]: status bar, navigation bar and camera cutout,
     * measured even while the bars are hidden (immersive mode), so the HUD never sits under them.
     */
    @UsedByGodot
    fun safeInsets(): IntArray = SafeArea.current()

    /**
     * Keeps Android's edge-swipe Back gesture away from the bottom [heightPx] of the screen (the rover's drag
     * strip), so steering near the screen edges never triggers Back. 0 clears it.
     */
    @UsedByGodot
    fun setGestureExclusion(heightPx: Int) {
        val act = activity ?: return
        runOnHostThread { SafeArea.excludeBottom(act, heightPx) }
    }

    /** Back on the Home screen: keep the game alive in the background, like other games do. */
    @UsedByGodot
    fun moveToBack() {
        val act = activity ?: return
        runOnHostThread { act.moveTaskToBack(true) }
    }

    /** Opens a web link (e.g. store page) in the browser. */
    @UsedByGodot
    fun openUrl(url: String) {
        val act = activity ?: return
        if (!url.startsWith("https://")) return
        runOnHostThread {
            runCatching { act.startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))) }
        }
    }

    companion object {
        const val PLUGIN_NAME = "BlastBridge"
        val AD_RESULT = SignalInfo("ad_result", String::class.java, String::class.java, java.lang.Boolean::class.java)
        val COMMAND = SignalInfo("command", String::class.java, String::class.java)
    }
}
