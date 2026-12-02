package com.ngstudio.roverblaster.ui.kit

import android.annotation.SuppressLint
import android.content.Context
import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.ui.theme.Fredoka
import com.ngstudio.roverblaster.ui.theme.Ink
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/** The art manifest (anchors for rovers, cannons, wheels), copied from the game by tools/sync_native_assets.py. */
object SpriteManifest {
    @Volatile private var sprites: JsonObject? = null

    fun get(ctx: Context): JsonObject {
        sprites?.let { return it }
        val text = ctx.assets.open("sprites_manifest.json").bufferedReader().use { it.readText() }
        val s = Json.parseToJsonElement(text).jsonObject["sprites"]!!.jsonObject
        sprites = s
        return s
    }
}

private fun JsonObject.pt(k: String): Pair<Float, Float>? = this[k]?.jsonArray?.let {
    (it[0].jsonPrimitive.doubleOrNull ?: 0.0).toFloat() to (it[1].jsonPrimitive.doubleOrNull ?: 0.0).toFloat()
}

private fun JsonObject.num(k: String, d: Float) = this[k]?.jsonPrimitive?.doubleOrNull?.toFloat() ?: d

@SuppressLint("DiscouragedApi", "LocalContextResourcesRead")
@Composable
private fun spriteImage(prefix: String, name: String): ImageBitmap? {
    val ctx = LocalContext.current
    val id = remember(prefix, name) { ctx.resources.getIdentifier(prefix + name, "drawable", ctx.packageName) }
    return if (id != 0) ImageBitmap.imageResource(id) else null
}

/**
 * Draws a rover exactly like the game assembles it (body -> cannon -> wheels from the manifest), with its ground
 * point under the cannon mount at the bottom centre of the canvas. [bodyWidthFrac] = body width / canvas width.
 */
@Composable
fun RoverSprite(rover: String, cannon: String, modifier: Modifier = Modifier, bodyWidthFrac: Float = 0.8f, wheelAngle: Float = 0f, side: String = "") {
    val ctx = LocalContext.current
    val man = remember { SpriteManifest.get(ctx) }
    val info = man["rovers/${rover}_body"]?.jsonObject ?: man["rovers/classic_zip_body"]!!.jsonObject
    val cinfo = man["cannons/$cannon"]?.jsonObject ?: man["cannons/blaster"]!!.jsonObject
    val body = spriteImage("pr_", "${rover}_body") ?: spriteImage("pr_", "classic_zip_body")
    val wheelName = info["wheel_sprite"]?.jsonPrimitive?.content?.substringAfterLast('/')?.removeSuffix(".png")
    val wheel = wheelName?.let { spriteImage("pr_", it) }
    val can = spriteImage("pc_", cannon) ?: spriteImage("pc_", "blaster")
    val pod = if (side.isNotEmpty()) spriteImage("ps_", side) else null
    val spin = (info["wheel_kind"]?.jsonPrimitive?.content ?: "wheel") == "wheel"
    val sizes = info["wheel_sizes"]?.jsonArray?.map { it.jsonPrimitive.doubleOrNull?.toFloat() ?: 1f } ?: emptyList()
    Canvas(modifier) {
        if (body == null) return@Canvas
        val gy = info.pt("pivot")?.second ?: 1f
        val cm = info.pt("cannon_mount") ?: (0.5f to 0.3f)
        val ox = size.width * 0.5f
        val oy = size.height * 0.97f
        // Fit the whole assembly (tall cannons such as the Tesla Coil included) inside the canvas.
        var W = size.width * bodyWidthFrac
        if (can != null) {
            val k0 = (info["cannon_scale"]?.jsonObject?.get(cannon)?.jsonPrimitive?.doubleOrNull ?: 0.9).toFloat()
            val cp0 = cinfo.pt("pivot") ?: (0.5f to 0.95f)
            // cannon top above the ground point, per unit of body width
            val rise = (gy - cm.second) * body.height / body.width + cp0.second * can.height * k0 / body.width
            if (rise > 0f) W = minOf(W, (oy - size.height * 0.02f) / rise)
        }
        val s = W / body.width
        val H = body.height * s
        val bodyPos = Offset(ox - cm.first * W, oy - gy * H)
        drawOval(Ink.Shadow.copy(alpha = 0.22f), topLeft = Offset(ox - W * 0.5f, oy - H * 0.04f), size = Size(W, H * 0.12f))
        drawImage(body, dstOffset = IntOffset(bodyPos.x.toInt(), bodyPos.y.toInt()), dstSize = IntSize(W.toInt(), H.toInt()), srcSize = IntSize(body.width, body.height))
        if (can != null) {
            val k = (info["cannon_scale"]?.jsonObject?.get(cannon)?.jsonPrimitive?.doubleOrNull ?: 0.9).toFloat()
            val cw = can.width * s * k
            val ch = can.height * s * k
            val cp = cinfo.pt("pivot") ?: (0.5f to 0.95f)
            val mx = ox
            val my = oy + (cm.second - gy) * H
            drawImage(can, dstOffset = IntOffset((mx - cp.first * cw).toInt(), (my - cp.second * ch).toInt()), dstSize = IntSize(cw.toInt(), ch.toInt()), srcSize = IntSize(can.width, can.height))
        }
        if (wheel != null) {
            val wd0 = info.num("wheel_scale", 0.3f) * W
            info["wheels"]?.jsonArray?.forEachIndexed { i, w ->
                val wd = wd0 * (sizes.getOrNull(i) ?: 1f)
                val a = w.jsonArray
                val cx = bodyPos.x + (a[0].jsonPrimitive.doubleOrNull ?: 0.25).toFloat() * W
                val cy = bodyPos.y + (a[1].jsonPrimitive.doubleOrNull ?: 0.95).toFloat() * H
                rotate(if (spin) wheelAngle else 0f, Offset(cx, cy)) {
                    drawImage(wheel, dstOffset = IntOffset((cx - wd / 2).toInt(), (cy - wd / 2).toInt()), dstSize = IntSize(wd.toInt(), wd.toInt()), srcSize = IntSize(wheel.width, wheel.height))
                }
            }
        }
        // side weapon: two pods floating beside the body, or the Arc Drone above it (like in battle)
        if (pod != null) {
            val ph = H * (if (side == "arc_drone") 0.62f else 0.5f)
            val pw = ph * pod.width / pod.height
            val spots = if (side == "arc_drone") listOf(Offset(ox + W * 0.5f, oy - H * 1.2f)) else listOf(Offset(ox - W * 0.6f, oy - H * 0.42f), Offset(ox + W * 0.6f, oy - H * 0.42f))
            for (c in spots) {
                drawImage(pod, dstOffset = IntOffset((c.x - pw / 2).toInt(), (c.y - ph).toInt()), dstSize = IntSize(pw.toInt(), ph.toInt()), srcSize = IntSize(pod.width, pod.height))
            }
        }
    }
}

/** Paper Gloob palette: face, thickness (lip) and highlight strip. */
val GLOOB_COLORS = listOf(
    Triple(Color(0xFFFF6B5B), Color(0xFFC94A3E), Color(0xFFFF9A8E)),
    Triple(Color(0xFF5BB4F5), Color(0xFF2F7FBF), Color(0xFF9FD6FF)),
    Triple(Color(0xFF4FB477), Color(0xFF2E7D4F), Color(0xFF9EE0A8)),
    Triple(Color(0xFFFFC23D), Color(0xFFC98F12), Color(0xFFFFE08A)),
    Triple(Color(0xFF8E63C9), Color(0xFF5E3D8C), Color(0xFFC4A6EC)),
    Triple(Color(0xFFF27BAA), Color(0xFFB94A78), Color(0xFFFFB3CF)),
    Triple(Color(0xFF1FA39A), Color(0xFF137A73), Color(0xFF7FE0D4)),
)

/**
 * Draws a paper Gloob for menu illustrations: soft drop shadow, darker card thickness, flat face, a highlight
 * strip, cream eyes with ink pupils (looking toward [look]) and an optional number. [squash] > 0 flattens it.
 */
fun DrawScope.paperGloob(c: Offset, r: Float, color: Int, number: String?, tm: TextMeasurer?, squash: Float = 0f, look: Offset = Offset.Zero, blink: Boolean = false) {
    val (face, lip, hi) = GLOOB_COLORS[((color % GLOOB_COLORS.size) + GLOOB_COLORS.size) % GLOOB_COLORS.size]
    val sx = 1f + squash * 0.18f
    val sy = 1f - squash * 0.18f
    withTransform({ scale(sx, sy, Offset(c.x, c.y + r)) }) {
        drawCircle(Ink.Shadow.copy(alpha = 0.18f), r * 1.02f, c + Offset(r * 0.05f, r * 0.16f))
        drawCircle(lip, r, c + Offset(0f, r * 0.07f))
        drawCircle(face, r, c)
        drawArc(hi, startAngle = 200f, sweepAngle = 70f, useCenter = false, topLeft = c - Offset(r * 0.74f, r * 0.74f), size = Size(r * 1.48f, r * 1.48f), style = Stroke(r * 0.12f, cap = androidx.compose.ui.graphics.StrokeCap.Round))
        val ey = c.y - r * 0.22f
        for (sd in intArrayOf(-1, 1)) {
            val e = Offset(c.x + sd * r * 0.28f, ey)
            if (blink) {
                drawLine(Ink.Ink, e - Offset(r * 0.13f, 0f), e + Offset(r * 0.13f, 0f), r * 0.07f, cap = androidx.compose.ui.graphics.StrokeCap.Round)
            } else {
                drawOval(Ink.Cream, topLeft = e - Offset(r * 0.16f, r * 0.19f), size = Size(r * 0.32f, r * 0.38f))
                drawCircle(Ink.Ink, r * 0.085f, e + Offset(look.x * r * 0.05f, r * 0.03f + look.y * r * 0.04f))
                drawCircle(Ink.Cream, r * 0.03f, e + Offset(look.x * r * 0.05f - r * 0.03f, -r * 0.01f))
            }
        }
        if (number != null && tm != null) {
            val st = TextStyle(fontFamily = Fredoka, fontWeight = androidx.compose.ui.text.font.FontWeight(700), fontSize = (r * 0.62f / density).sp, color = Ink.Cream)
            val lay = tm.measure(number, st)
            val p = Offset(c.x - lay.size.width / 2f, c.y + r * 0.42f - lay.size.height / 2f)
            // one layout, two passes: outline in the Gloob's dark tone, then the cream fill on top
            drawText(lay, color = lip, topLeft = p, drawStyle = Stroke(r * 0.12f, join = androidx.compose.ui.graphics.StrokeJoin.Round))
            drawText(lay, color = Ink.Cream, topLeft = p, drawStyle = androidx.compose.ui.graphics.drawscope.Fill)
        }
    }
}

/** Little paper confetti/sparkle burst used by illustrations. */
fun DrawScope.paperBurst(c: Offset, r: Float, t: Float, color: Color) {
    val k = (1f - t).coerceIn(0f, 1f)
    for (i in 0 until 10) {
        val a = i * (2 * PI / 10).toFloat()
        val d = r * (0.6f + 1.6f * t)
        val p = c + Offset(cos(a) * d, sin(a) * d)
        drawRoundRect(if (i % 2 == 0) color else Ink.Cream, topLeft = p - Offset(r * 0.09f, r * 0.05f), size = Size(r * 0.18f * k + 1f, r * 0.1f * k + 1f), cornerRadius = CornerRadius(3f, 3f))
    }
}

@Suppress("unused")
private fun DrawScope.debugCross(p: Offset) = translate(p.x, p.y) { drawCircle(Color.Red, 4f) }
