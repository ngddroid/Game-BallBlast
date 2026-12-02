package com.ngstudio.roverblaster.platform

import android.app.Activity
import android.os.Build
import android.view.Display
import java.lang.ref.WeakReference
import kotlin.math.abs

/**
 * Keeps the display's refresh rate in step with the game's frame-rate setting (60 or 90 FPS).
 *
 * Phones such as the Galaxy A07 run their panel at 120 Hz by default. A game capped at 90 FPS on a 120 Hz panel
 * shows its frames unevenly (one frame for one refresh, the next for two), which reads as judder. Asking for the
 * display mode closest to the target rate gives every frame the same time on screen.
 */
object FrameRate {
    private var activity = WeakReference<Activity>(null)

    fun attach(a: Activity) {
        activity = WeakReference(a)
    }

    fun request(fps: Int) {
        val a = activity.get() ?: return
        a.runOnUiThread {
            val display: Display = (if (Build.VERSION.SDK_INT >= 30) a.display else null)
                ?: @Suppress("DEPRECATION") a.windowManager.defaultDisplay
                ?: return@runOnUiThread
            val cur = display.mode
            val best = display.supportedModes
                .filter { it.physicalWidth == cur.physicalWidth && it.physicalHeight == cur.physicalHeight }
                .minByOrNull { abs(it.refreshRate - fps) } ?: return@runOnUiThread
            val lp = a.window.attributes
            if (lp.preferredDisplayModeId != best.modeId) {
                lp.preferredDisplayModeId = best.modeId
                a.window.attributes = lp
            }
        }
    }
}
