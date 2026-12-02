package com.ngstudio.roverblaster.platform

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/** Short haptic pulses for menu interactions; strength follows the Vibration setting (0 off, 1 light, 2 strong). */
class Haptics(ctx: Context) {
    private val vib: Vibrator? = if (Build.VERSION.SDK_INT >= 31) {
        (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
    } else {
        @Suppress("DEPRECATION") ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }
    var level = 1
    private var last = 0L

    fun pulse(kind: String) {
        val v = vib ?: return
        if (level <= 0 || !v.hasVibrator()) return
        val now = android.os.SystemClock.uptimeMillis()
        if (now - last < 45) return
        last = now
        val (ms, amp) = when (kind) {
            "select" -> 16 to 90
            "reward" -> 40 to 160
            "error" -> 35 to 120
            else -> 12 to 60
        }
        val a = if (level >= 2) amp else (amp * 0.55f).toInt()
        val d = if (level >= 2) ms else (ms * 0.8f).toInt()
        if (Build.VERSION.SDK_INT >= 26) {
            v.vibrate(VibrationEffect.createOneShot(d.toLong(), if (v.hasAmplitudeControl()) a.coerceIn(1, 255) else VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION") v.vibrate(d.toLong())
        }
    }
}
