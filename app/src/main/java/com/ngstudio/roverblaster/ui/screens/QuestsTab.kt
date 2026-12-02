package com.ngstudio.roverblaster.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperCard
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type

data class LoginDayUi(val kind: String, val amount: Long, val claimed: Boolean, val today: Boolean)
data class MissionUi(val text: String, val progress: Long, val goal: Long, val rewardKind: String, val reward: Long, val claimed: Boolean)
data class AchievementUi(val name: String, val icon: String, val tier: Int, val value: Long, val nextGoal: Long, val claimableGems: Long)

interface QuestsData {
    val loginDays: List<LoginDayUi>
    val loginClaimable: Int
    val missions: List<MissionUi>
    val achievements: List<AchievementUi>
    val stats: List<Pair<String, String>>
    fun claimMission(i: Int): Pair<String, Long>?
    fun claimAchievement(i: Int): Long
}

/** Quests: 7-day gift calendar, daily missions, achievements and statistics. */
@Composable
fun QuestsTab(d: QuestsData, onClaimLogin: () -> Unit, onGo: () -> Unit, onReward: (String, String, Long, Long) -> Unit) {
    val th = LocalMenuTheme.current
    TabColumn {
        Section("DAILY GIFT", Styles.Gold)
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
            d.loginDays.forEachIndexed { i, day ->
                Box(
                    Modifier.weight(1f).height(84.dp).paper(if (day.today) Styles.Gold else if (day.claimed) Styles.Green else th.card, 12.dp, 5.dp),
                ) {
                    Column(Modifier.fillMaxWidth().padding(top = 4.dp, bottom = 9.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        BasicText("D${i + 1}", style = Type.Label.copy(color = if (day.today || day.claimed) Ink.Cream else th.ink2, fontSize = 10.sp))
                        PIcon(if (day.claimed) "check" else when (day.kind) { "gems" -> "gem"; "chest" -> "chest_gold"; else -> "coin" }, 30.dp)
                        BasicText(if (day.kind == "chest") "★" else Fmt.short(day.amount), style = Type.Number.copy(color = if (day.today || day.claimed) Ink.Cream else th.card.text, fontSize = 12.sp))
                    }
                }
            }
        }
        if (d.loginClaimable >= 0) {
            PaperButton("CLAIM DAY ${d.loginClaimable + 1}", Styles.Green, Modifier.fillMaxWidth(0.7f), height = 58.dp, sound = "reward_claim", badge = "!", onClick = onClaimLogin)
        } else {
            BasicText("Come back tomorrow for the next gift", style = Type.Small.copy(color = th.ink2))
        }
        Section("DAILY MISSIONS", Styles.Coral)
        d.missions.forEachIndexed { i, m ->
            val done = m.progress >= m.goal
            PaperCard(Modifier.fillMaxWidth()) {
                Row(Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    PIcon("quests", 44.dp)
                    Spacer(Modifier.width(10.dp))
                    Column(Modifier.weight(1f)) {
                        BasicText(m.text, style = Type.Title.copy(color = th.card.text, fontSize = 16.sp))
                        BasicText("${Fmt.commas(minOf(m.progress, m.goal))} / ${Fmt.commas(m.goal)}  ·  reward ${Fmt.commas(m.reward)} ${m.rewardKind}", style = Type.Small.copy(color = th.ink2))
                        Spacer(Modifier.height(5.dp))
                        Box(Modifier.fillMaxWidth().height(10.dp).clip(RoundedCornerShape(5.dp)).background(Ink.Paper)) {
                            Box(Modifier.fillMaxWidth((m.progress.toFloat() / maxOf(1L, m.goal)).coerceIn(0.03f, 1f)).height(10.dp).clip(RoundedCornerShape(5.dp)).background(Ink.Teal))
                        }
                    }
                    Spacer(Modifier.width(8.dp))
                    when {
                        m.claimed -> PaperButton("DONE", Styles.Grey, Modifier.width(92.dp), icon = "check", height = 48.dp, fontSize = 13f) {}
                        done -> PaperButton("CLAIM", Styles.Green, Modifier.width(92.dp), height = 50.dp, fontSize = 15f, sound = "reward_claim", badge = "!") {
                            d.claimMission(i)?.let { (k, n) -> onReward("MISSION DONE", if (k == "gems") "gem" else "coin", if (k == "coins") n else 0, if (k == "gems") n else 0) }
                        }
                        else -> PaperButton("GO", Styles.Gold, Modifier.width(92.dp), icon = "play", height = 50.dp, fontSize = 15f, onClick = onGo)
                    }
                }
            }
        }
        Section("ACHIEVEMENTS", Styles.Purple)
        d.achievements.forEachIndexed { i, a ->
            ItemCard(a.icon, a.name, "${Fmt.commas(a.value)} / ${Fmt.commas(a.nextGoal)}  ·  " + "★".repeat(a.tier) + "☆".repeat((3 - a.tier).coerceAtLeast(0))) {
                when {
                    a.claimableGems > 0 -> PaperButton("${a.claimableGems}", Styles.Green, Modifier.width(92.dp), icon = "gem", height = 50.dp, fontSize = 15f, sound = "reward_claim", badge = "!") {
                        val g = d.claimAchievement(i)
                        if (g > 0) onReward("ACHIEVEMENT", "trophy", 0, g)
                    }
                    a.tier >= 3 -> PaperButton("MAX", Styles.Grey, Modifier.width(92.dp), height = 48.dp, fontSize = 13f) {}
                    else -> PaperButton("${(100 * a.value / maxOf(1L, a.nextGoal)).coerceAtMost(100)}%", Styles.Dark, Modifier.width(92.dp), height = 48.dp, fontSize = 13f) {}
                }
            }
        }
        Section("STATISTICS", Styles.Blue)
        PaperCard(Modifier.fillMaxWidth()) {
            Column(Modifier.fillMaxWidth().padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                d.stats.forEach { (k, v) ->
                    Row(Modifier.fillMaxWidth()) {
                        BasicText(k, Modifier.weight(1f), style = Type.BodyStrong.copy(color = th.card.text))
                        OutlinedText(v, Type.Number, Ink.Coral, Ink.Ink, 0.dp, align = TextAlign.End)
                    }
                }
            }
        }
    }
}
