package com.ngstudio.roverblaster.bridge

import android.app.Activity
import android.graphics.Rect
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat

/**
 * Remembers the window's safe-area insets (updated on the UI thread by the insets listener in MainActivity) so
 * the Godot thread can read them at any time. Uses insets *ignoring visibility*: the game hides the system bars,
 * and Android then reports a top inset of 0, which made the HUD slide under the status bar and camera.
 */
object SafeArea {
    @Volatile private var top = 0
    @Volatile private var bottom = 0
    @Volatile private var left = 0
    @Volatile private var right = 0

    fun update(insets: WindowInsetsCompat) {
        val types = WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout()
        val i = insets.getInsetsIgnoringVisibility(types)
        val cut = insets.getInsets(WindowInsetsCompat.Type.displayCutout())
        top = maxOf(i.top, cut.top)
        bottom = maxOf(i.bottom, cut.bottom)
        left = maxOf(i.left, cut.left)
        right = maxOf(i.right, cut.right)
    }

    fun current(): IntArray = intArrayOf(top, bottom, left, right)

    /** Excludes the bottom band of the content view from system back gestures (Android caps it at 200 dp). */
    fun excludeBottom(activity: Activity, heightPx: Int) {
        val root: View = activity.findViewById(android.R.id.content) ?: return
        if (heightPx <= 0) {
            ViewCompat.setSystemGestureExclusionRects(root, emptyList())
            return
        }
        val apply = {
            val h = root.height
            val w = root.width
            ViewCompat.setSystemGestureExclusionRects(root, listOf(Rect(0, (h - heightPx).coerceAtLeast(0), w, h)))
        }
        if (root.height > 0) apply() else root.post { apply() }
    }
}
