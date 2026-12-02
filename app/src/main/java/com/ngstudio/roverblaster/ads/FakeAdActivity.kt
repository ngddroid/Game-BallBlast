package com.ngstudio.roverblaster.ads

import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.SystemClock
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.addCallback
import androidx.activity.enableEdgeToEdge
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

/**
 * Debug-only stand-in for a rewarded video ad: a 5-second countdown, then "Claim reward".
 * Leaving early (back gesture) gives no reward, exactly like a real rewarded ad.
 */
class FakeAdActivity : ComponentActivity() {

    private var rewarded = false
    private var finished = false
    private val totalMs = 5_000L
    private var startAt = 0L
    private lateinit var ring: CountdownRing
    private lateinit var claim: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        WindowInsetsControllerCompat(window, window.decorView).apply {
            hide(WindowInsetsCompat.Type.systemBars())
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        }
        val dp = resources.displayMetrics.density
        val bold = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)

        val root = FrameLayout(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(0xFF2B1766.toInt(), 0xFF1A0F3C.toInt(), 0xFF0E0824.toInt()),
            )
        }
        val chip = TextView(this).apply {
            text = "AD · DEBUG"
            setTextColor(Color.WHITE)
            textSize = 13f
            typeface = bold
            setPadding((12 * dp).toInt(), (6 * dp).toInt(), (12 * dp).toInt(), (6 * dp).toInt())
            background = GradientDrawable().apply { cornerRadius = 40 * dp; setColor(0x55FFFFFF) }
        }
        root.addView(chip, FrameLayout.LayoutParams(-2, -2, Gravity.TOP or Gravity.START).apply {
            setMargins((20 * dp).toInt(), (36 * dp).toInt(), 0, 0)
        })

        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
        }
        ring = CountdownRing(this)
        column.addView(ring, LinearLayout.LayoutParams((150 * dp).toInt(), (150 * dp).toInt()))
        column.addView(TextView(this).apply {
            text = "Ad placeholder"
            setTextColor(Color.WHITE)
            textSize = 28f
            typeface = bold
            gravity = Gravity.CENTER
            setPadding(0, (24 * dp).toInt(), 0, (8 * dp).toInt())
        })
        column.addView(TextView(this).apply {
            text = "Debug build: a real rewarded video plays here once ads are added."
            setTextColor(0xCCFFFFFF.toInt())
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding((40 * dp).toInt(), 0, (40 * dp).toInt(), (36 * dp).toInt())
        })
        claim = TextView(this).apply {
            text = "CLAIM REWARD"
            setTextColor(0xFF2A1400.toInt())
            textSize = 20f
            typeface = bold
            gravity = Gravity.CENTER
            setPadding((36 * dp).toInt(), (16 * dp).toInt(), (36 * dp).toInt(), (16 * dp).toInt())
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(0xFFFFE27A.toInt(), 0xFFFFB627.toInt()),
            ).apply { cornerRadius = 22 * dp }
            alpha = 0.35f
            isEnabled = false
            setOnClickListener { complete(true) }
        }
        column.addView(claim, LinearLayout.LayoutParams(-2, -2))
        root.addView(column, FrameLayout.LayoutParams(-1, -2, Gravity.CENTER))
        setContentView(root)

        onBackPressedDispatcher.addCallback(this) { complete(rewarded) }
        startAt = SystemClock.uptimeMillis()
        tick()
    }

    private fun tick() {
        if (finished) return
        val elapsed = SystemClock.uptimeMillis() - startAt
        val left = (totalMs - elapsed).coerceAtLeast(0)
        ring.progress = elapsed.toFloat() / totalMs
        ring.label = if (left > 0) ((left + 999) / 1000).toString() else "✓"
        ring.invalidate()
        if (left > 0) {
            ring.postDelayed({ tick() }, 50)
        } else {
            rewarded = true
            claim.isEnabled = true
            claim.animate().alpha(1f).scaleX(1.06f).scaleY(1.06f).setDuration(220)
                .withEndAction { claim.animate().scaleX(1f).scaleY(1f).setDuration(160) }
        }
    }

    private fun complete(reward: Boolean) {
        if (finished) return
        finished = true
        FakeAdGateway.finish(reward)
        finish()
    }

    override fun onDestroy() {
        super.onDestroy()
        if (!finished) FakeAdGateway.finish(false)
    }

    private class CountdownRing(context: Context) : View(context) {
        var progress = 0f
        var label = "5"
        private val dp = resources.displayMetrics.density
        private val track = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE; strokeWidth = 12 * dp; color = 0x33FFFFFF
        }
        private val arc = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE; strokeWidth = 12 * dp; strokeCap = Paint.Cap.ROUND
        }
        private val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE; textAlign = Paint.Align.CENTER; textSize = 54 * dp
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        private val box = RectF()

        override fun onDraw(canvas: Canvas) {
            val pad = 10 * dp
            box.set(pad, pad, width - pad, height - pad)
            arc.shader = LinearGradient(0f, 0f, width.toFloat(), height.toFloat(),
                0xFF3FE0FF.toInt(), 0xFFFF3FA4.toInt(), Shader.TileMode.CLAMP)
            canvas.drawArc(box, 0f, 360f, false, track)
            canvas.drawArc(box, -90f, 360f * progress, false, arc)
            val y = height / 2f - (text.descent() + text.ascent()) / 2f
            canvas.drawText(label, width / 2f, y, text)
        }
    }

    companion object {
        fun intent(context: Context, placement: String): Intent =
            Intent(context, FakeAdActivity::class.java).putExtra("placement", placement)
    }
}
