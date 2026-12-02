package com.ngstudio.roverblaster.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.RoverSprite
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type

data class UpgradeUi(val key: String, val name: String, val icon: String, val level: Int, val now: String, val next: String, val desc: String, val maxed: Boolean, val cost: Long)
data class GearUi(
    val id: String, val name: String, val desc: String, val levelReq: Int, val currency: String, val price: Long,
    val owned: Boolean, val equipped: Boolean, val locked: Boolean, val stars: Int = 0, val starCost: Long = 0, val starCurrency: String = "coins",
    val rarity: String = "common",
)

interface GarageData {
    val rover: String
    val cannon: String
    val side: String get() = ""
    val firepower: String
    val upgrades: List<UpgradeUi>
    val cannons: List<GearUi>
    val rovers: List<GearUi>
    val pets: List<GearUi>
    val supers: List<GearUi>
    val sides: List<GearUi> get() = emptyList()
    fun buyUpgrade(key: String): Buy
    fun equip(group: String, id: String)
    fun buy(group: String, id: String): Buy
    fun starUp(id: String): Buy
}

/** Garage sections, shown as two rows of three tabs. */
private val SECTIONS = listOf(
    "upgrades" to "UPGRADES", "cannons" to "CANNONS", "sides" to "SIDE ARMS",
    "rovers" to "VEHICLES", "pets" to "PETS", "supers" to "SUPERS",
)

/** Garage: rover preview on a paper turntable, upgrades and the gear collections. */
@Composable
fun GarageTab(d: GarageData, onResult: (Buy, String) -> Unit, onTry: ((String, String) -> Unit)? = null, onDetail: ((String, String) -> Unit)? = null) {
    var section by remember { mutableStateOf("upgrades") }
    var t by remember { mutableLongStateOf(0L) }
    LaunchedEffect(Unit) { while (true) withFrameNanos { t = it } }
    val th = LocalMenuTheme.current
    Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally) {
        OutlinedText("FIREPOWER ${d.firepower}", Type.Title.copy(fontSize = 18.sp), Ink.Mustard, Ink.Ink, 2.5.dp, Modifier.padding(top = 4.dp))
        Box(Modifier.fillMaxWidth().height(170.dp), contentAlignment = Alignment.BottomCenter) {
            Canvas(Modifier.fillMaxWidth(0.72f).height(46.dp)) {
                val s = t / 1e9f
                drawOval(Ink.Shadow.copy(alpha = 0.2f), topLeft = Offset(4f, 16f), size = Size(size.width - 8f, size.height - 10f))
                drawOval(Styles.Gold.lip, topLeft = Offset(0f, 8f), size = Size(size.width, size.height - 12f))
                drawOval(Styles.Gold.face, topLeft = Offset(0f, 0f), size = Size(size.width, size.height - 12f))
                drawOval(Ink.Cream, topLeft = Offset(size.width * 0.06f, 4f), size = Size(size.width * 0.88f, size.height - 20f))
                for (k in 0 until 18) {
                    val a = s * 0.6f + k * (Math.PI * 2 / 18).toFloat()
                    val cx = size.width / 2 + kotlin.math.cos(a) * size.width * 0.36f
                    val cy = (size.height - 12f) / 2 + kotlin.math.sin(a) * (size.height - 20f) * 0.36f
                    drawCircle(Ink.Paper, 3f, Offset(cx, cy))
                }
            }
            RoverSprite(d.rover, d.cannon, Modifier.fillMaxWidth(0.72f).height(160.dp).padding(bottom = 18.dp), 0.52f, side = d.side)
        }
        Column(Modifier.widthIn(max = 600.dp).fillMaxWidth().padding(horizontal = 10.dp, vertical = 4.dp), verticalArrangement = Arrangement.spacedBy(5.dp)) {
            for (row in SECTIONS.chunked(3)) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    for ((id, label) in row) {
                        PaperButton(label, if (id == section) Styles.Blue else Styles.Dark, Modifier.weight(1f), height = 36.dp, fontSize = 11f, sound = "ui_tab") { section = id }
                    }
                }
            }
        }
        Column(
            Modifier.weight(1f).widthIn(max = 600.dp).fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 12.dp, vertical = 6.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            when (section) {
                "upgrades" -> d.upgrades.forEach { u ->
                    ItemCard(u.icon, "${u.name}", "Lv ${u.level}   ${u.now}" + (if (!u.maxed) "  →  ${u.next}" else "") + "\n${u.desc}") {
                        if (u.maxed) PaperButton("MAX", Styles.Grey, Modifier.width(104.dp), height = 52.dp, fontSize = 15f) {}
                        else PaperButton(Fmt.short(u.cost), Styles.Green, Modifier.width(104.dp), icon = "coin", height = 52.dp, fontSize = 16f, sound = "upgrade") {
                            onResult(d.buyUpgrade(u.key), u.name)
                        }
                    }
                }
                // big collections: rarity grid + detail sheet (GearGrid.kt)
                "cannons" -> GearSection("cannons", d.cannons, d, onResult, onTry, onDetail)
                "rovers" -> GearSection("rovers", d.rovers, d, onResult, onTry, onDetail)
                "sides" -> GearSection("sides", d.sides, d, onResult, onTry, onDetail)
                "pets" -> d.pets.forEach { g -> GearRow("pets", g, "pp_", d, onResult) }
                else -> d.supers.forEach { g -> GearRow("supers", g, "pi_", d, onResult) }
            }
            BasicText(" ", style = Type.Small.copy(color = th.ink2))
        }
    }
}

@Composable
private fun GearRow(group: String, g: GearUi, prefix: String, d: GarageData, onResult: (Buy, String) -> Unit) {
    // each Super gets its own picture; the "No pet" card shows a paw instead of an empty slot
    val (icon, iconPrefix) = when {
        group == "rovers" -> "${g.id}_body" to prefix
        group == "supers" -> when (g.id) {
            "freeze_nova" -> "pu_freeze" to "pk_"
            "meteor_call" -> "flame" to "pi_"
            else -> "lightning" to "pi_"
        }
        group == "pets" && g.id.isEmpty() -> "paw" to "pi_"
        group == "sides" && g.id.isEmpty() -> "target" to "pi_"
        else -> g.id to prefix
    }
    ItemCard(icon, g.name, g.desc, iconPrefix = iconPrefix, iconSize = 56, tag = null) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
            when {
                g.equipped -> PaperButton("EQUIPPED", Styles.Blue, Modifier.width(112.dp), height = 48.dp, fontSize = 13f) {}
                g.owned -> PaperButton("EQUIP", Styles.Gold, Modifier.width(112.dp), height = 48.dp, fontSize = 15f, sound = "ui_tab") { d.equip(group, g.id); onResult(Buy.NONE, g.name) }
                g.locked -> PaperButton("LV ${g.levelReq}", Styles.Grey, Modifier.width(112.dp), icon = "lock", height = 48.dp, fontSize = 14f) { onResult(Buy.LOCKED, g.name) }
                else -> PaperButton(Fmt.short(g.price), Styles.Green, Modifier.width(112.dp), icon = if (g.currency == "gems") "gem" else "coin", height = 48.dp, fontSize = 15f, sound = "purchase") {
                    onResult(d.buy(group, g.id), g.name)
                }
            }
            if (group == "cannons" && g.owned && g.starCost > 0) {
                PaperButton("★ " + Fmt.short(g.starCost), Styles.Coral, Modifier.width(112.dp), height = 38.dp, fontSize = 12f, sound = "upgrade") {
                    onResult(d.starUp(g.id), g.name)
                }
            }
        }
    }
}
