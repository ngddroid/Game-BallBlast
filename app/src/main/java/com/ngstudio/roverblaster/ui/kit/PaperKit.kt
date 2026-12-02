package com.ngstudio.roverblaster.ui.kit

import android.annotation.SuppressLint
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageShader
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.ShaderBrush
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.R
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.PaperStyle
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type

/** Sounds and haptics for UI interactions (wired to MenuAudio and the vibrator by the app). */
interface Feedback {
    fun sound(name: String) {}
    fun haptic(kind: String) {}
}

val LocalFeedback = staticCompositionLocalOf<Feedback> { object : Feedback {} }

@Composable
fun ProvideFeedback(f: Feedback, content: @Composable () -> Unit) =
    CompositionLocalProvider(LocalFeedback provides f, content = content)

/** Paper fibre texture as a tiling brush (cached per composition). */
@Composable
fun grainBrush(): ShaderBrush {
    val img = androidx.compose.ui.graphics.ImageBitmap.imageResource(R.drawable.pu_paper_grain)
    return remember(img) { ShaderBrush(ImageShader(img, TileMode.Repeated, TileMode.Repeated)) }
}

/**
 * Draws a card-stock shape filling the element: layered soft shadow, darker lip (thickness) under the face, flat
 * face with fibre grain, and a lighter cut edge along the top. [press] 0..1 sinks the face onto the lip.
 */
fun DrawScope.paperShape(style: PaperStyle, corner: Float, lip: Float, press: Float, grain: ShaderBrush?, shadow: Boolean = true) {
    val w = size.width
    val h = size.height
    val faceH = h - lip
    val drop = lip * 0.75f * press
    val r = CornerRadius(corner, corner)
    if (shadow) {
        val a = 0.08f * (1f - press * 0.5f)
        for (k in 1..3) {
            drawRoundRect(Ink.Shadow.copy(alpha = a), topLeft = Offset(k * 0.6f, lip * 0.4f + k * 2.2f), size = Size(w, faceH), cornerRadius = r)
        }
    }
    drawRoundRect(style.lip, topLeft = Offset(0f, lip), size = Size(w, faceH), cornerRadius = r)
    drawRoundRect(style.face, topLeft = Offset(0f, drop), size = Size(w, faceH), cornerRadius = r)
    if (grain != null) drawRoundRect(grain, topLeft = Offset(0f, drop), size = Size(w, faceH), cornerRadius = r, alpha = 0.55f)
    drawRoundRect(style.hi, topLeft = Offset(corner * 0.6f, drop + 1.5f), size = Size(w - corner * 1.2f, 3f), cornerRadius = CornerRadius(2f, 2f))
}

/** Card-stock background for any element; content should leave [lip] space at the bottom. */
@Composable
fun Modifier.paper(style: PaperStyle, corner: Dp = 20.dp, lip: Dp = 6.dp, press: Float = 0f, shadow: Boolean = true): Modifier {
    val g = grainBrush()
    return this.drawBehind { paperShape(style, corner.toPx(), lip.toPx(), press, g, shadow) }
}

/** Text with a cut-paper outline (stroke layer under the fill). */
@Composable
fun OutlinedText(text: String, style: TextStyle, color: Color, outline: Color, stroke: Dp = 3.dp, modifier: Modifier = Modifier, align: TextAlign = TextAlign.Center) {
    Box(modifier) {
        BasicText(text, style = style.copy(color = outline, textAlign = align, drawStyle = Stroke(with(androidx.compose.ui.platform.LocalDensity.current) { stroke.toPx() } * 2f, join = androidx.compose.ui.graphics.StrokeJoin.Round)))
        BasicText(text, style = style.copy(color = color, textAlign = align))
    }
}

/** A paper icon sticker by name (res/drawable-nodpi/pi_<name>.png). */
@SuppressLint("DiscouragedApi", "LocalContextResourcesRead")
@Composable
fun PIcon(name: String, size: Dp, modifier: Modifier = Modifier, prefix: String = "pi_") {
    val ctx = LocalContext.current
    val id = remember(name, prefix) { ctx.resources.getIdentifier(prefix + name, "drawable", ctx.packageName) }
    when {
        id != 0 -> Image(painterResource(id), null, modifier.size(size), contentScale = ContentScale.Fit)
        name == "pause" -> Canvas(modifier.size(size)) {
            val bw = this.size.width * 0.22f
            val bh = this.size.height * 0.62f
            val top = (this.size.height - bh) * 0.5f
            for (x in floatArrayOf(this.size.width * 0.24f, this.size.width * 0.54f)) {
                drawRoundRect(Ink.Cream, topLeft = Offset(x, top), size = Size(bw, bh), cornerRadius = CornerRadius(bw * 0.4f, bw * 0.4f))
            }
        }
        else -> Spacer(modifier.size(size))
    }
}

/** Press feedback: the face sinks onto its lip with a spring; sound + haptic on tap. */
@Composable
fun rememberPress(): Pair<MutableInteractionSource, Float> {
    val src = remember { MutableInteractionSource() }
    val pressed by src.collectIsPressedAsState()
    val p by animateFloatAsState(if (pressed) 1f else 0f, spring(dampingRatio = 0.55f, stiffness = 1400f), label = "press")
    return src to p
}

/** Card-stock button: icon + outlined label (+ optional sub line), with a pressed-paper animation. */
@Composable
fun PaperButton(
    text: String,
    style: PaperStyle,
    modifier: Modifier = Modifier,
    icon: String? = null,
    sub: String? = null,
    height: Dp = 56.dp,
    fontSize: Float = 20f,
    enabled: Boolean = true,
    sound: String = "ui_tap",
    badge: String? = null,
    onClick: () -> Unit,
) {
    val (src, press) = rememberPress()
    val fb = LocalFeedback.current
    val st = if (enabled) style else Styles.Grey
    // propagateMinConstraints: a fixed/filled width from the caller stretches the face; otherwise it wraps its label
    Box(modifier.height(height), propagateMinConstraints = true) {
        Box(
            Modifier
                .fillMaxHeight()
                .clickable(src, null, enabled = enabled) {
                    fb.sound(sound)
                    fb.haptic("tap")
                    onClick()
                }
                .paper(st, corner = (height.value * 0.32f).coerceIn(12f, 26f).dp, lip = 6.dp, press = press)
                .padding(horizontal = if (text.isEmpty()) 6.dp else 12.dp),
            contentAlignment = Alignment.Center,
        ) {
            Column(
                Modifier.offset { IntOffset(0, (press * 4.dp.toPx()).toInt() - 3.dp.roundToPx()) },
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    if (icon != null) {
                        PIcon(icon, (fontSize * 1.5f).dp)
                        if (text.isNotEmpty()) Spacer(Modifier.width(6.dp))
                    }
                    if (text.isNotEmpty()) OutlinedText(text, Type.Button.copy(fontSize = fontSize.sp), st.text, st.outline, if (st.text == Ink.Ink) 0.dp else 2.5.dp)
                }
                if (sub != null) OutlinedText(sub, Type.Number.copy(fontSize = (fontSize * 0.62f).sp), st.text.copy(alpha = 0.95f), st.outline, if (st.text == Ink.Ink) 0.dp else 2.dp)
            }
            if (badge != null) Badge(badge, Modifier.align(Alignment.TopEnd).offset(18.dp, (-8).dp))
        }
    }
}

/** Small red paper badge ("!" or a count). */
@Composable
fun Badge(text: String, modifier: Modifier = Modifier) {
    Box(
        modifier
            .size(22.dp)
            .clip(CircleShape)
            .background(Ink.Cream)
            .padding(2.dp)
            .clip(CircleShape)
            .background(Ink.Poppy),
        contentAlignment = Alignment.Center,
    ) { BasicText(text, style = Type.Small.copy(color = Ink.Cream, fontSize = 11.sp, textAlign = TextAlign.Center)) }
}

/** Cream paper card container. */
@Composable
fun PaperCard(modifier: Modifier = Modifier, style: PaperStyle = LocalMenuTheme.current.card, corner: Dp = 22.dp, content: @Composable BoxScope.() -> Unit) {
    Box(modifier.paper(style, corner, 7.dp).padding(bottom = 7.dp), content = content)
}

/** Currency counter: icon sticker + number on a cream paper pill; counts up smoothly. */
@Composable
fun CurrencyPill(amount: Long, icon: String, modifier: Modifier = Modifier, onClick: (() -> Unit)? = null) {
    val anim = remember { Animatable(amount.toFloat()) }
    LaunchedEffect(amount) { anim.animateTo(amount.toFloat(), tween(650)) }
    val th = LocalMenuTheme.current
    Box(
        modifier
            .height(42.dp)
            .then(if (onClick != null) Modifier.clickable { onClick() } else Modifier)
            .paper(th.card, 21.dp, 5.dp),
    ) {
        Row(Modifier.fillMaxHeight().padding(start = 4.dp, end = 14.dp, bottom = 5.dp), verticalAlignment = Alignment.CenterVertically) {
            PIcon(icon, 34.dp)
            Spacer(Modifier.width(6.dp))
            BasicText(Fmt.short(anim.value.toLong()), style = Type.Number.copy(color = th.card.text, fontSize = 18.sp))
        }
    }
}

/** Stitched paper ribbon with V-cut tails and an outlined title. */
@Composable
fun Ribbon(text: String, style: PaperStyle, modifier: Modifier = Modifier) {
    val measurer = rememberTextMeasurer()
    Canvas(modifier.height(58.dp)) {
        val w = size.width
        val h = size.height * 0.72f
        val y0 = (size.height - h) * 0.5f
        val tail = 30.dp.toPx()
        val sh = Ink.Shadow.copy(alpha = 0.25f)
        for (sd in intArrayOf(-1, 1)) {
            fun px(x: Float) = if (sd < 0) x else w - x
            val p = Path().apply {
                moveTo(px(tail * 1.2f), y0 + 10f); lineTo(px(0f), y0 + 10f); lineTo(px(tail * 0.5f), y0 + 10f + h * 0.5f)
                lineTo(px(0f), y0 + 10f + h); lineTo(px(tail * 1.2f), y0 + 10f + h); close()
            }
            drawPath(p, sh)
            drawPath(p, style.lip)
        }
        val bandL = tail * 0.8f
        val bw = w - bandL * 2f
        drawRoundRect(sh, topLeft = Offset(bandL, y0 + 6f), size = Size(bw, h), cornerRadius = CornerRadius(10f, 10f))
        drawRoundRect(style.face, topLeft = Offset(bandL, y0), size = Size(bw, h), cornerRadius = CornerRadius(10f, 10f))
        drawRect(style.hi, topLeft = Offset(bandL + 8f, y0), size = Size(bw - 16f, 3f))
        drawRect(style.lip, topLeft = Offset(bandL + 8f, y0 + h - 5f), size = Size(bw - 16f, 5f))
        var x = bandL + 14f
        while (x < bandL + bw - 24f) {
            drawLine(Ink.Cream.copy(alpha = 0.55f), Offset(x, y0 + 9f), Offset(x + 10f, y0 + 9f), 2.5f)
            drawLine(Ink.Cream.copy(alpha = 0.55f), Offset(x, y0 + h - 12f), Offset(x + 10f, y0 + h - 12f), 2.5f)
            x += 20f
        }
        val ts = Type.Button.copy(fontSize = 22.sp, color = Ink.Cream)
        val layout = measurer.measure(text, ts)
        val tx = (w - layout.size.width) * 0.5f
        val ty = y0 + (h - layout.size.height) * 0.5f
        drawText(layout, color = sh, topLeft = Offset(tx, ty + 2f), drawStyle = androidx.compose.ui.graphics.drawscope.Fill)
        drawText(layout, color = style.outline, topLeft = Offset(tx, ty), drawStyle = Stroke(6f, join = androidx.compose.ui.graphics.StrokeJoin.Round))
        drawText(layout, color = Ink.Cream, topLeft = Offset(tx, ty), drawStyle = androidx.compose.ui.graphics.drawscope.Fill)
    }
}

/** ON/OFF paper switch. */
@Composable
fun PaperToggle(on: Boolean, modifier: Modifier = Modifier, onChange: (Boolean) -> Unit) {
    PaperButton(if (on) "ON" else "OFF", if (on) Styles.Green else Styles.Grey, modifier.width(86.dp), height = 44.dp, fontSize = 16f, sound = "ui_tab") { onChange(!on) }
}

/** Row of paper choice chips (OFF / LIGHT / STRONG …). */
@Composable
fun PaperChoice(options: List<String>, selected: Int, modifier: Modifier = Modifier, onSelect: (Int) -> Unit) {
    Row(modifier, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        options.forEachIndexed { i, label ->
            PaperButton(label, if (i == selected) Styles.Gold else Styles.Dark, Modifier.widthIn(min = 58.dp), height = 42.dp, fontSize = 13f, sound = "ui_tab") {
                if (i != selected) onSelect(i)
            }
        }
    }
}

/** Paper slider 0..1 with a mustard knob. */
@Composable
fun PaperSlider(value: Float, modifier: Modifier = Modifier, onChange: (Float) -> Unit, onDone: () -> Unit = {}) {
    var w by remember { mutableFloatStateOf(1f) }
    Box(
        modifier
            .height(36.dp)
            .onSizeChanged { w = it.width.toFloat().coerceAtLeast(1f) }
            .pointerInput(Unit) { detectTapGestures { onChange((it.x / w).coerceIn(0f, 1f)); onDone() } }
            .pointerInput(Unit) { detectHorizontalDragGestures(onDragEnd = onDone) { c, _ -> onChange((c.position.x / w).coerceIn(0f, 1f)) } },
        contentAlignment = Alignment.CenterStart,
    ) {
        Box(Modifier.fillMaxWidth().height(14.dp).clip(CircleShape).background(Ink.Paper))
        Box(Modifier.fillMaxWidth(value.coerceIn(0.02f, 1f)).height(14.dp).clip(CircleShape).background(Ink.Sky))
        Box(
            Modifier
                .offset { IntOffset(((w - 30.dp.toPx()) * value).toInt(), 0) }
                .size(30.dp)
                .paper(Styles.Gold, 15.dp, 4.dp),
        )
    }
}

/** Full-screen scrim with a paper card that springs in, a ribbon title and a content column. */
@Composable
fun PaperDialog(title: String, ribbon: PaperStyle = Styles.Coral, modifier: Modifier = Modifier, onDismiss: (() -> Unit)?, content: @Composable () -> Unit) {
    val appear = remember { Animatable(0f) }
    val fb = LocalFeedback.current
    LaunchedEffect(Unit) {
        fb.sound("ui_open")
        appear.animateTo(1f, spring(dampingRatio = 0.6f, stiffness = 420f))
    }
    if (onDismiss != null) androidx.activity.compose.BackHandler { onDismiss() }
    Box(
        Modifier
            .fillMaxSize()
            .graphicsLayer { alpha = appear.value.coerceIn(0f, 1f) }
            .background(Ink.Shadow.copy(alpha = 0.55f))
            .pointerInput(Unit) { detectTapGestures { onDismiss?.invoke() } },
        contentAlignment = Alignment.Center,
    ) {
        Box(
            modifier
                .padding(horizontal = 18.dp)
                .widthIn(max = 440.dp)
                .fillMaxWidth()
                .graphicsLayer { val k = 0.8f + 0.2f * appear.value; scaleX = k; scaleY = k }
                .pointerInput(Unit) { detectTapGestures { } },
        ) {
            Column(
                Modifier
                    .padding(top = 26.dp)
                    .fillMaxWidth()
                    .paper(LocalMenuTheme.current.card, 26.dp, 8.dp)
                    .padding(start = 18.dp, end = 18.dp, top = 40.dp, bottom = 26.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) { content() }
            Ribbon(title, ribbon, Modifier.fillMaxWidth(0.86f).align(Alignment.TopCenter))
        }
    }
}

/** Menu background: soft paper sky gradient, fibre grain and layered paper hills along the bottom. */
@Composable
fun PaperBackdrop(modifier: Modifier = Modifier) {
    val th = LocalMenuTheme.current
    val g = grainBrush()
    Box(modifier.fillMaxSize().background(Brush.verticalGradient(th.sky))) {
        Image(
            painterResource(th.hills), null,
            Modifier.fillMaxWidth().align(Alignment.BottomCenter),
            contentScale = ContentScale.FillWidth, alpha = 0.92f,
        )
        Canvas(Modifier.fillMaxSize()) { drawRect(g, alpha = if (th.light) 0.5f else 0.3f) }
    }
}

/** Scale-in pop for content appearing (stagger with [delayMs]). */
@Composable
fun Modifier.popIn(delayMs: Int = 0): Modifier {
    val a = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        kotlinx.coroutines.delay(delayMs.toLong())
        a.animateTo(1f, spring(dampingRatio = 0.55f, stiffness = 500f))
    }
    return this.graphicsLayer { val k = 0.7f + 0.3f * a.value; scaleX = k; scaleY = k; alpha = a.value.coerceIn(0f, 1f) }
}

/** Gentle breathing scale for the main call to action. */
@Composable
fun Modifier.breathe(amount: Float = 0.025f, periodMs: Int = 1400): Modifier {
    val t = androidx.compose.animation.core.rememberInfiniteTransition(label = "breathe")
    val s = t.animateFloat(1f, 1f + amount, androidx.compose.animation.core.infiniteRepeatable(tween(periodMs / 2), androidx.compose.animation.core.RepeatMode.Reverse), label = "s")
    // read in the layer phase only: the element is not recomposed every frame
    return this.graphicsLayer { scaleX = s.value; scaleY = s.value }
}

object Fmt {
    private val nf = java.text.NumberFormat.getIntegerInstance()
    fun commas(n: Long): String = nf.format(n)
    fun commas(n: Int): String = nf.format(n.toLong())

    /** 950, 12.4K, 3.1M (same as the game's UIKit.num). */
    fun short(n: Long): String {
        var a = kotlin.math.abs(n.toDouble())
        if (a < 1000) return n.toString()
        val units = arrayOf("K", "M", "B", "T")
        var i = -1
        while (a >= 1000 && i < units.size - 1) { a /= 1000; i++ }
        var s = if (a < 100) "%.1f".format(a) else a.toInt().toString()
        if (s.endsWith(".0")) s = s.dropLast(2)
        return (if (n < 0) "-" else "") + s + units[i]
    }

    fun hm(sec: Long): String {
        val h = sec / 3600
        val m = (sec % 3600) / 60
        return if (h > 0) "%dh%02d".format(h, m) else "%dm".format(maxOf(m, 1))
    }
}
