package com.ngstudio.roverblaster.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.data.Catalog
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.LocalFeedback
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperDialog
import com.ngstudio.roverblaster.ui.kit.RoverSprite
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.PaperStyle
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type

/** One-word role of each cannon. */
internal val CANNON_TAGS = mapOf(
    "blaster" to "STEADY", "scatter_gun" to "SPREAD", "burst_rifle" to "BURST", "wave_gun" to "WAVE", "twin_spread" to "WIDE",
    "spiral_blaster" to "SWEEP", "gatling" to "RAPID", "acid_spitter" to "ACID", "pulse_laser" to "BEAM", "star_thrower" to "BOUNCE",
    "flame_jet" to "BURN", "tesla_coil" to "CHAIN", "boomerang" to "RETURN", "ricochet" to "BOUNCE", "bubble_mortar" to "LOB",
    "star_sniper" to "SNIPE", "plasma_orb" to "PIERCE", "swarm_launcher" to "SWARM", "thunder_cannon" to "STORM",
    "rocket_pod" to "HOMING", "shrapnel_cannon" to "SHARDS", "rail_gun" to "RAIL", "frost_shard" to "CHILL",
    "prism_beam" to "3 BEAMS", "cryo_storm" to "BLIZZARD", "inferno" to "INFERNO", "void_launcher" to "IMPLODE",
    "sun_lance" to "WIDE BEAM", "meteor_gun" to "SKY STRIKE", "rainbow_ray" to "5 BEAMS",
)

/** Cannon stat bars (1..5): power per shot, fire speed, area covered. */
internal val CANNON_STATS = mapOf(
    "blaster" to Triple(2, 3, 1), "scatter_gun" to Triple(1, 3, 4), "burst_rifle" to Triple(2, 4, 1), "wave_gun" to Triple(2, 3, 2),
    "twin_spread" to Triple(2, 3, 2), "spiral_blaster" to Triple(2, 4, 2), "gatling" to Triple(1, 5, 1), "acid_spitter" to Triple(2, 3, 3),
    "pulse_laser" to Triple(2, 5, 1), "star_thrower" to Triple(2, 2, 4), "flame_jet" to Triple(1, 5, 3), "tesla_coil" to Triple(3, 2, 4),
    "boomerang" to Triple(3, 2, 3), "ricochet" to Triple(3, 2, 3), "bubble_mortar" to Triple(4, 1, 4), "star_sniper" to Triple(5, 1, 1),
    "plasma_orb" to Triple(4, 1, 3), "swarm_launcher" to Triple(2, 2, 4), "thunder_cannon" to Triple(4, 1, 4), "rocket_pod" to Triple(4, 2, 3),
    "shrapnel_cannon" to Triple(4, 2, 4), "rail_gun" to Triple(5, 1, 3), "frost_shard" to Triple(2, 3, 2), "prism_beam" to Triple(2, 5, 4),
    "cryo_storm" to Triple(2, 3, 4), "inferno" to Triple(4, 2, 4), "void_launcher" to Triple(5, 1, 5), "sun_lance" to Triple(3, 5, 3),
    "meteor_gun" to Triple(4, 2, 4), "rainbow_ray" to Triple(3, 5, 5),
)

/** One-word perk of each vehicle. */
internal val VEHICLE_TAGS = mapOf(
    "classic_zip" to "STARTER", "taxi_cab" to "COINS", "tuk_tuk" to "DASH", "monster_wheels" to "+1 HEART",
    "police_cruiser" to "CRIT", "ice_cream_van" to "COINS", "hover_tank" to "DASH", "school_bus" to "+2 HEARTS",
    "moon_buggy" to "FIRE RATE", "ambulance" to "REVIVE", "candy_cart" to "COINS", "tractor" to "TOUGH",
    "tread_tank" to "SHIELD", "hot_rod" to "FIRE RATE", "steam_crawler" to "SUPER", "f1_racer" to "SPEED",
    "bulldozer" to "SHIELD", "star_shuttle" to "MAGNET", "garbage_truck" to "COINS", "blaze_rig" to "DAMAGE",
    "cement_mixer" to "TOUGH", "mars_rover" to "SUPER", "jet_bike" to "DASH + CRIT", "snowmobile" to "DASH",
    "pirate_cart" to "LOOT", "ufo_saucer" to "MAGNET", "mech_walker" to "ALL-ROUND", "dragon_wagon" to "DAMAGE",
    "lunar_lander" to "SHIELDS", "pumpkin_coach" to "REVIVE",
)

/** One-word role of each side weapon. */
internal val SIDE_TAGS = mapOf(
    "wing_blasters" to "TWIN", "seeker_missiles" to "HOMING", "arc_drone" to "AUTO-AIM", "side_lasers" to "BEAMS",
)

internal fun rarityColor(r: String): Color = Catalog.RARITIES.firstOrNull { it.first == r }?.third
    ?.let { Color(android.graphics.Color.parseColor(it)) } ?: Color(0xFF9AA3B5)

internal fun rarityName(r: String): String = Catalog.RARITIES.firstOrNull { it.first == r }?.second ?: "Common"

internal fun rarityStyle(r: String): PaperStyle = when (r) {
    "uncommon" -> Styles.Green
    "rare" -> Styles.Blue
    "epic" -> Styles.Purple
    "legendary" -> Styles.Gold
    "mythic" -> Styles.Red
    else -> Styles.Grey
}

/**
 * A gear collection (cannons, vehicles, side weapons) as a grid of rarity cards with a collection counter and the
 * next unlock; tapping a card opens its detail sheet. [onTry] (rewarded ad) is null when ads are not available.
 */
@Composable
fun GearSection(group: String, items: List<GearUi>, d: GarageData, onResult: (Buy, String) -> Unit, onTry: ((String, String) -> Unit)?, onDetail: ((String, String) -> Unit)? = null) {
    val th = LocalMenuTheme.current
    var detailId by rememberSaveable(group) { mutableStateOf<String?>(null) }
    val real = items.filter { it.id.isNotEmpty() }
    val owned = real.count { it.owned }
    val next = real.firstOrNull { it.locked }
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        OutlinedText("COLLECTION  $owned / ${real.size}", Type.Number.copy(fontSize = 15.sp), Ink.Cream, Ink.Ink, 2.dp)
        Spacer(Modifier.weight(1f))
        if (next != null) BasicText("Next: ${next.name} · Lv ${next.levelReq}", style = Type.Small.copy(color = th.ink2, fontSize = 12.sp))
    }
    // the detail sheet opens in the app's popup overlay (above the bars) when the host provides it
    Grid(items, 3) { g -> GearCard(group, g) { if (onDetail != null) onDetail(group, g.id) else detailId = g.id } }
    val sel = detailId?.let { id -> items.firstOrNull { it.id == id } }
    if (sel != null) GearDetail(group, sel, d, onResult, onTry) { detailId = null }
}

/** The detail sheet for item [id] of [group], read from [d] (fresh data after every purchase). */
@Composable
fun GearDetailPopup(group: String, id: String, d: GarageData, onResult: (Buy, String) -> Unit, onTry: ((String, String) -> Unit)?, onClose: () -> Unit) {
    val items = when (group) { "cannons" -> d.cannons; "rovers" -> d.rovers; else -> d.sides }
    val g = items.firstOrNull { it.id == id } ?: return
    GearDetail(group, g, d, onResult, onTry, onClose)
}

internal fun gearIcon(group: String, g: GearUi): Pair<String, String> = when {
    g.id.isEmpty() && group == "sides" -> "target" to "pi_"
    group == "rovers" -> "${g.id}_body" to "pr_"
    group == "sides" -> g.id to "ps_"
    else -> g.id to "pc_"
}

@Composable
private fun GearCard(group: String, g: GearUi, onClick: () -> Unit) {
    val fb = LocalFeedback.current
    val rc = rarityColor(g.rarity)
    val (icon, prefix) = gearIcon(group, g)
    Box(
        Modifier.fillMaxWidth().aspectRatio(0.76f)
            .clickable { fb.sound("ui_tap"); onClick() }
            .paper(if (g.equipped) Styles.Blue else Styles.Cream, 16.dp, 5.dp),
    ) {
        Column(Modifier.padding(start = 6.dp, end = 6.dp, top = 6.dp, bottom = 11.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.fillMaxWidth().height(15.dp).clip(RoundedCornerShape(8.dp)).background(if (g.id.isEmpty()) Color(0xFFB8B0C8) else rc), contentAlignment = Alignment.Center) {
                BasicText(if (g.id.isEmpty()) "NONE" else rarityName(g.rarity).uppercase(), style = Type.Label.copy(color = Color.White, fontSize = 8.sp, letterSpacing = 1.sp))
            }
            Box(Modifier.fillMaxWidth().weight(1f), contentAlignment = Alignment.Center) {
                PIcon(icon, if (group == "rovers") 78.dp else 60.dp, Modifier.graphicsLayer { alpha = if (g.locked) 0.35f else 1f }, prefix = prefix)
                if (g.locked) PIcon("lock", 24.dp, Modifier.align(Alignment.BottomEnd))
            }
            BasicText(
                g.name.substringBefore("  "), maxLines = 1, softWrap = false,
                style = Type.Title.copy(color = if (g.equipped) Ink.Cream else Ink.Ink, fontSize = 13.sp, textAlign = TextAlign.Center),
                autoSize = TextAutoSize.StepBased(minFontSize = 9.sp, maxFontSize = 13.sp),
            )
            val status = when {
                g.equipped -> "EQUIPPED"
                g.owned -> if (g.stars > 0) "★".repeat(g.stars) else "OWNED"
                g.locked -> "LV ${g.levelReq}"
                else -> Fmt.short(g.price) + if (g.currency == "gems") " ◆" else ""
            }
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (!g.owned && !g.locked && !g.equipped) PIcon(if (g.currency == "gems") "gem" else "coin", 14.dp)
                BasicText(status, style = Type.Label.copy(color = if (g.equipped) Ink.Cream else Ink.Ink2, fontSize = 10.sp))
            }
        }
    }
}

@Composable
private fun StatBar(label: String, value: Int, color: Color) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        BasicText(label, style = Type.Label.copy(color = Ink.Ink2, fontSize = 10.sp), modifier = Modifier.width(78.dp))
        for (i in 1..5) {
            Box(Modifier.weight(1f).height(10.dp).padding(horizontal = 1.5.dp).clip(RoundedCornerShape(4.dp)).background(if (i <= value) color else Color(0x22000000)))
        }
    }
}

/** Detail sheet: live preview with this item fitted, rarity, role, stats and the actions. */
@Composable
private fun GearDetail(group: String, g: GearUi, d: GarageData, onResult: (Buy, String) -> Unit, onTry: ((String, String) -> Unit)?, onClose: () -> Unit) {
    val rc = rarityColor(g.rarity)
    PaperDialog(g.name.substringBefore("  ").uppercase(), if (g.id.isEmpty()) Styles.Grey else rarityStyle(g.rarity), onDismiss = onClose) {
        val rover = if (group == "rovers" && g.id.isNotEmpty()) g.id else d.rover
        val cannon = if (group == "cannons") g.id else d.cannon
        val side = if (group == "sides") g.id else d.side
        RoverSprite(rover, cannon, Modifier.fillMaxWidth(0.86f).height(150.dp), 0.5f, side = side)
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
            if (g.id.isNotEmpty()) Chip(rarityName(g.rarity).uppercase(), rc)
            val tag = when (group) { "cannons" -> CANNON_TAGS[g.id]; "rovers" -> VEHICLE_TAGS[g.id]; "sides" -> SIDE_TAGS[g.id]; else -> null }
            if (tag != null) Chip(tag, Color(0xFF5B4E8A))
            if (g.stars > 0) Chip("★".repeat(g.stars), Color(0xFFE0A100))
        }
        BasicText(g.desc, style = Type.Body.copy(color = Ink.Ink, textAlign = TextAlign.Center, fontSize = 15.sp))
        if (group == "cannons") {
            val st = CANNON_STATS[g.id] ?: Triple(2, 3, 1)
            Column(Modifier.fillMaxWidth(0.9f), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                StatBar("POWER", st.first, Color(0xFFE8574B))
                StatBar("FIRE SPEED", st.second, Color(0xFFF5B82E))
                StatBar("AREA", st.third, Color(0xFF3E8EDE))
            }
        }
        if (group == "rovers" && g.id.isNotEmpty()) {
            // what the perk does, scored 1..5 on three bars (same perk numbers the battle uses)
            val pk = Catalog.PERKS[g.id] ?: com.ngstudio.roverblaster.data.Perks()
            val attack = (1 + (pk.dmg / 0.04).toInt() + (pk.rate / 0.04).toInt() + (pk.crit / 0.03).toInt()).coerceIn(1, 5)
            val defence = (1 + pk.hearts * 2 + (if (pk.shield) 2 else 0) + (if (pk.shieldEvery > 0) 3 else 0) + pk.revive * 2).coerceIn(1, 5)
            val utility = (1 + (pk.coins / 0.06).toInt() + (pk.superAdd / 0.06).toInt() + ((pk.magnet - 1.0) / 0.15).toInt() + (if (pk.dashCd < 2.5) ((2.5 - pk.dashCd) / 0.4).toInt() else 0)).coerceIn(1, 5)
            Column(Modifier.fillMaxWidth(0.9f), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                StatBar("ATTACK", attack, Color(0xFFE8574B))
                StatBar("DEFENCE", defence, Color(0xFF4FB477))
                StatBar("UTILITY", utility, Color(0xFF3E8EDE))
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
            when {
                g.equipped -> PaperButton("EQUIPPED", Styles.Blue, Modifier.width(150.dp), height = 54.dp, fontSize = 16f) {}
                g.owned -> PaperButton("EQUIP", Styles.Gold, Modifier.width(150.dp), height = 54.dp, fontSize = 17f, sound = "ui_tab") {
                    d.equip(group, g.id); onResult(Buy.NONE, g.name)
                }
                g.locked -> PaperButton("LV ${g.levelReq}", Styles.Grey, Modifier.width(150.dp), icon = "lock", height = 54.dp, fontSize = 16f) { onResult(Buy.LOCKED, g.name) }
                else -> PaperButton(Fmt.short(g.price), Styles.Green, Modifier.width(150.dp), icon = if (g.currency == "gems") "gem" else "coin", height = 54.dp, fontSize = 17f, sound = "purchase") {
                    onResult(d.buy(group, g.id), g.name)
                }
            }
            if (onTry != null && !g.owned && g.id.isNotEmpty()) {
                PaperButton("TRY", Styles.Purple, Modifier.width(96.dp), icon = "play", height = 54.dp, fontSize = 15f) { onClose(); onTry(group, g.id) }
            }
        }
        if (group == "cannons" && g.owned && g.starCost > 0) {
            PaperButton("★ STAR UP  " + Fmt.short(g.starCost), Styles.Coral, Modifier.fillMaxWidth(0.7f), height = 44.dp, fontSize = 13f, sound = "upgrade") {
                onResult(d.starUp(g.id), g.name)
            }
        }
        if (onTry != null && !g.owned && g.id.isNotEmpty()) {
            BasicText("TRY = watch an ad, then play one level with it", style = Type.Small.copy(color = Ink.Ink2, fontSize = 11.sp))
        }
    }
}

@Composable
private fun Chip(text: String, color: Color) {
    Box(Modifier.clip(RoundedCornerShape(8.dp)).background(color).padding(horizontal = 8.dp, vertical = 2.dp)) {
        BasicText(text, style = Type.Label.copy(color = Color.White, fontSize = 10.sp))
    }
}
