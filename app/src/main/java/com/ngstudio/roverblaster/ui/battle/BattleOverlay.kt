package com.ngstudio.roverblaster.ui.battle

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsIgnoringVisibility
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsIgnoringVisibility
import androidx.compose.foundation.layout.union
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.bridge.BattleLink
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.LocalFeedback
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperDialog
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.kit.popIn
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type
import kotlinx.coroutines.delay
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/** Live HUD values from Godot. */
class Hud {
    var progress by mutableFloatStateOf(0f)
    var hearts by mutableIntStateOf(3)
    var maxHearts by mutableIntStateOf(3)
    var coins by mutableIntStateOf(0)
    var fever by mutableFloatStateOf(0f)
    var feverOn by mutableStateOf(false)
    var superCharge by mutableFloatStateOf(0f)
    var superOn by mutableStateOf(false)
    var superVisible by mutableStateOf(false)
    var bossName by mutableStateOf("")
    var bossHp by mutableFloatStateOf(0f)
    var hint by mutableStateOf(false)
    var wave by mutableIntStateOf(0)
    var mode by mutableStateOf("level")
    var level by mutableIntStateOf(1)

    fun apply(o: JsonObject) {
        progress = o.f("progress")
        hearts = o.i("hearts", hearts)
        maxHearts = o.i("max_hearts", maxHearts)
        coins = o.i("coins", coins)
        fever = o.f("fever")
        feverOn = o.b("fever_on")
        superCharge = o.f("super")
        superOn = o.b("super_on")
        superVisible = o.b("super_visible")
        val boss = runCatching { o["boss"]?.jsonObject }.getOrNull()
        if (boss != null && boss.isNotEmpty()) {
            bossName = boss["name"]?.jsonPrimitive?.content ?: ""
            bossHp = boss.f("hp")
        } else {
            bossName = ""
        }
        hint = o.b("hint")
        wave = o.i("wave", wave)
        mode = o["mode"]?.jsonPrimitive?.content ?: mode
        level = o.i("level", level)
    }
}

fun JsonObject.f(k: String, d: Float = 0f) = this[k]?.jsonPrimitive?.doubleOrNull?.toFloat() ?: d
fun JsonObject.i(k: String, d: Int = 0) = this[k]?.jsonPrimitive?.doubleOrNull?.toInt() ?: this[k]?.jsonPrimitive?.intOrNull ?: d
fun JsonObject.b(k: String) = this[k]?.jsonPrimitive?.booleanOrNull ?: false
fun JsonObject.s(k: String, d: String = "") = this[k]?.jsonPrimitive?.content ?: d

/** What the overlay is showing on top of the HUD. */
sealed class Panel {
    data object None : Panel()
    data object Pause : Panel()
    data class Revive(val progress: Float, val gems: Int, val cost: Int, val ads: Boolean) : Panel()
    data class Intro(val name: String, val desc: String) : Panel()
    data class Result(val data: JsonObject) : Panel()
}

/** Settings shown in the pause panel (music, sound, vibration). */
class PauseSettings(var music: Float, var sfx: Float, var vibration: Int)

/**
 * Everything drawn over the Godot playground. Touches that hit no button fall through to Godot (steering).
 * [onLeave] = battle closed (HOME); [onNext] = start another level; [watchAd] = show a rewarded ad.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun BattleOverlay(
    hud: Hud,
    panel: Panel,
    setPanel: (Panel) -> Unit,
    banner: Pair<String, Color>?,
    hurtTick: Int,
    tutorial: String?,
    startTitle: Pair<String, String>?,
    upgradeTip: String?,
    settings: PauseSettings,
    onSettings: (PauseSettings) -> Unit,
    watchAd: (onDone: (Boolean) -> Unit) -> Unit,
    onNext: (Int) -> Unit,
    onRetry: () -> Unit,
    onLeave: () -> Unit,
) {
    val fb = LocalFeedback.current
    BackHandler(enabled = panel == Panel.None) { BattleLink.send("pause") }
    Box(Modifier.fillMaxSize()) {
        HurtFlash(hurtTick)
        Column(
            Modifier
                .fillMaxWidth()
                .windowInsetsPadding(WindowInsets.statusBarsIgnoringVisibility.union(WindowInsets.displayCutout).only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))
                .padding(horizontal = 12.dp, vertical = 6.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                PaperButton("", Styles.Dark, Modifier.width(48.dp), icon = "pause", height = 48.dp, fontSize = 18f, sound = "ui_tap") {
                    BattleLink.send("pause")
                }
                Spacer(Modifier.width(10.dp))
                Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                    val title = when (hud.mode) {
                        "daily" -> "DAILY CHALLENGE"
                        "endless" -> "WAVE ${hud.wave}"
                        "bossrush" -> "BOSS RUSH"
                        else -> "LEVEL ${Fmt.commas(hud.level)}"
                    }
                    OutlinedText(title, Type.Number.copy(fontSize = 14.sp), Ink.Cream, Ink.Ink, 2.dp)
                    ProgressStrip(hud.progress)
                }
                Spacer(Modifier.width(10.dp))
                Box(Modifier.height(44.dp).paper(Styles.Dark, 22.dp, 5.dp)) {
                    Row(Modifier.padding(start = 4.dp, end = 12.dp, bottom = 5.dp).height(39.dp), verticalAlignment = Alignment.CenterVertically) {
                        PIcon("coin", 30.dp)
                        Spacer(Modifier.width(4.dp))
                        BasicText(Fmt.short(hud.coins.toLong()), style = Type.Number.copy(color = Ink.Cream, fontSize = 16.sp))
                    }
                }
            }
            Spacer(Modifier.height(6.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                for (i in 0 until hud.maxHearts) {
                    PIcon("heart", 26.dp, Modifier.graphicsLayer { alpha = if (i < hud.hearts) 1f else 0.3f })
                }
                Spacer(Modifier.weight(1f))
                FeverMeter(hud.fever, hud.feverOn)
            }
            if (hud.bossName.isNotEmpty()) {
                Spacer(Modifier.height(8.dp))
                BossBar(hud.bossName, hud.bossHp)
            }
        }
        Column(
            Modifier
                .align(Alignment.BottomCenter)
                .fillMaxWidth()
                .windowInsetsPadding(WindowInsets.navigationBarsIgnoringVisibility)
                .padding(bottom = 110.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            if (hud.hint && panel == Panel.None) HoldHint()
        }
        if (hud.superVisible) {
            // Small, in the ground strip below the rover and inside the gesture-safe bottom band, inset from the
            // edge so a press never starts Android's back swipe.
            SuperButton(
                hud.superCharge, hud.superOn, enabled = panel == Panel.None,
                modifier = Modifier
                    .align(Alignment.BottomEnd)
                    .windowInsetsPadding(WindowInsets.navigationBarsIgnoringVisibility)
                    .padding(end = 26.dp, bottom = 26.dp),
            )
        }
        if (tutorial != null && panel == Panel.None) TutorialHand(tutorial)
        startTitle?.let { (t, sub) -> key(t, sub) { StartTitle(t, sub) } }
        banner?.let { (t, c) -> key(t, c) { Banner(t, c) } }

        when (val p = panel) {
            Panel.None -> {}
            Panel.Pause -> PausePanel(settings, onSettings, onResume = { setPanel(Panel.None); BattleLink.send("resume") },
                onRestart = { setPanel(Panel.None); BattleLink.send("restart") }, onHome = { setPanel(Panel.None); onLeave() })
            is Panel.Revive -> RevivePanel(p, watchAd, onRevive = { cost -> setPanel(Panel.None); BattleLink.send("revive", buildJsonObject { put("cost_gems", JsonPrimitive(cost)) }) },
                onDecline = { setPanel(Panel.None); BattleLink.send("decline_revive") })
            is Panel.Intro -> PaperDialog("NEW!", Styles.Blue, onDismiss = { setPanel(Panel.None); BattleLink.send("resume") }) {
                PIcon("zippy_wow", 140.dp, prefix = "pz_")
                OutlinedText(p.name, Type.Display.copy(fontSize = 26.sp), Ink.Mustard, Ink.Ink, 2.5.dp)
                BasicText(p.desc, style = Type.Body.copy(color = Ink.Ink, textAlign = TextAlign.Center, fontSize = 15.sp))
                PaperButton("GOT IT!", Styles.Gold, Modifier.fillMaxWidth(0.7f), height = 58.dp) {
                    setPanel(Panel.None)
                    BattleLink.send("resume")
                }
            }
            is Panel.Result -> ResultPanel(p.data, upgradeTip, onNext, onRetry, onLeave)
        }
    }
}

@Composable
private fun ProgressStrip(v: Float) {
    val p by animateFloatAsState(v.coerceIn(0f, 1f), tween(300), label = "prog")
    Box(Modifier.fillMaxWidth().height(20.dp).paper(Styles.Cream, 10.dp, 4.dp)) {
        Box(
            Modifier
                .padding(start = 3.dp, top = 3.dp, end = 3.dp, bottom = 7.dp)
                .fillMaxWidth(p.coerceAtLeast(0.04f))
                .height(10.dp)
                .clip(RoundedCornerShape(5.dp))
                .background(Ink.Coral),
        )
    }
}

@Composable
private fun FeverMeter(v: Float, on: Boolean) {
    val t = rememberInfiniteTransition(label = "fever")
    val pulse by t.animateFloat(0.85f, 1f, infiniteRepeatable(tween(300), RepeatMode.Reverse), label = "p")
    Row(verticalAlignment = Alignment.CenterVertically) {
        PIcon("lightning", 24.dp)
        Box(Modifier.width(96.dp).height(16.dp).paper(Styles.Dark, 8.dp, 3.dp)) {
            Box(
                Modifier
                    .padding(start = 2.dp, top = 2.dp, end = 2.dp, bottom = 5.dp)
                    .fillMaxWidth(v.coerceIn(0.03f, 1f))
                    .height(9.dp)
                    .clip(RoundedCornerShape(5.dp))
                    .background(if (on) Ink.Mustard.copy(alpha = pulse) else Ink.Rose),
            )
        }
    }
}

@Composable
private fun BossBar(name: String, hp: Float) {
    val p by animateFloatAsState(hp.coerceIn(0f, 1f), tween(250), label = "boss")
    Column(Modifier.fillMaxWidth().padding(horizontal = 20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        OutlinedText(name.uppercase(), Type.Number.copy(fontSize = 15.sp), Ink.Cream, Ink.Ink, 2.dp)
        Box(Modifier.fillMaxWidth().height(22.dp).paper(Styles.Dark, 11.dp, 4.dp)) {
            Box(
                Modifier
                    .padding(start = 3.dp, top = 3.dp, end = 3.dp, bottom = 7.dp)
                    .fillMaxWidth(p.coerceAtLeast(0.02f))
                    .height(12.dp)
                    .clip(RoundedCornerShape(6.dp))
                    .background(Ink.Poppy),
            )
        }
    }
}

/**
 * Super (power) button: 52 dp, charge ring + bolt, a ping ring when ready. It takes no touches itself; presses are
 * detected on touch-down by [SuperTouch] (see there), so the finger that presses it keeps steering the rover.
 */
@Composable
private fun SuperButton(charge: Float, on: Boolean, enabled: Boolean, modifier: Modifier) {
    val ready = charge >= 0.999f && !on
    val fb = LocalFeedback.current
    val density = LocalDensity.current
    SideEffect { SuperTouch.armed = ready && enabled }
    DisposableEffect(Unit) {
        SuperTouch.onFire = {
            fb.haptic("select")
            BattleLink.send("super")
        }
        SuperTouch.onButtonTouch = { BattleLink.send("button_touch") }
        onDispose { SuperTouch.clear() }
    }
    val presses by SuperTouch.presses
    val bump = remember { Animatable(1f) }
    LaunchedEffect(presses) {
        if (presses > 0) {
            bump.snapTo(0.78f)
            bump.animateTo(1f, spring(dampingRatio = 0.4f, stiffness = 600f))
        }
    }
    val t = rememberInfiniteTransition(label = "super")
    val ping by t.animateFloat(0f, 1f, infiniteRepeatable(tween(1000, easing = FastOutSlowInEasing), RepeatMode.Restart), label = "ping")
    val glow by t.animateFloat(0.94f, 1.06f, infiniteRepeatable(tween(450), RepeatMode.Reverse), label = "g")
    Box(
        modifier
            .size(56.dp)
            .onGloballyPositioned { c ->
                val b = c.boundsInWindow()
                // generous 76 dp hit circle around a 52 dp button
                SuperTouch.place(b.center.x, b.center.y, with(density) { 38.dp.toPx() })
            },
        contentAlignment = Alignment.Center,
    ) {
        if (ready) {
            Canvas(Modifier.size(56.dp)) {
                val r = size.minDimension / 2f * (0.95f + ping * 0.6f)
                drawCircle(Ink.Mustard.copy(alpha = (1f - ping) * 0.8f), r, style = Stroke(3.dp.toPx()))
            }
        }
        Box(
            Modifier
                .size(52.dp)
                .graphicsLayer { val k = bump.value * (if (ready) glow else 1f); scaleX = k; scaleY = k; alpha = if (on) 0.6f else 1f }
                .paper(if (ready) Styles.Gold else Styles.Dark, 26.dp, 5.dp),
            contentAlignment = Alignment.Center,
        ) {
            Canvas(Modifier.size(44.dp).padding(bottom = 5.dp)) {
                drawArc(Ink.Cream.copy(alpha = 0.25f), -90f, 360f, false, style = Stroke(4.dp.toPx()))
                drawArc(Ink.Mustard, -90f, 360f * charge.coerceIn(0f, 1f), false, style = Stroke(4.dp.toPx(), cap = StrokeCap.Round))
            }
            PIcon("lightning", 24.dp, Modifier.padding(bottom = 5.dp))
        }
    }
}

@Composable
private fun HoldHint() {
    val t = rememberInfiniteTransition(label = "hint")
    val s by t.animateFloat(1f, 1.07f, infiniteRepeatable(tween(500, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "s")
    OutlinedText("HOLD TO BLAST", Type.Display.copy(fontSize = 26.sp), Ink.Cream, Ink.Ink, 3.dp, Modifier.graphicsLayer { scaleX = s; scaleY = s })
}

@Composable
private fun HurtFlash(tick: Int) {
    val a = remember { Animatable(0f) }
    LaunchedEffect(tick) {
        if (tick > 0) {
            a.snapTo(0.38f)
            a.animateTo(0f, tween(450))
        }
    }
    if (a.value > 0.01f) Box(Modifier.fillMaxSize().background(Brush.radialGradient(listOf(Color.Transparent, Ink.Poppy.copy(alpha = a.value)), radius = 1400f)))
}

@Composable
private fun StartTitle(title: String, sub: String) {
    val a = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        a.animateTo(1f, spring(dampingRatio = 0.5f, stiffness = 400f))
        delay(1300)
        a.animateTo(0f, tween(300))
    }
    Box(Modifier.fillMaxSize().padding(top = 220.dp), contentAlignment = Alignment.TopCenter) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.graphicsLayer { scaleX = 0.6f + 0.4f * a.value; scaleY = 0.6f + 0.4f * a.value; alpha = a.value.coerceIn(0f, 1f) }) {
            OutlinedText(title, Type.Hero.copy(fontSize = 44.sp), Ink.Cream, Ink.Ink, 4.dp)
            if (sub.isNotEmpty()) OutlinedText(sub, Type.Title.copy(fontSize = 24.sp), Ink.Mustard, Ink.Ink, 3.dp)
        }
    }
}

@Composable
private fun Banner(text: String, color: Color) {
    val a = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        a.animateTo(1f, spring(dampingRatio = 0.5f, stiffness = 500f))
        delay(800)
        a.animateTo(0f, tween(300))
    }
    Box(Modifier.fillMaxSize().padding(top = 260.dp), contentAlignment = Alignment.TopCenter) {
        OutlinedText(text, Type.Hero.copy(fontSize = 40.sp), color, Ink.Ink, 4.dp,
            Modifier.graphicsLayer { scaleX = 0.4f + 0.6f * a.value; scaleY = 0.4f + 0.6f * a.value; alpha = a.value.coerceIn(0f, 1f) })
    }
}

@Composable
private fun TutorialHand(kind: String) {
    val t = rememberInfiniteTransition(label = "tut")
    val x by t.animateFloat(-1f, 1f, infiniteRepeatable(tween(1100, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "x")
    Box(Modifier.fillMaxSize().padding(bottom = 170.dp), contentAlignment = Alignment.BottomCenter) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            OutlinedText(if (kind == "move") "DRAG TO MOVE" else "HOLD TO BLAST", Type.Title, Ink.Cream, Ink.Ink, 2.5.dp)
            Spacer(Modifier.height(8.dp))
            Box(Modifier.offset(x = (x * 70).dp).size(54.dp).clip(CircleShape).background(Ink.Cream.copy(alpha = 0.85f)), contentAlignment = Alignment.Center) {
                Box(Modifier.size(26.dp).clip(CircleShape).background(Ink.Coral))
            }
        }
    }
}

@Composable
private fun PausePanel(s: PauseSettings, onSettings: (PauseSettings) -> Unit, onResume: () -> Unit, onRestart: () -> Unit, onHome: () -> Unit) {
    var music by remember { mutableFloatStateOf(s.music) }
    var sfx by remember { mutableFloatStateOf(s.sfx) }
    var vib by remember { mutableIntStateOf(s.vibration) }
    PaperDialog("PAUSED", Styles.Purple, onDismiss = onResume) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            PaperButton("", if (music > 0f) Styles.Blue else Styles.Grey, Modifier.width(64.dp), icon = "music", height = 58.dp) {
                music = if (music > 0f) 0f else 0.8f; onSettings(PauseSettings(music, sfx, vib))
            }
            PaperButton("", if (sfx > 0f) Styles.Blue else Styles.Grey, Modifier.width(64.dp), icon = "sound", height = 58.dp) {
                sfx = if (sfx > 0f) 0f else 0.9f; onSettings(PauseSettings(music, sfx, vib))
            }
            PaperButton("", if (vib > 0) Styles.Blue else Styles.Grey, Modifier.width(64.dp), icon = "vibration", height = 58.dp) {
                vib = if (vib > 0) 0 else 1; onSettings(PauseSettings(music, sfx, vib))
            }
        }
        PaperButton("RESUME", Styles.Gold, Modifier.fillMaxWidth(0.8f), icon = "play", height = 64.dp, fontSize = 24f, onClick = onResume)
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            PaperButton("RESTART", Styles.Blue, Modifier.width(132.dp), height = 52.dp, fontSize = 17f, onClick = onRestart)
            PaperButton("HOME", Styles.Purple, Modifier.width(132.dp), height = 52.dp, fontSize = 17f, sound = "ui_back", onClick = onHome)
        }
    }
}

@Composable
private fun RevivePanel(p: Panel.Revive, watchAd: (onDone: (Boolean) -> Unit) -> Unit, onRevive: (Int) -> Unit, onDecline: () -> Unit) {
    PaperDialog("REVIVE?", Styles.Coral, onDismiss = onDecline) {
        val t = rememberInfiniteTransition(label = "heart")
        val s by t.animateFloat(0.92f, 1.08f, infiniteRepeatable(tween(400), RepeatMode.Reverse), label = "s")
        PIcon("heart", 96.dp, Modifier.graphicsLayer { scaleX = s; scaleY = s })
        BasicText("Keep your progress: ${(p.progress * 100).toInt()}% cleared!", style = Type.BodyStrong.copy(color = Ink.Ink, textAlign = TextAlign.Center, fontSize = 16.sp))
        if (p.gems >= p.cost) {
            PaperButton("REVIVE", Styles.Coral, Modifier.fillMaxWidth(0.8f), icon = "heart", sub = "${p.cost} gems", height = 70.dp) { onRevive(p.cost) }
        }
        if (p.ads) {
            PaperButton("WATCH AD", Styles.Green, Modifier.fillMaxWidth(0.8f), icon = "play", height = 62.dp) {
                watchAd { ok -> if (ok) onRevive(0) }
            }
        }
        PaperButton("NO THANKS", Styles.Grey, Modifier.fillMaxWidth(0.6f), height = 50.dp, fontSize = 16f, sound = "ui_back", onClick = onDecline)
    }
}

@Composable
private fun ResultPanel(r: JsonObject, upgradeTip: String?, onNext: (Int) -> Unit, onRetry: () -> Unit, onLeave: () -> Unit) {
    BackHandler { onLeave() }
    val won = r.b("won")
    val mode = r.s("mode", "level")
    val fb = LocalFeedback.current
    if (won) {
        PaperDialog(if (mode == "level") "LEVEL COMPLETE!" else "WELL DONE!", Styles.Gold, onDismiss = null) {
            PIcon("zippy_cheer", 120.dp, Modifier.popIn(), prefix = "pz_")
            if (mode == "level") {
                val mask = r.i("stars")
                Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.Bottom) {
                    listOf("CLEAR" to 1, "FLAWLESS" to 2, "SPEEDY" to 4).forEachIndexed { i, (label, bit) ->
                        Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.popIn(250 + i * 220)) {
                            PIcon("star", if (i == 1) 62.dp else 52.dp, Modifier.graphicsLayer { alpha = if (mask and bit != 0) 1f else 0.25f })
                            BasicText(label, style = Type.Label.copy(color = Ink.Ink2, fontSize = 10.sp))
                        }
                    }
                }
                LaunchedEffect(Unit) {
                    for (i in 0 until 3) {
                        delay(250L + i * 220L)
                        if (mask and (1 shl i) != 0) fb.sound("star_${i + 1}")
                    }
                }
            }
            ResultRewards(r)
            if (mode == "level") {
                val next = r.i("next_level", r.i("level") + 1)
                PaperButton("NEXT", Styles.Gold, Modifier.fillMaxWidth(0.8f), icon = "play", height = 64.dp, fontSize = 24f) { onNext(next) }
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    PaperButton("REPLAY", Styles.Blue, Modifier.width(132.dp), height = 52.dp, fontSize = 17f, onClick = onRetry)
                    PaperButton("HOME", Styles.Purple, Modifier.width(132.dp), height = 52.dp, fontSize = 17f, sound = "ui_back", onClick = onLeave)
                }
            } else {
                PaperButton("HOME", Styles.Gold, Modifier.fillMaxWidth(0.7f), height = 60.dp, sound = "ui_back", onClick = onLeave)
            }
        }
    } else {
        PaperDialog(if (mode == "endless") "STORM OVER" else "SO CLOSE!", Styles.Coral, onDismiss = null) {
            PIcon("zippy_sad", 110.dp, prefix = "pz_")
            val pct = (r.f("progress") * 100).toInt()
            if (mode == "level") BasicText("You cleared $pct% of the level", style = Type.BodyStrong.copy(color = Ink.Ink, textAlign = TextAlign.Center))
            if (mode == "endless") BasicText("You reached wave ${r.i("wave")}" + if (r.b("best")) " · NEW BEST!" else "", style = Type.BodyStrong.copy(color = Ink.Ink, textAlign = TextAlign.Center))
            ResultRewards(r)
            if (upgradeTip != null) BasicText(upgradeTip, style = Type.Body.copy(color = Ink.Ink2, textAlign = TextAlign.Center))
            PaperButton(if (mode == "level") "RETRY" else "PLAY AGAIN", Styles.Gold, Modifier.fillMaxWidth(0.8f), icon = "play", height = 62.dp, fontSize = 22f, onClick = onRetry)
            PaperButton("HOME", Styles.Purple, Modifier.fillMaxWidth(0.55f), height = 52.dp, fontSize = 17f, sound = "ui_back", onClick = onLeave)
        }
    }
}

@Composable
private fun ResultRewards(r: JsonObject) {
    val coins = r.i("coins")
    val gems = r.i("gems")
    val anim = remember { Animatable(0f) }
    val fb = LocalFeedback.current
    LaunchedEffect(coins) {
        delay(500)
        if (coins > 0) fb.sound("countup")
        anim.animateTo(coins.toFloat(), tween(900))
    }
    Row(horizontalArrangement = Arrangement.spacedBy(16.dp), verticalAlignment = Alignment.CenterVertically) {
        if (coins > 0) Row(verticalAlignment = Alignment.CenterVertically) {
            PIcon("coin", 34.dp)
            OutlinedText("+" + Fmt.commas(anim.value.toInt()), Type.Display.copy(fontSize = 26.sp), Ink.Mustard, Ink.Ink, 2.5.dp)
        }
        if (gems > 0) Row(verticalAlignment = Alignment.CenterVertically) {
            PIcon("gem", 30.dp)
            OutlinedText("+$gems", Type.Display.copy(fontSize = 26.sp), Ink.Rose, Ink.Ink, 2.5.dp)
        }
    }
}
