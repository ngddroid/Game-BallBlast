package com.ngstudio.blobfall.data

import kotlin.math.pow

/** Save groups under `owned` and the matching `equipped` slot. */
enum class Group(val key: String, val slot: String) {
    CANNONS("cannons", "cannon"),
    ROVERS("rovers", "rover"),
    PETS("pets", "pet"),
    SUPERS("supers", "super"),
    TRAILS("trails", "trail"),
    THEMES("themes", "theme"),
    UI_THEMES("ui_themes", "ui_theme");

    companion object {
        fun of(key: String): Group? = entries.firstOrNull { it.key == key || it.slot == key }
    }
}

/**
 * One unlockable. `desc` holds the description (or the rover perk), `level` is the unlock level
 * (1 when the GDScript item has none), `currency` is "coins" or "gems".
 */
data class CatalogItem(
    val id: String,
    val name: String,
    val desc: String = "",
    val level: Int = 1,
    val price: Long = 0,
    val currency: String = "coins",
    /** Trails: "#RRGGBB" or "rainbow". */
    val color: String = "",
    /** Planet themes: planet index, -1 for "Follow the Route". */
    val planet: Int = -1,
) {
    val perk: String get() = desc
}

/** A menu colour theme (UIKit.THEMES). Colours are "#RRGGBB". */
data class UiTheme(
    val id: String,
    val name: String,
    val light: Boolean,
    val bg: List<String>,
    val ink: String,
    val ink2: String,
    val bar: String,
    val accent: String,
    val price: Long,
)

/** Port of game/meta/catalog.gd (+ UIKit.THEMES). Prices in coins unless `currency` is "gems". */
class Catalog internal constructor(private val g: GameData) {

    companion object {
        val CANNONS = listOf(
            CatalogItem("blaster", "Blaster", "Straight glowing bolts. Extra streams as Fire Rate grows.", 1, 0),
            CatalogItem("twin_spread", "Twin Spread", "A fan of bolts that covers more sky.", 20, 2500),
            CatalogItem("pulse_laser", "Pulse Laser", "A continuous beam that never misses what it touches.", 40, 8000),
            CatalogItem("ricochet", "Ricochet Discs", "Heavy discs bounce off the walls and pierce.", 70, 20000),
            CatalogItem("rocket_pod", "Rocket Pod", "Homing rockets with a splash.", 120, 55000),
        )
        val ROVERS = listOf(
            CatalogItem("classic_zip", "Classic Zip", "Zippy's trusty ride", 1, 0),
            CatalogItem("monster_wheels", "Monster Wheels", "+1 heart", 15, 3000),
            CatalogItem("hover_tank", "Hover Tank", "Faster dash recharge", 30, 9000),
            CatalogItem("candy_cart", "Candy Cart", "+10% coins", 50, 14000),
            CatalogItem("steam_crawler", "Steam Crawler", "+15% Super charge", 80, 26000),
            CatalogItem("star_shuttle", "Star Shuttle", "Bigger magnet", 100, 60, "gems"),
        )
        val PETS = listOf(
            CatalogItem("spark", "Spark", "Firefly bot: fires homing sparks.", 25, 5000),
            CatalogItem("orbi", "Orbi", "Mini UFO: pulls coins and capsules to you.", 35, 9000),
            CatalogItem("buzz", "Buzz", "Bee-bot: slows Gloobs near the ground.", 60, 18000),
            CatalogItem("shelly", "Shelly", "Space turtle: a free shield every 20 s.", 90, 60, "gems"),
        )
        /** The garage's "No pet" card (id ""). */
        val NO_PET = CatalogItem("", "No pet", "Travel light.", 1, 0)
        val SUPERS = listOf(
            CatalogItem("mega_beam", "Mega Beam", "A huge piercing beam for 2 seconds.", 1, 0),
            CatalogItem("freeze_nova", "Freeze Nova", "Stops every Gloob for 3 seconds.", 30, 7000),
            CatalogItem("meteor_call", "Meteor Call", "Six homing meteors rain down.", 80, 20000),
        )
        val TRAILS = listOf(
            CatalogItem("classic", "Classic", color = "#5FE8FF", price = 0),
            CatalogItem("rose", "Rose", color = "#F27BAA", price = 2000),
            CatalogItem("sun", "Sunburst", color = "#FFC23D", price = 4000),
            CatalogItem("lime", "Lime", color = "#9CF56A", price = 6000),
            CatalogItem("rainbow", "Rainbow", color = "rainbow", price = 30, currency = "gems"),
        )
        /** UIKit.THEMES, in the same order. */
        val UI_THEME_LIST = listOf(
            UiTheme("sky", "Meadow", true, listOf("#FFE7C2", "#FFD6AE", "#FFBE95"), "#2B2340", "#7A6C82", "#FFF8EC", "#FF6B5B", 0),
            UiTheme("galaxy", "Night Paper", false, listOf("#26224A", "#332D63", "#4A4180"), "#FFF8EC", "#CFC6EA", "#3B3466", "#FFC23D", 1500),
            UiTheme("candy", "Bubblegum", true, listOf("#FFE6F0", "#FFD0E2", "#FFB3CF"), "#4A1F3A", "#8E5C78", "#FFF8EC", "#F27BAA", 2500),
            UiTheme("ocean", "Seaside", true, listOf("#E2F6FF", "#C3EAFA", "#9FD8F0"), "#173A52", "#4E7189", "#FFF8EC", "#2F7FBF", 4000),
            UiTheme("lava", "Ember", false, listOf("#3A1520", "#55202A", "#7A2E35"), "#FFF1E6", "#F2C9BE", "#6E2E35", "#FF9F43", 6000),
            UiTheme("mint", "Mint Leaf", true, listOf("#EEFFF6", "#D2F7E6", "#AFEDD3"), "#173F36", "#4C7A6E", "#FFF8EC", "#1FA39A", 6000),
        )

        /** Catalog.planet_themes(): "Follow the Route" plus one theme per planet. */
        val PLANET_THEMES: List<CatalogItem> = buildList {
            add(CatalogItem("", "Follow the Route", price = 0, planet = -1))
            for (i in 0 until 8) {
                add(CatalogItem("planet_$i", Difficulty.PLANETS[i], price = 1500L + i * 1000L, planet = i, level = i * 50 + 1))
            }
        }

        /** Catalog.ui_themes() as catalog items (id, name, price). */
        val UI_THEMES: List<CatalogItem> = UI_THEME_LIST.map { CatalogItem(it.id, it.name, price = it.price) }

        fun items(group: Group): List<CatalogItem> = when (group) {
            Group.CANNONS -> CANNONS
            Group.ROVERS -> ROVERS
            Group.PETS -> PETS
            Group.SUPERS -> SUPERS
            Group.TRAILS -> TRAILS
            Group.THEMES -> PLANET_THEMES
            Group.UI_THEMES -> UI_THEMES
        }

        fun item(group: Group, id: String): CatalogItem? =
            if (group == Group.PETS && id == "") NO_PET else items(group).firstOrNull { it.id == id }

        fun uiTheme(id: String): UiTheme = UI_THEME_LIST.firstOrNull { it.id == id } ?: UI_THEME_LIST[0]

        /** [coins, gems] to go from `stars` to stars+1. */
        fun cannonStarCost(stars: Int): Pair<Long, Long> = Pair((3000 * 2.2.pow(stars - 1)).toLong(), 3L * stars)
    }

    /** Catalog.owned(group, id): dictionary groups (cannons) check keys, array groups check membership. */
    fun owned(group: Group, id: String): Boolean {
        val o = Gd.dictAt(g.save.data, "owned")[group.key]
        if (o is Map<*, *>) return o.containsKey(id)
        if (o is List<*>) return o.any { Gd.eq(it, id) }
        return false
    }

    /** Catalog.buy(group, item): spends the price and adds the item (no level check, no equip). */
    fun buy(group: Group, item: CatalogItem): Boolean = g.action {
        if (!g.save.spend(item.currency, item.price)) return@action false
        val owned = Gd.dictAt(g.save.data, "owned")
        val o = owned[group.key]
        if (o is MutableMap<*, *>) {
            @Suppress("UNCHECKED_CAST")
            (o as Dict)[item.id] = 1L
        } else {
            Gd.listAt(owned, group.key).add(item.id)
        }
        g.save.markDirty("owned")
        true
    }

    /** Stars of an owned cannon (1..5). */
    fun cannonStars(id: String): Int = Gd.toInt(Gd.dictAt(Gd.dictAt(g.save.data, "owned"), "cannons")[id] ?: 1L)

    fun equipped(group: Group): String = Gd.str(Gd.dictAt(g.save.data, "equipped")[group.slot] ?: "")
}
