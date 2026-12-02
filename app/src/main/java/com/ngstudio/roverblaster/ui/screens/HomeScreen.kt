package com.ngstudio.roverblaster.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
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
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.ui.kit.Badge
import com.ngstudio.roverblaster.ui.kit.CurrencyPill
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.LocalFeedback
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperBackdrop
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperCard
import com.ngstudio.roverblaster.ui.kit.RoverSprite
import com.ngstudio.roverblaster.ui.kit.breathe
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.kit.paperGloob
import com.ngstudio.roverblaster.ui.kit.popIn
import com.ngstudio.roverblaster.ui.kit.rememberPress
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.PaperStyle
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type
import kotlin.math.sin

/** What the Home screen needs from the data layer (implemented by the app's data adapter). */
interface HomeData {
    val coins: Long
    val gems: Long
    val avatar: Int
    val playerLevel: Int
    val xpFrac: Float
    val currentLevel: Int
    val rover: String
    val cannon: String
    val side: String get() = ""
    fun isDone(level: Int): Boolean
    fun isOpen(level: Int): Boolean
    fun stars(level: Int): Int
    fun planetName(level: Int): String
    fun todName(level: Int): String
    fun isBoss(level: Int): Boolean
    fun bossName(level: Int): String
    val modesHint: String
    val modesBadge: Boolean
    val upgradeTitle: String
    val upgradeCost: Long
    val upgradeAffordable: Boolean
    val rewardsHint: String
    val rewardsBadge: Boolean
    fun badge(tab: String): Int
}

val TABS = listOf("shop" to ("SHOP" to "shop"), "garage" to ("GARAGE" to "garage"), "play" to ("PLAY" to "play"),
    "route" to ("ROUTE" to "route"), "quests" to ("QUESTS" to "quests"))

/**
 * Home: top bar, the current tab's content and the paper dock. [tabContent] renders non-Play tabs.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun HomeScreen(
    d: HomeData,
    tab: String,
    onTab: (String) -> Unit,
    onSettings: () -> Unit,
    onProfile: () -> Unit,
    onPlay: () -> Unit,
    onModes: () -> Unit,
    onUpgrade: () -> Unit,
    onRewards: () -> Unit,
    onExit: () -> Unit = {},
    tabContent: @Composable BoxScope.(String) -> Unit,
) {
    BackHandler { onExit() }
    Box(Modifier.fillMaxSize()) {
        PaperBackdrop()
        Column(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.statusBarsIgnoringVisibility.union(WindowInsets.displayCutout).only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))) {
            TopBar(d, onSettings, onProfile)
            Box(Modifier.weight(1f).fillMaxWidth()) {
                AnimatedContent(tab, transitionSpec = { fadeIn().togetherWith(fadeOut()) }, label = "tab") { t ->
                    Box(Modifier.fillMaxSize()) {
                        if (t == "play") PlayTab(d, onPlay, onModes, onUpgrade, onRewards) else tabContent(t)
                    }
                }
            }
            Dock(tab, d, onTab)
        }
    }
}

@Composable
private fun TopBar(d: HomeData, onSettings: () -> Unit, onProfile: () -> Unit) {
    Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(
            Modifier.size(50.dp).clickable(remember { MutableInteractionSource() }, null) { onProfile() }.paper(Styles.Gold, 16.dp, 5.dp),
            contentAlignment = Alignment.Center,
        ) {
            Box(Modifier.padding(bottom = 5.dp).size(40.dp).clip(CircleShape).background(Ink.Cream), contentAlignment = Alignment.Center) {
                PIcon("avatar_${d.avatar}", 36.dp, prefix = "pa_")
                Canvas(Modifier.size(40.dp)) {
                    drawArc(Ink.Coral, -90f, 360f * d.xpFrac.coerceIn(0f, 1f), false, style = Stroke(3.dp.toPx()))
                }
            }
            Box(Modifier.align(Alignment.BottomEnd).offset(6.dp, 4.dp).size(22.dp).clip(CircleShape).background(Ink.Coral), contentAlignment = Alignment.Center) {
                BasicText("${d.playerLevel}", style = Type.Small.copy(color = Ink.Cream, fontSize = 11.sp))
            }
        }
        Spacer(Modifier.width(10.dp))
        CurrencyPill(d.coins, "coin", Modifier.weight(1f))
        Spacer(Modifier.width(8.dp))
        CurrencyPill(d.gems, "gem", Modifier.weight(0.7f))
        Spacer(Modifier.width(8.dp))
        PaperButton("", Styles.Cream, Modifier.width(50.dp), icon = "gear", height = 48.dp, onClick = onSettings)
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun Dock(tab: String, d: HomeData, onTab: (String) -> Unit) {
    val th = LocalMenuTheme.current
    val fb = LocalFeedback.current
    Box(
        Modifier.fillMaxWidth().windowInsetsPadding(WindowInsets.navigationBarsIgnoringVisibility).padding(horizontal = 10.dp, vertical = 6.dp)
            .height(82.dp).paper(th.card, 24.dp, 7.dp),
    ) {
        Row(Modifier.fillMaxSize().padding(bottom = 7.dp), horizontalArrangement = Arrangement.SpaceAround, verticalAlignment = Alignment.CenterVertically) {
            for ((id, pair) in TABS) {
                val (label, icon) = pair
                val on = id == tab
                val (src, press) = rememberPress()
                Box(Modifier.width(64.dp).clickable(src, null) { if (!on) { fb.sound("ui_tab"); fb.haptic("tap"); onTab(id) } }) {
                    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                        Box(
                            Modifier.offset(y = if (on) (-10).dp else 0.dp).size(if (on) 56.dp else 46.dp)
                                .then(if (on) Modifier.paper(if (id == "play") Styles.Coral else Styles.Blue, 16.dp, 5.dp, press) else Modifier),
                            contentAlignment = Alignment.Center,
                        ) { PIcon(icon, if (on) 40.dp else 38.dp, Modifier.padding(bottom = if (on) 5.dp else 0.dp)) }
                        BasicText(label, Modifier.offset(y = if (on) (-6).dp else 0.dp), style = Type.Label.copy(color = if (on) th.ink else th.ink2, fontSize = 10.sp, letterSpacing = 0.6.sp))
                    }
                    val n = d.badge(id)
                    if (n > 0) Badge(if (n > 9) "9+" else "$n", Modifier.align(Alignment.TopEnd).offset((-2).dp, (-6).dp))
                }
            }
        }
    }
}

@Composable
private fun PlayTab(d: HomeData, onPlay: () -> Unit, onModes: () -> Unit, onUpgrade: () -> Unit, onRewards: () -> Unit) {
    val th = LocalMenuTheme.current
    val lvl = d.currentLevel
    Column(Modifier.fillMaxSize().padding(horizontal = 14.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Spacer(Modifier.height(4.dp))
        PaperCard(Modifier.widthIn(max = 420.dp).fillMaxWidth(0.86f).popIn()) {
            Column(Modifier.fillMaxWidth().padding(vertical = 10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                val boss = d.isBoss(lvl)
                BasicText("LEVEL ${Fmt.commas(lvl)}  ·  ${if (boss) "BOSS" else d.todName(lvl).uppercase()}", style = Type.Label.copy(color = Ink.Coral, fontSize = 12.sp))
                BasicText(if (boss) d.bossName(lvl) else d.planetName(lvl), style = Type.Display.copy(color = th.card.text, fontSize = 30.sp, textAlign = TextAlign.Center))
            }
        }
        Spacer(Modifier.height(10.dp))
        LevelPath(d, Modifier.widthIn(max = 560.dp).fillMaxWidth().popIn(100))
        Box(Modifier.weight(1f).fillMaxWidth()) { Hero(d) }
        PaperButton("PLAY", Styles.Coral, Modifier.widthIn(max = 420.dp).fillMaxWidth(0.86f).breathe(), icon = "play", sub = "LEVEL ${Fmt.commas(lvl)}",
            height = 84.dp, fontSize = 34f, onClick = onPlay)
        Spacer(Modifier.height(12.dp))
        Row(Modifier.widthIn(max = 560.dp).fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Tile("MODES", "target", Styles.Blue, d.modesHint, if (d.modesBadge) "!" else null, Modifier.weight(1f), onModes)
            Tile(d.upgradeTitle, "lightning", if (d.upgradeAffordable) Styles.Gold else Styles.Grey, Fmt.short(d.upgradeCost) + " coins", null, Modifier.weight(1f), onUpgrade, "upgrade")
            Tile("REWARDS", "gift", Styles.Purple, d.rewardsHint, if (d.rewardsBadge) "!" else null, Modifier.weight(1f), onRewards)
        }
        Spacer(Modifier.height(6.dp))
    }
}

@Composable
private fun Tile(title: String, icon: String, style: PaperStyle, hint: String, badge: String?, modifier: Modifier, onClick: () -> Unit, sound: String = "ui_tap") {
    val (src, press) = rememberPress()
    val fb = LocalFeedback.current
    Box(modifier.popIn(200).height(86.dp)) {
        Column(
            Modifier.fillMaxSize()
                .clickable(src, null) { fb.sound(sound); fb.haptic("tap"); onClick() }
                .paper(style, 20.dp, 6.dp, press)
                .padding(start = 4.dp, end = 4.dp, top = 5.dp, bottom = 9.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center,
        ) {
            PIcon(icon, 28.dp)
            OutlinedText(title, Type.Button.copy(fontSize = 13.sp), style.text, style.outline, if (style.text == Ink.Ink) 0.dp else 2.dp)
            OutlinedText(hint, Type.Number.copy(fontSize = 10.sp), style.text, style.outline, if (style.text == Ink.Ink) 0.dp else 1.5.dp)
        }
        if (badge != null) Badge(badge, Modifier.align(Alignment.TopEnd).offset(4.dp, (-6).dp))
    }
}

/** This row of 10 levels as paper chips: done (green, check), current (coral, bobbing), upcoming (cream), boss (mustard, crown). */
@Composable
private fun LevelPath(d: HomeData, modifier: Modifier) {
    val th = LocalMenuTheme.current
    val first = ((d.currentLevel - 1) / 10) * 10 + 1
    val t = remember { androidx.compose.runtime.mutableLongStateOf(0L) }
    LaunchedEffect(Unit) { while (true) withFrameNanos { t.longValue = it } }
    PaperCard(modifier) {
        Column(Modifier.fillMaxWidth().padding(horizontal = 10.dp, vertical = 8.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                for (i in 0 until 10) {
                    val l = first + i
                    val boss = i == 9
                    val done = d.isDone(l)
                    val cur = l == d.currentLevel
                    val st = when {
                        cur -> Styles.Coral
                        done -> Styles.Green
                        boss -> Styles.Gold
                        else -> th.card.copy(face = Ink.Paper)
                    }
                    val sz: Dp = if (cur) 34.dp else if (boss) 30.dp else 24.dp
                    Box(
                        Modifier
                            .graphicsLayer { if (cur) translationY = (sin(t.longValue / 1e9 * 3.0) * 3.0 * density).toFloat() }
                            .size(sz, sz + 4.dp).paper(st, 9.dp, 4.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Box(Modifier.padding(bottom = 4.dp), contentAlignment = Alignment.Center) {
                            when {
                                boss && !cur -> PIcon("crown", sz * 0.8f)
                                done && !cur -> PIcon("check", sz * 0.7f)
                                else -> OutlinedText("$l", Type.Number.copy(fontSize = if (cur) 15.sp else if (l >= 1000) 8.sp else 11.sp),
                                    if (cur) Ink.Cream else th.ink, Ink.CoralDark, if (cur) 1.5.dp else 0.dp)
                            }
                        }
                    }
                }
            }
            BasicText("BOSS AT LEVEL ${Fmt.commas(first + 9)}", Modifier.padding(top = 4.dp), style = Type.Label.copy(color = th.ink2, fontSize = 10.sp))
        }
    }
}

/** Hero scene: the equipped rover parked on the hills with paper Gloobs floating around it. */
@Composable
private fun Hero(d: HomeData) {
    val tm = rememberTextMeasurer()
    val t = remember { androidx.compose.runtime.mutableLongStateOf(0L) }
    LaunchedEffect(Unit) { while (true) withFrameNanos { t.longValue = it } }
    Box(Modifier.fillMaxSize()) {
        Canvas(Modifier.fillMaxSize()) {
            val s = t.longValue / 1e9f
            val w = size.width
            val h = size.height
            val r = minOf(w, h) * 0.085f
            listOf(Triple(0.16f, 0.30f, 0), Triple(0.84f, 0.22f, 1), Triple(0.78f, 0.62f, 3), Triple(0.22f, 0.66f, 4)).forEachIndexed { i, (fx, fy, c) ->
                val y = h * fy + sin(s * 1.3f + i) * h * 0.03f
                paperGloob(Offset(w * fx, y), r * (if (i == 0) 1.25f else 0.95f), c, listOf("64", "12", "7", "25")[i], tm,
                    look = Offset(if (fx < 0.5f) 1f else -1f, 0.5f), blink = ((s + i * 0.7f) % 3.2f) < 0.12f)
            }
        }
        RoverSprite(d.rover, d.cannon, Modifier.align(Alignment.BottomCenter).fillMaxWidth(0.72f).height(170.dp), 0.52f, side = d.side)
    }
}

@Suppress("unused")
private val DIM = Color(0x22000000)

@Suppress("unused")
private val R12 = RoundedCornerShape(12.dp)
