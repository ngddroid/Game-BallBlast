package com.ngstudio.blobfall.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsIgnoringVisibility
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsIgnoringVisibility
import androidx.compose.foundation.layout.union
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.blobfall.ui.kit.PIcon
import com.ngstudio.blobfall.ui.kit.PaperBackdrop
import com.ngstudio.blobfall.ui.kit.PaperButton
import com.ngstudio.blobfall.ui.kit.PaperCard
import com.ngstudio.blobfall.ui.kit.PaperChoice
import com.ngstudio.blobfall.ui.kit.PaperSlider
import com.ngstudio.blobfall.ui.kit.PaperToggle
import com.ngstudio.blobfall.ui.kit.Ribbon
import com.ngstudio.blobfall.ui.kit.popIn
import com.ngstudio.blobfall.ui.theme.LocalMenuTheme
import com.ngstudio.blobfall.ui.theme.Styles
import com.ngstudio.blobfall.ui.theme.Type

/** Read/write access to the settings stored in the save file (keys as in the game: music, sfx, vibration …). */
interface SettingsAccess {
    fun float(key: String, d: Float): Float
    fun int(key: String, d: Int): Int
    fun bool(key: String, d: Boolean): Boolean
    fun string(key: String, d: String): String
    fun set(key: String, value: Any)
}

/** Settings: audio, haptics, graphics, comfort options, Terms / Privacy, credits, reset and (debug) dev tools. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SettingsScreen(
    s: SettingsAccess,
    version: String,
    debug: Boolean,
    notificationsEnabled: Boolean = true,
    onToggleNotifications: (Boolean) -> Unit = {},
    onBack: () -> Unit,
    onLegal: (String) -> Unit,
    onCredits: () -> Unit,
    onReset: () -> Unit,
    onDebugCoins: () -> Unit,
    onDebugGems: () -> Unit,
    onDebugAutoplay: () -> Unit,
    onDebugTestNotification: () -> Unit = {},
    onAudio: (music: Float, sfx: Float) -> Unit,
) {
    BackHandler { onBack() }
    val th = LocalMenuTheme.current
    var music by remember { mutableFloatStateOf(s.float("music", 0.8f)) }
    var sfx by remember { mutableFloatStateOf(s.float("sfx", 0.9f)) }
    var vib by remember { mutableIntStateOf(s.int("vibration", 1)) }
    var quality by remember { mutableStateOf(s.string("quality", "auto")) }
    var fps by remember { mutableIntStateOf(s.int("fps", 60)) }
    var focus by remember { mutableStateOf(s.bool("focus", false)) }
    var dmg by remember { mutableStateOf(s.bool("dmg_numbers", true)) }
    var reduced by remember { mutableStateOf(s.bool("reduced_motion", false)) }
    Box(Modifier.fillMaxSize()) {
        PaperBackdrop()
        Column(
            Modifier.fillMaxSize()
                .windowInsetsPadding(WindowInsets.statusBarsIgnoringVisibility.union(WindowInsets.displayCutout))
                .padding(horizontal = 14.dp),
        ) {
            Row(Modifier.padding(top = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                PaperButton("", Styles.Purple, Modifier.width(52.dp), icon = "back_arrow", height = 50.dp, sound = "ui_back", onClick = onBack)
                Ribbon("SETTINGS", Styles.Purple, Modifier.weight(1f).padding(horizontal = 8.dp))
                Spacer(Modifier.width(52.dp))
            }
            Column(
                Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())
                    .windowInsetsPadding(WindowInsets.navigationBarsIgnoringVisibility).padding(vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                val max = Modifier.widthIn(max = 560.dp).fillMaxWidth()
                SettingRow("music", "MUSIC", null, max) {
                    PaperSlider(music, Modifier.width(150.dp), { music = it; onAudio(music, sfx) }) { s.set("music", music) }
                }
                SettingRow("sound", "SOUND FX", null, max) {
                    PaperSlider(sfx, Modifier.width(150.dp), { sfx = it; onAudio(music, sfx) }) { s.set("sfx", sfx) }
                }
                SettingRow("vibration", "VIBRATION", null, max) {
                    PaperChoice(listOf("OFF", "LIGHT", "STRONG"), vib) { vib = it; s.set("vibration", it) }
                }
                SettingRow("palette", "GRAPHICS", null, max) {
                    val opts = listOf("auto", "high", "low")
                    PaperChoice(listOf("AUTO", "HIGH", "LOW"), opts.indexOf(quality).coerceAtLeast(0)) { quality = opts[it]; s.set("quality", quality) }
                }
                SettingRow("clock", "FRAME RATE", null, max) {
                    PaperChoice(listOf("60", "90"), if (fps >= 90) 1 else 0) { fps = if (it == 1) 90 else 60; s.set("fps", fps) }
                }
                SettingRow("lightning", "FOCUS SLOW-MO", "Lift your finger to slow time instead of pausing", max) {
                    PaperToggle(focus) { focus = it; s.set("focus", it) }
                }
                SettingRow("target", "DAMAGE NUMBERS", "Show floating damage on hits", max) {
                    PaperToggle(dmg) { dmg = it; s.set("dmg_numbers", it) }
                }
                SettingRow("info", "REDUCED MOTION", "No screen shake or flashes", max) {
                    PaperToggle(reduced) { reduced = it; s.set("reduced_motion", it) }
                }
                SettingRow("info", "NOTIFICATIONS", "Daily rewards & game updates", max) {
                    PaperToggle(notificationsEnabled) { onToggleNotifications(it) }
                }
                SettingRow("route", "LANGUAGE", "English", max) {}
                Row(max, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    PaperButton("TERMS OF USE", Styles.Blue, Modifier.weight(1f), height = 54.dp, fontSize = 15f) { onLegal("terms") }
                    PaperButton("PRIVACY POLICY", Styles.Blue, Modifier.weight(1f), height = 54.dp, fontSize = 15f) { onLegal("privacy") }
                }
                Row(max, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    PaperButton("CREDITS", Styles.Purple, Modifier.weight(1f), icon = "info", height = 54.dp, fontSize = 15f, onClick = onCredits)
                    PaperButton("RESET PROGRESS", Styles.Red, Modifier.weight(1f), height = 54.dp, fontSize = 15f, onClick = onReset)
                }
                BasicText("Version $version" + if (debug) "  ·  DEBUG BUILD" else "", style = Type.Small.copy(color = th.ink2, textAlign = TextAlign.Center))
                if (debug) {
                    Ribbon("DEBUG TOOLS", Styles.Red, max.padding(horizontal = 20.dp))
                    Row(max, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        PaperButton("+50K COINS", Styles.Gold, Modifier.weight(1f), height = 50.dp, fontSize = 13f, onClick = onDebugCoins)
                        PaperButton("+100 GEMS", Styles.Coral, Modifier.weight(1f), height = 50.dp, fontSize = 13f, onClick = onDebugGems)
                        PaperButton("AUTOPLAY", Styles.Blue, Modifier.weight(1f), height = 50.dp, fontSize = 13f, onClick = onDebugAutoplay)
                    }
                    PaperButton("TEST LOCAL NOTIFICATION", Styles.Purple, max, height = 48.dp, fontSize = 13f, onClick = onDebugTestNotification)
                    BasicText("Debug: tap any locked level on the Route map to test the Watch-Ad unlock.", style = Type.Small.copy(color = th.ink, textAlign = TextAlign.Center))
                }
                Spacer(Modifier.height(30.dp))
            }
        }
    }
}

@Composable
private fun SettingRow(icon: String, title: String, sub: String?, modifier: Modifier, trailing: @Composable RowScope.() -> Unit) {
    val th = LocalMenuTheme.current
    PaperCard(modifier.popIn()) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            PIcon(icon, 44.dp)
            Spacer(Modifier.width(10.dp))
            Column(Modifier.weight(1f)) {
                // one line, shrinking a little when a wide control leaves less room ("VIBRATION" next to 3 choices)
                BasicText(
                    title, style = Type.Title.copy(color = th.card.text, fontSize = 18.sp), maxLines = 1, softWrap = false,
                    autoSize = androidx.compose.foundation.text.TextAutoSize.StepBased(minFontSize = 12.sp, maxFontSize = 18.sp),
                )
                if (sub != null) BasicText(sub, style = Type.Small.copy(color = th.ink2))
            }
            trailing()
        }
    }
}
