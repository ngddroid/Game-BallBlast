package com.ngstudio.roverblaster.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.OutlinedText
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperCard
import com.ngstudio.roverblaster.ui.kit.Ribbon
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.kit.popIn
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.PaperStyle
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Themes
import com.ngstudio.roverblaster.ui.theme.Type

/** Outcome of a purchase or claim. */
enum class Buy { OK, NO_COINS, NO_GEMS, LOCKED, NONE }

data class DealUi(val name: String, val icon: String, val group: String, val currency: String, val price: Long, val owned: Boolean, val iconPrefix: String = "pi_")
data class PlanetThemeUi(val id: String, val name: String, val levelReq: Int, val price: Long, val owned: Boolean, val equipped: Boolean, val locked: Boolean, val color: Color, val image: String? = null)
data class MenuThemeUi(val id: String, val name: String, val price: Long, val owned: Boolean, val equipped: Boolean)
data class TrailUi(val id: String, val name: String, val color: Color, val currency: String, val price: Long, val owned: Boolean, val equipped: Boolean)

interface ShopData {
    val freeChestReady: Boolean
    val freeChestLeftSec: Long
    val freeChestCoins: Long
    val freeChestGems: Long
    val deals: List<DealUi>
    val planetThemes: List<PlanetThemeUi>
    val menuThemes: List<MenuThemeUi>
    val trails: List<TrailUi>
    val gems: Long
    val coinsFor10Gems: Long
    val factoryLevel: Int
    val factoryRatePerHour: Long
    val factoryUpgradeGems: Long
    fun buyDeal(i: Int): Buy
    fun pickPlanetTheme(id: String): Buy
    fun pickMenuTheme(id: String): Buy
    fun pickTrail(id: String): Buy
    fun exchange(): Buy
    fun upgradeFactory(): Buy
}

/** Shop tab: free chest, daily deals, planet themes, menu themes, bolt trails, gem exchange and the coin factory. */
@Composable
fun ShopTab(d: ShopData, onOpenChest: () -> Unit, onResult: (Buy, String) -> Unit) {
    TabColumn {
        Section("FREE CHEST", Styles.Gold)
        ItemCard("chest_wood", "Wooden Chest", "Contains ${Fmt.commas(d.freeChestCoins)} coins + ${d.freeChestGems} gem") {
            PaperButton(if (d.freeChestReady) "OPEN" else Fmt.hm(d.freeChestLeftSec), if (d.freeChestReady) Styles.Green else Styles.Grey,
                Modifier.width(112.dp), height = 52.dp, fontSize = 16f, badge = if (d.freeChestReady) "!" else null, sound = "chest_open", onClick = onOpenChest)
        }
        Section("DAILY DEALS", Styles.Coral)
        d.deals.forEachIndexed { i, deal ->
            ItemCard(deal.icon, deal.name, "-30% today only · ${deal.group}", iconPrefix = deal.iconPrefix, iconSize = if (deal.iconPrefix == "pi_") 48 else 56) {
                if (deal.owned) PaperButton("OWNED", Styles.Grey, Modifier.width(112.dp), height = 52.dp, fontSize = 15f) {}
                else PaperButton(Fmt.short(deal.price), Styles.Coral, Modifier.width(112.dp), icon = if (deal.currency == "gems") "gem" else "coin",
                    height = 52.dp, fontSize = 16f, sound = "purchase") { onResult(d.buyDeal(i), deal.name) }
            }
        }
        Section("PLANET THEMES", Styles.Blue)
        BasicText("Lock in your favourite battlefield backdrop.", style = Type.Small.copy(color = LocalMenuTheme.current.ink2, textAlign = TextAlign.Center))
        Grid(d.planetThemes, 3) { t ->
            ThemeTile(t.name, Brush.verticalGradient(listOf(t.color, t.color.copy(alpha = 0.6f))), when {
                t.equipped -> "✓ ON"
                t.locked -> "LV ${t.levelReq}"
                t.owned -> "USE"
                else -> Fmt.short(t.price)
            }, t.equipped, image = t.image, dim = t.locked) { onResult(d.pickPlanetTheme(t.id), t.name) }
        }
        Section("MENU THEMES", Styles.Purple)
        Grid(d.menuThemes, 3) { t ->
            val mt = Themes.byId(t.id)
            ThemeTile(t.name, Brush.verticalGradient(mt.sky), when {
                t.equipped -> "✓ ON"
                t.owned -> "USE"
                else -> Fmt.short(t.price)
            }, t.equipped, ink = mt.ink) { onResult(d.pickMenuTheme(t.id), t.name) }
        }
        Section("BOLT TRAILS", Styles.Gold)
        d.trails.forEach { t ->
            ItemCard("trail", t.name, "Changes the color of your bolts.", swatch = t.color) {
                when {
                    t.equipped -> PaperButton("ON", Styles.Blue, Modifier.width(112.dp), height = 52.dp, fontSize = 15f) {}
                    t.owned -> PaperButton("USE", Styles.Gold, Modifier.width(112.dp), height = 52.dp, fontSize = 15f) { onResult(d.pickTrail(t.id), t.name) }
                    else -> PaperButton(Fmt.short(t.price), Styles.Green, Modifier.width(112.dp), icon = if (t.currency == "gems") "gem" else "coin",
                        height = 52.dp, fontSize = 16f, sound = "purchase") { onResult(d.pickTrail(t.id), t.name) }
                }
            }
        }
        Section("EXCHANGE", Styles.Green)
        ItemCard("gem", "Gems → Coins", "Trade 10 gems for ${Fmt.commas(d.coinsFor10Gems)} coins") {
            PaperButton("10", if (d.gems >= 10) Styles.Green else Styles.Grey, Modifier.width(112.dp), icon = "gem", height = 52.dp, fontSize = 16f, sound = "coin_burst") {
                onResult(d.exchange(), "exchange")
            }
        }
        ItemCard("factory", "Coin Factory Lv ${d.factoryLevel}", "Makes ${Fmt.short(d.factoryRatePerHour)} coins per hour (up to 8 h). Upgrade: +25%") {
            PaperButton("${d.factoryUpgradeGems}", if (d.gems >= d.factoryUpgradeGems) Styles.Green else Styles.Grey, Modifier.width(112.dp), icon = "gem",
                height = 52.dp, fontSize = 16f, sound = "upgrade") { onResult(d.upgradeFactory(), "factory") }
        }
    }
}

/** Scrolling column used by every tab, capped to a comfortable reading width. */
@Composable
fun TabColumn(content: @Composable () -> Unit) {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        Column(
            Modifier.widthIn(max = 600.dp).fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 12.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            content()
            Spacer(Modifier.height(24.dp))
        }
    }
}

@Composable
fun Section(title: String, style: PaperStyle) {
    Ribbon(title, style, Modifier.fillMaxWidth(0.86f).padding(top = 6.dp).popIn())
}

/** Paper card row: icon sticker, title, description, trailing action. */
@Composable
fun ItemCard(icon: String, title: String, desc: String, iconPrefix: String = "pi_", swatch: Color? = null, iconSize: Int = 48, tag: Pair<String, Color>? = null, trailing: @Composable RowScope.() -> Unit) {
    val th = LocalMenuTheme.current
    PaperCard(Modifier.fillMaxWidth().popIn(60)) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            if (swatch != null) {
                Box(Modifier.size(iconSize.dp).clip(CircleShape).background(Ink.Cream).padding(6.dp).clip(CircleShape).background(swatch))
            } else {
                PIcon(icon, iconSize.dp, prefix = iconPrefix)
            }
            Spacer(Modifier.width(10.dp))
            Column(Modifier.weight(1f)) {
                BasicText(title, style = Type.Title.copy(color = th.card.text, fontSize = 17.sp))
                if (tag != null) {
                    Box(
                        Modifier.padding(vertical = 3.dp)
                            .clip(androidx.compose.foundation.shape.RoundedCornerShape(7.dp))
                            .background(tag.second)
                            .padding(horizontal = 7.dp, vertical = 1.dp),
                    ) { BasicText(tag.first, style = Type.Label.copy(color = Color.White, fontSize = 10.sp)) }
                }
                BasicText(desc, style = Type.Small.copy(color = th.ink2))
            }
            Spacer(Modifier.width(8.dp))
            trailing()
        }
    }
}

@Composable
fun <T> Grid(items: List<T>, cols: Int, cell: @Composable (T) -> Unit) {
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        items.chunked(cols).forEach { row ->
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                row.forEach { Box(Modifier.weight(1f)) { cell(it) } }
                repeat(cols - row.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}

@Composable
private fun ThemeTile(name: String, bg: Brush, tag: String, on: Boolean, ink: Color = Ink.Ink, image: String? = null, dim: Boolean = false, onClick: () -> Unit) {
    val ctx = androidx.compose.ui.platform.LocalContext.current
    val imgId = remember(image) { if (image == null) 0 else ctx.resources.getIdentifier(image, "drawable", ctx.packageName) }
    Box(
        Modifier.fillMaxWidth().aspectRatio(0.9f).popIn(80)
            .clickable { onClick() }
            .paper(if (on) Styles.Green else Styles.Cream, 18.dp, 6.dp),
    ) {
        Column(Modifier.fillMaxSize().padding(start = 6.dp, end = 6.dp, top = 6.dp, bottom = 12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.fillMaxWidth().weight(1f).clip(RoundedCornerShape(12.dp)).background(bg).border(2.dp, Ink.Cream, RoundedCornerShape(12.dp)), contentAlignment = Alignment.Center) {
                if (imgId != 0) {
                    // real planet preview, name on a soft shade at the bottom; locked planets are dimmed
                    androidx.compose.foundation.Image(
                        androidx.compose.ui.res.painterResource(imgId), null, Modifier.fillMaxSize(),
                        contentScale = androidx.compose.ui.layout.ContentScale.Crop,
                        alpha = if (dim) 0.55f else 1f,
                    )
                    Box(Modifier.fillMaxSize().background(Brush.verticalGradient(0.5f to Color.Transparent, 1f to Color(0x99000000))))
                    OutlinedText(name, Type.Number.copy(fontSize = 12.sp), Ink.Cream, Ink.Ink, 1.5.dp, Modifier.align(Alignment.BottomCenter).padding(bottom = 5.dp, start = 3.dp, end = 3.dp))
                } else {
                    BasicText(name, style = Type.Number.copy(color = ink, fontSize = 13.sp, textAlign = TextAlign.Center), modifier = Modifier.padding(4.dp))
                }
            }
            Spacer(Modifier.height(4.dp))
            OutlinedText(tag, Type.Number.copy(fontSize = 13.sp), if (on) Ink.Cream else Ink.Ink, if (on) Styles.Green.outline else Ink.Ink, if (on) 1.5.dp else 0.dp)
        }
    }
}
