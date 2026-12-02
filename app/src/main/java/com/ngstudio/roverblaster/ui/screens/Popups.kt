package com.ngstudio.roverblaster.ui.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsIgnoringVisibility
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.data.Texts
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.LocalFeedback
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperDialog
import com.ngstudio.roverblaster.ui.kit.breathe
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.kit.popIn
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type
import kotlinx.coroutines.delay

@Composable
fun InfoPopup(title: String, text: String, icon: String, onClose: () -> Unit) {
    val th = LocalMenuTheme.current
    PaperDialog(title, Styles.Blue, onDismiss = onClose) {
        PIcon(icon, 90.dp, Modifier.popIn())
        BasicText(text, style = Type.Body.copy(color = th.card.text, textAlign = TextAlign.Center, fontSize = 15.sp))
        PaperButton("OK", Styles.Gold, Modifier.fillMaxWidth(0.6f), height = 56.dp, onClick = onClose)
    }
}

@Composable
fun ConfirmPopup(title: String, text: String, yes: String, onYes: () -> Unit, onClose: () -> Unit) {
    val th = LocalMenuTheme.current
    PaperDialog(title, Styles.Red, onDismiss = onClose) {
        BasicText(text, style = Type.Body.copy(color = th.card.text, textAlign = TextAlign.Center, fontSize = 15.sp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            PaperButton("CANCEL", Styles.Grey, Modifier.width(130.dp), height = 52.dp, sound = "ui_back", onClick = onClose)
            PaperButton(yes, Styles.Red, Modifier.width(130.dp), height = 52.dp, onClick = onYes)
        }
    }
}

/** Exit confirmation shown on the Home screen when pressing Back. */
@Composable
fun ExitPopup(onExit: () -> Unit, onClose: () -> Unit) {
    val th = LocalMenuTheme.current
    PaperDialog(Texts.EXIT_TITLE, Styles.Red, onDismiss = onClose) {
        PIcon("zippy_sad", 96.dp, Modifier.popIn(), prefix = "pz_")
        BasicText(Texts.EXIT_TEXT, style = Type.BodyStrong.copy(color = th.card.text, textAlign = TextAlign.Center))
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            PaperButton(Texts.EXIT_STAY, Styles.Green, Modifier.weight(1f), height = 54.dp, sound = "ui_back", onClick = onClose)
            PaperButton(Texts.EXIT_YES, Styles.Red, Modifier.weight(1f), height = 54.dp, sound = "ui_close", onClick = onExit)
        }
    }
}

/** A locked level: debug builds offer the watch-ad unlock; release builds point to the next open level. */
@Composable
fun LockedLevelPopup(level: Int, firstOpen: Int, adsAvailable: Boolean, onWatchAd: () -> Unit, onPlayOpen: () -> Unit, onClose: () -> Unit) {
    val th = LocalMenuTheme.current
    PaperDialog("LEVEL ${Fmt.commas(level)}", Styles.Purple, onDismiss = onClose) {
        PIcon("lock", 90.dp, Modifier.popIn())
        if (adsAvailable) {
            BasicText("Watch a short ad to unlock this level right now.", style = Type.BodyStrong.copy(color = th.card.text, textAlign = TextAlign.Center))
            PaperButton("WATCH AD", Styles.Green, Modifier.fillMaxWidth(0.8f).breathe(), icon = "play", height = 64.dp, fontSize = 22f, onClick = onWatchAd)
        } else {
            BasicText("Finish Level ${Fmt.commas(firstOpen)} first to keep travelling the Star Route.", style = Type.BodyStrong.copy(color = th.card.text, textAlign = TextAlign.Center))
            PaperButton("PLAY LEVEL ${Fmt.commas(firstOpen)}", Styles.Gold, Modifier.fillMaxWidth(0.85f), icon = "play", height = 64.dp, fontSize = 20f, onClick = onPlayOpen)
        }
        PaperButton("CLOSE", Styles.Grey, Modifier.fillMaxWidth(0.5f), height = 50.dp, sound = "ui_back", onClick = onClose)
    }
}

@Composable
fun NotEnoughPopup(currency: String, onShop: () -> Unit, onClose: () -> Unit) {
    val th = LocalMenuTheme.current
    PaperDialog(if (currency == "gems") "NOT ENOUGH GEMS" else "NOT ENOUGH COINS", Styles.Red, onDismiss = onClose) {
        PIcon(if (currency == "gems") "gem" else "coin", 84.dp, Modifier.popIn())
        BasicText(
            if (currency == "gems") "Earn gems from bosses, daily gifts, missions and achievements."
            else "Win levels, open chests and claim missions to earn more coins.",
            style = Type.Body.copy(color = th.card.text, textAlign = TextAlign.Center, fontSize = 15.sp),
        )
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            PaperButton("SHOP", Styles.Gold, Modifier.width(130.dp), icon = "shop", height = 52.dp, onClick = onShop)
            PaperButton("OK", Styles.Grey, Modifier.width(130.dp), height = 52.dp, sound = "ui_back", onClick = onClose)
        }
    }
}

/** Reward reveal: chest/gift icon pops, then coins and gems count up. */
@Composable
fun RewardPopup(title: String, icon: String, coins: Long, gems: Long, extra: String?, onClose: () -> Unit) {
    val fb = LocalFeedback.current
    val c = remember { Animatable(0f) }
    val g = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        fb.sound("reward_claim")
        fb.haptic("reward")
        delay(350)
        if (coins > 0) { fb.sound("countup"); c.animateTo(coins.toFloat(), tween(800)) }
        if (gems > 0) { fb.sound("gem"); g.animateTo(gems.toFloat(), tween(500)) }
    }
    PaperDialog(title, Styles.Gold, onDismiss = onClose) {
        PIcon(icon, 110.dp, Modifier.popIn())
        Row(horizontalArrangement = Arrangement.spacedBy(18.dp), verticalAlignment = Alignment.CenterVertically) {
            if (coins > 0) Row(verticalAlignment = Alignment.CenterVertically) {
                PIcon("coin", 36.dp)
                OutlinedText("+" + Fmt.commas(c.value.toLong()), Type.Display.copy(fontSize = 26.sp), Ink.Mustard, Ink.Ink, 2.5.dp)
            }
            if (gems > 0) Row(verticalAlignment = Alignment.CenterVertically) {
                PIcon("gem", 32.dp)
                OutlinedText("+" + g.value.toLong(), Type.Display.copy(fontSize = 26.sp), Ink.Rose, Ink.Ink, 2.5.dp)
            }
        }
        if (extra != null) BasicText(extra, style = Type.BodyStrong.copy(color = LocalMenuTheme.current.card.text, textAlign = TextAlign.Center))
        PaperButton("COLLECT", Styles.Green, Modifier.fillMaxWidth(0.7f), height = 58.dp, sound = "coin_burst", onClick = onClose)
    }
}

/** Small paper toast near the top; disappears after ~2 s. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun Toast(text: String, icon: String?, key: Int, onGone: () -> Unit) {
    val a = remember(key) { Animatable(0f) }
    LaunchedEffect(key) {
        a.animateTo(1f, spring(dampingRatio = 0.55f, stiffness = 500f))
        delay(1800)
        a.animateTo(0f, tween(250))
        onGone()
    }
    Box(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.statusBarsIgnoringVisibility).padding(top = 70.dp), contentAlignment = Alignment.TopCenter) {
        Row(
            Modifier.graphicsLayer { val k = 0.7f + 0.3f * a.value; scaleX = k; scaleY = k; alpha = a.value.coerceIn(0f, 1f) }
                .paper(Styles.Dark, 22.dp, 5.dp).padding(start = 12.dp, end = 18.dp, top = 8.dp, bottom = 13.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (icon != null) { PIcon(icon, 30.dp); Spacer(Modifier.width(8.dp)) }
            BasicText(text, style = Type.BodyStrong.copy(color = Ink.Cream))
        }
    }
}

/** Bottom banner shown when a Play flexible update has finished downloading and is ready to install. */
@Composable
fun UpdateReadyBanner(onRestart: () -> Unit, onDismiss: () -> Unit) {
    Box(
        Modifier
            .fillMaxSize()
            .windowInsetsPadding(WindowInsets.navigationBars)
            .padding(horizontal = 16.dp, vertical = 14.dp),
        contentAlignment = Alignment.BottomCenter,
    ) {
        Row(
            Modifier
                .fillMaxWidth()
                .paper(Styles.Dark, 20.dp, 6.dp)
                .padding(start = 16.dp, end = 12.dp, top = 12.dp, bottom = 16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Column(Modifier.weight(1f)) {
                BasicText("Update downloaded", style = Type.BodyStrong.copy(color = Ink.Cream, fontSize = 15.sp))
                BasicText("Restart to finish installing.", style = Type.Small.copy(color = Ink.Cream.copy(alpha = 0.8f)))
            }
            PaperButton("LATER", Styles.Grey, Modifier.width(84.dp), height = 42.dp, fontSize = 13f, sound = "ui_back", onClick = onDismiss)
            PaperButton("RESTART", Styles.Green, Modifier.width(104.dp), height = 42.dp, fontSize = 13f, onClick = onRestart)
        }
    }
}

data class ModeUi(val id: String, val title: String, val icon: String, val open: Boolean, val unlockAt: Int, val sub: String)

@Composable
fun ModesPopup(modes: List<ModeUi>, onPick: (ModeUi) -> Unit, onClose: () -> Unit) {
    PaperDialog("GAME MODES", Styles.Blue, onDismiss = onClose) {
        modes.forEach { m ->
            PaperButton(m.title, if (m.open) Styles.Gold else Styles.Grey, Modifier.fillMaxWidth(), icon = if (m.open) m.icon else "lock",
                sub = if (m.open) m.sub else "Unlocks at Level ${m.unlockAt}", height = 74.dp, fontSize = 19f) { onPick(m) }
        }
        PaperButton("CLOSE", Styles.Grey, Modifier.fillMaxWidth(0.5f), height = 50.dp, sound = "ui_back", onClick = onClose)
    }
}

data class RewardRowUi(val id: String, val title: String, val icon: String, val ready: Boolean, val sub: String)

@Composable
fun RewardsPopup(rows: List<RewardRowUi>, onPick: (RewardRowUi) -> Unit, onClose: () -> Unit) {
    PaperDialog("REWARDS", Styles.Purple, onDismiss = onClose) {
        rows.forEach { r ->
            PaperButton(r.title, if (r.ready) Styles.Green else Styles.Grey, Modifier.fillMaxWidth(), icon = r.icon, sub = r.sub,
                height = 74.dp, fontSize = 19f, badge = if (r.ready) "!" else null) { onPick(r) }
        }
        PaperButton("CLOSE", Styles.Grey, Modifier.fillMaxWidth(0.5f), height = 50.dp, sound = "ui_back", onClick = onClose)
    }
}

/** Profile: player level, XP and the avatar picker. */
@Composable
fun ProfilePopup(level: Int, xpText: String, avatar: Int, owned: Set<Int>, stats: List<Pair<String, String>>, onAvatar: (Int) -> Unit, onClose: () -> Unit) {
    val th = LocalMenuTheme.current
    PaperDialog("PILOT", Styles.Gold, onDismiss = onClose) {
        PIcon("avatar_$avatar", 96.dp, Modifier.popIn(), prefix = "pa_")
        OutlinedText("LEVEL $level", Type.Display.copy(fontSize = 24.sp), Ink.Coral, Ink.Ink, 2.dp)
        BasicText(xpText, style = Type.Small.copy(color = th.ink2))
        Grid((1..8).toList(), 4) { a ->
            Box(
                Modifier.fillMaxWidth().aspectRatio(1f)
                    .clickable { if (a in owned) onAvatar(a) }
                    .paper(if (a == avatar) Styles.Gold else if (a in owned) Styles.Cream else Styles.Grey, 14.dp, 5.dp),
                contentAlignment = Alignment.Center,
            ) {
                PIcon("avatar_$a", 52.dp, Modifier.padding(bottom = 5.dp).graphicsLayer { alpha = if (a in owned) 1f else 0.35f }, prefix = "pa_")
                if (a !in owned) PIcon("lock", 22.dp, Modifier.align(Alignment.BottomEnd).padding(4.dp))
            }
        }
        stats.forEach { (k, v) ->
            Row(Modifier.fillMaxWidth()) {
                BasicText(k, Modifier.weight(1f), style = Type.BodyStrong.copy(color = th.card.text))
                BasicText(v, style = Type.Number.copy(color = Ink.Coral))
            }
        }
        PaperButton("CLOSE", Styles.Grey, Modifier.fillMaxWidth(0.5f), height = 50.dp, sound = "ui_back", onClick = onClose)
    }
}
