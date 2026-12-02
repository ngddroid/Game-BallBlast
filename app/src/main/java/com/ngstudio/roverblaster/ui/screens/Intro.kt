package com.ngstudio.roverblaster.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsIgnoringVisibility
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsIgnoringVisibility
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.ui.kit.LocalFeedback
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperBackdrop
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperCard
import com.ngstudio.roverblaster.ui.kit.RoverSprite
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.kit.paperBurst
import com.ngstudio.roverblaster.ui.kit.paperGloob
import com.ngstudio.roverblaster.ui.kit.popIn
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.sin

/** Native splash: paper sky, the logo popping in, a paper loading strip and Zippy's rover on the hills. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SplashScreen(ready: Boolean, onDone: () -> Unit) {
    val bar = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        bar.animateTo(0.85f, tween(1100))
        while (!ready) delay(50)
        bar.animateTo(1f, tween(250))
        delay(150)
        onDone()
    }
    Box(Modifier.fillMaxSize()) {
        PaperBackdrop()
        Column(Modifier.fillMaxSize().padding(top = 150.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            PIcon("logo", 330.dp, Modifier.popIn(), prefix = "p_")
            PIcon("logo_sub", 210.dp, Modifier.popIn(250).height(40.dp), prefix = "p_")
        }
        Column(
            Modifier.align(Alignment.BottomCenter).fillMaxWidth().windowInsetsPadding(WindowInsets.navigationBarsIgnoringVisibility).padding(bottom = 40.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            RoverSprite("classic_zip", "blaster", Modifier.size(200.dp, 150.dp), 0.7f)
            Spacer(Modifier.height(24.dp))
            Box(Modifier.fillMaxWidth(0.62f).height(30.dp).paper(Styles.Cream, 15.dp, 5.dp)) {
                Box(
                    Modifier.padding(start = 4.dp, top = 4.dp, end = 4.dp, bottom = 9.dp).fillMaxWidth(bar.value.coerceAtLeast(0.06f)).height(17.dp)
                        .clip(RoundedCornerShape(9.dp)).background(Ink.Coral),
                )
                BasicText("LOADING ${(bar.value * 100).toInt()}%", Modifier.align(Alignment.Center).padding(bottom = 5.dp), style = Type.Label.copy(color = Ink.Ink))
            }
        }
    }
}

private val PAGES = listOf(
    "GLOOBS ARE FALLING!" to "A cosmic storm is raining wobbly jelly Gloobs onto Zippy's planets.",
    "DRAG & BLAST" to "Drag anywhere to move. Hold your finger down to fire. Try it here!",
    "POP BIG INTO SMALL" to "Big Gloobs split into smaller ones. Pop them all for coins!",
    "UPGRADE · COLLECT · EXPLORE" to "Power up your cannon, collect rovers, pets and themes, and travel 10,000 levels.",
)

/** First-launch onboarding: four pages with live paper scenes and a NEXT button. There is no skip button. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun OnboardingScreen(onFinish: () -> Unit, onBackFromFirst: () -> Unit) {
    var page by remember { mutableIntStateOf(0) }
    val fb = LocalFeedback.current
    BackHandler { if (page > 0) page-- else onBackFromFirst() }
    Box(Modifier.fillMaxSize()) {
        PaperBackdrop()
        Column(
            Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.statusBarsIgnoringVisibility).windowInsetsPadding(WindowInsets.navigationBarsIgnoringVisibility)
                .padding(horizontal = 18.dp, vertical = 10.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            PIcon("logo", 220.dp, prefix = "p_")
            Spacer(Modifier.height(8.dp))
            PaperCard(Modifier.fillMaxWidth().weight(1f)) {
                AnimatedContent(page, transitionSpec = {
                    (slideInHorizontally { it / 3 } + fadeIn()).togetherWith(slideOutHorizontally { -it / 3 } + fadeOut())
                }, label = "scene", modifier = Modifier.clipToBounds()) { p ->
                    when (p) {
                        0 -> FallingScene()
                        1 -> BlastScene()
                        2 -> SplitScene()
                        else -> CollectScene()
                    }
                }
            }
            Spacer(Modifier.height(14.dp))
            PaperCard(Modifier.fillMaxWidth()) {
                Column(Modifier.fillMaxWidth().padding(18.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    AnimatedContent(page, label = "text") { p ->
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            BasicText(PAGES[p].first, style = Type.Display.copy(color = Ink.Ink, fontSize = 24.sp, textAlign = TextAlign.Center))
                            Spacer(Modifier.height(6.dp))
                            BasicText(PAGES[p].second, style = Type.Body.copy(color = Ink.Ink2, fontSize = 15.sp, textAlign = TextAlign.Center))
                        }
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (i in PAGES.indices) {
                            Box(Modifier.size(if (i == page) 26.dp else 12.dp, 12.dp).clip(CircleShape).background(if (i == page) Ink.Coral else Ink.Paper))
                        }
                    }
                    PaperButton(if (page == PAGES.size - 1) "LET'S BLAST!" else "NEXT", if (page == PAGES.size - 1) Styles.Coral else Styles.Gold,
                        Modifier.fillMaxWidth(0.78f), icon = "play", height = 62.dp, fontSize = 24f, sound = "ui_tab") {
                        if (page < PAGES.size - 1) page++ else onFinish()
                    }
                }
            }
        }
    }
}

private class Ball(var x: Float, var y: Float, var vx: Float, var vy: Float, val r: Float, val color: Int, var n: Int, var squash: Float = 0f)

/** Frame clock for illustrations: returns seconds since the previous frame. */
@Composable
private fun rememberTicker(onFrame: (Float) -> Unit): Long {
    var frame by remember { mutableLongStateOf(0L) }
    LaunchedEffect(Unit) {
        var last = 0L
        while (true) {
            withFrameNanos { now ->
                val dt = if (last == 0L) 0.016f else ((now - last) / 1e9f).coerceIn(0f, 0.05f)
                last = now
                onFrame(dt)
                frame = now
            }
        }
    }
    return frame
}

private fun bounce(b: Ball, w: Float, h: Float, dt: Float, g: Float = 1500f) {
    b.vy += g * dt
    b.x += b.vx * dt
    b.y += b.vy * dt
    if (b.x < b.r) { b.x = b.r; b.vx = abs(b.vx) }
    if (b.x > w - b.r) { b.x = w - b.r; b.vx = -abs(b.vx) }
    if (b.y > h - b.r) { b.y = h - b.r; b.vy = -minOf(abs(b.vy), 1100f + b.r * 2f); b.squash = 1f }
    b.squash = (b.squash - dt * 5f).coerceAtLeast(0f)
}

@Composable
private fun FallingScene() {
    val tm = rememberTextMeasurer()
    val balls = remember { mutableListOf<Ball>() }
    var size by remember { mutableStateOf(Offset(1f, 1f)) }
    val frame = rememberTicker { dt ->
        if (balls.isEmpty() && size.x > 10f) {
            listOf(Triple(0.2f, 48f, 0), Triple(0.5f, 64f, 5), Triple(0.75f, 40f, 1), Triple(0.4f, 30f, 3)).forEachIndexed { i, (fx, r, c) ->
                balls += Ball(size.x * fx, -r - i * 140f, (if (i % 2 == 0) 160f else -140f), 0f, r * 1.6f, c, listOf(12, 48, 8, 4)[i])
            }
        }
        balls.forEach { bounce(it, size.x, size.y, dt) }
    }
    Canvas(Modifier.fillMaxSize().padding(10.dp)) {
        size = Offset(this.size.width, this.size.height)
        frame.let { }
        balls.forEach { paperGloob(Offset(it.x, it.y), it.r, it.color, it.n.toString(), tm, it.squash) }
    }
}

@Composable
private fun BlastScene() {
    val tm = rememberTextMeasurer()
    var size by remember { mutableStateOf(Offset(1f, 1f)) }
    var roverX by remember { mutableFloatStateOf(-1f) }
    var holding by remember { mutableStateOf(false) }
    val target = remember { Ball(0f, 0f, 220f, 0f, 70f, 1, 12) }
    val shots = remember { mutableListOf<Offset>() }
    var cool by remember { mutableFloatStateOf(0f) }
    var burst by remember { mutableFloatStateOf(-1f) }
    var burstAt by remember { mutableStateOf(Offset.Zero) }
    val fb = LocalFeedback.current
    val frame = rememberTicker { dt ->
        if (size.x < 10f) return@rememberTicker
        if (roverX < 0f) { roverX = size.x / 2f; target.x = size.x * 0.3f; target.y = size.y * 0.3f }
        bounce(target, size.x, size.y * 0.72f, dt, 900f)
        cool -= dt
        if (holding && cool <= 0f) { shots += Offset(roverX, size.y - 120f); cool = 0.11f }
        val it = shots.listIterator()
        while (it.hasNext()) {
            val s = it.next()
            val n = Offset(s.x, s.y - 1500f * dt)
            if ((n - Offset(target.x, target.y)).getDistance() < target.r) {
                it.remove()
                target.n -= 1
                if (target.n <= 0) {
                    burst = 0f; burstAt = Offset(target.x, target.y); fb.sound("coin")
                    target.n = 12; target.x = size.x * (0.2f + Math.random().toFloat() * 0.6f); target.y = 60f; target.vy = 0f
                }
            } else if (n.y < 0) it.remove() else it.set(n)
        }
        if (burst >= 0f) { burst += dt * 2f; if (burst > 1f) burst = -1f }
    }
    Box(
        Modifier.fillMaxSize().padding(10.dp).pointerInput(Unit) {
            awaitEachGesture {
                val down = awaitFirstDown()
                holding = true
                roverX = down.position.x
                var ev = awaitPointerEvent()
                while (ev.changes.any { it.pressed }) {
                    roverX = ev.changes.first().position.x.coerceIn(60f, size.x - 60f)
                    ev = awaitPointerEvent()
                }
                holding = false
            }
        },
    ) {
        Canvas(Modifier.fillMaxSize()) {
            size = Offset(this.size.width, this.size.height)
            frame.let { }
            paperGloob(Offset(target.x, target.y), target.r, target.color, target.n.toString(), tm, target.squash, Offset((roverX - target.x) / 300f, 1f))
            shots.forEach { s -> drawRoundRect(Ink.Cream, topLeft = s - Offset(5f, 14f), size = androidx.compose.ui.geometry.Size(10f, 28f), cornerRadius = androidx.compose.ui.geometry.CornerRadius(5f, 5f)) }
            if (burst >= 0f) paperBurst(burstAt, 60f, burst, Ink.Sky)
        }
        val px = with(androidx.compose.ui.platform.LocalDensity.current) { roverX.coerceAtLeast(0f).toDp() }
        RoverSprite("classic_zip", "blaster", Modifier.align(Alignment.BottomStart).padding(start = (px - 70.dp).coerceAtLeast(0.dp)).size(140.dp, 110.dp), 0.85f)
        if (!holding) BasicText("HOLD & DRAG", Modifier.align(Alignment.TopCenter).padding(top = 8.dp), style = Type.Title.copy(color = Ink.Ink2.copy(alpha = 0.7f)))
    }
}

@Composable
private fun SplitScene() {
    val tm = rememberTextMeasurer()
    var size by remember { mutableStateOf(Offset(1f, 1f)) }
    val balls = remember { mutableListOf<Ball>() }
    var t by remember { mutableFloatStateOf(0f) }
    var burst by remember { mutableFloatStateOf(-1f) }
    var burstAt by remember { mutableStateOf(Offset.Zero) }
    val frame = rememberTicker { dt ->
        if (size.x < 10f) return@rememberTicker
        t += dt
        if (balls.isEmpty()) balls += Ball(size.x / 2f, size.y * 0.3f, 120f, 0f, 110f, 4, 8)
        if (t > 1.8f) {
            t = 0f
            val big = balls.maxBy { it.r }
            if (big.r > 40f) {
                balls.remove(big)
                burst = 0f; burstAt = Offset(big.x, big.y)
                val r = big.r * 0.68f
                balls += Ball(big.x - r * 0.6f, big.y, -260f, -700f, r, big.color + 1, maxOf(1, big.n / 2))
                balls += Ball(big.x + r * 0.6f, big.y, 260f, -700f, r, big.color + 2, maxOf(1, big.n / 2))
            } else {
                balls.clear()
            }
        }
        balls.forEach { bounce(it, size.x, size.y, dt, 1300f) }
        if (burst >= 0f) { burst += dt * 2.2f; if (burst > 1f) burst = -1f }
    }
    Canvas(Modifier.fillMaxSize().padding(10.dp)) {
        size = Offset(this.size.width, this.size.height)
        frame.let { }
        balls.forEach { paperGloob(Offset(it.x, it.y), it.r, it.color, it.n.toString(), tm, it.squash) }
        if (burst >= 0f) paperBurst(burstAt, 80f, burst, Ink.Plum)
    }
}

@Composable
private fun CollectScene() {
    val tick = rememberTicker { }
    val t = tick / 1e9f
    Box(Modifier.fillMaxSize().padding(14.dp)) {
        RoverSprite("monster_wheels", "twin_spread", Modifier.align(Alignment.Center).size(260.dp, 190.dp).popIn(), 0.8f, wheelAngle = (t * 40f) % 360f)
        PIcon("garage", 70.dp, Modifier.align(Alignment.TopStart).popIn(150).graphicsLayer { translationY = sin(t * 2f) * 8f })
        PIcon("palette", 64.dp, Modifier.align(Alignment.TopEnd).popIn(300).graphicsLayer { translationY = sin(t * 2f + 1f) * 8f })
        PIcon("paw", 60.dp, Modifier.align(Alignment.BottomStart).popIn(450).graphicsLayer { translationY = sin(t * 2f + 2f) * 8f })
        PIcon("route", 64.dp, Modifier.align(Alignment.BottomEnd).popIn(600).graphicsLayer { translationY = sin(t * 2f + 3f) * 8f })
        Row(Modifier.align(Alignment.TopCenter).padding(top = 6.dp).popIn(700), verticalAlignment = Alignment.CenterVertically) {
            PIcon("coin", 40.dp)
            Spacer(Modifier.width(6.dp))
            OutlinedText("10,000 LEVELS", Type.Title, Ink.Cream, Ink.Ink, 2.5.dp)
        }
    }
}
