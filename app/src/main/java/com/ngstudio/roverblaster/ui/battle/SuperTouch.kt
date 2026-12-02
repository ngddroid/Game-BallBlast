package com.ngstudio.roverblaster.ui.battle

import android.util.Log
import android.view.MotionEvent
import com.ngstudio.roverblaster.BuildConfig
import androidx.compose.runtime.mutableIntStateOf

/**
 * Touch handling for the battle HUD's Super (power) button.
 *
 * The button itself takes no touches. [com.ngstudio.roverblaster.MainActivity] shows every finger-down to [onTouch]
 * before dispatching it: a finger that lands inside the hit circle while the Super is charged fires it at once,
 * and the very same touch still reaches Godot, so the rover keeps steering and shooting with that finger.
 * A second finger can tap the button while the first one steers. Nothing is ever swallowed, so reaching for the
 * button can no longer leave the rover standing still.
 */
object SuperTouch {
    @Volatile private var cx = 0f
    @Volatile private var cy = 0f
    @Volatile private var radius = 0f

    /** True while the button is on screen, charged, and no panel covers the playground. */
    @Volatile var armed = false

    /** Counts presses (drives the button's press bounce). */
    val presses = mutableIntStateOf(0)

    /** What a press does (set by the button while it is on screen). Runs on the main thread. */
    var onFire: (() -> Unit)? = null

    /** Any finger landing on the button (charged or not); the game must not count it as a double-tap dash. */
    var onButtonTouch: (() -> Unit)? = null

    /** Hit circle in window pixels. */
    fun place(centerX: Float, centerY: Float, r: Float) {
        cx = centerX
        cy = centerY
        radius = r
    }

    fun clear() {
        radius = 0f
        armed = false
        onFire = null
        onButtonTouch = null
    }

    /** Called by the activity for every touch event (main thread); never consumes it. */
    fun onTouch(ev: MotionEvent) {
        val a = ev.actionMasked
        if (a != MotionEvent.ACTION_DOWN && a != MotionEvent.ACTION_POINTER_DOWN) return
        if (radius <= 0f) return
        val i = ev.actionIndex
        val dx = ev.getX(i) - cx
        val dy = ev.getY(i) - cy
        val inside = dx * dx + dy * dy <= radius * radius
        // debug builds: lets QA confirm presses from logcat (adb logcat -s BLOBFALL_SUPER) without touching the phone
        if (BuildConfig.DEBUG && dx * dx + dy * dy <= radius * radius * 4f) {
            Log.d("BLOBFALL_SUPER", "down x=${ev.getX(i).toInt()} y=${ev.getY(i).toInt()} inside=$inside armed=$armed pointer=${ev.getPointerId(i)}")
        }
        if (!inside) return
        onButtonTouch?.invoke()
        if (!armed) return
        armed = false // one Super per charge, even if two fingers land together
        presses.intValue += 1
        onFire?.invoke()
    }
}
