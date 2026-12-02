package com.ngstudio.roverblaster.data

import kotlin.math.min

/** A daily deal: a catalog item at 30% off ([price] = int(item.price * 0.7)). */
data class Deal(val group: Group, val item: CatalogItem, val price: Long, val owned: Boolean) {
    /** Shop card subtitle, e.g. "-30% today only · Cannon". */
    val subtitle: String get() = "-30% today only · " + group.key.replaceFirstChar { it.uppercase() }.removeSuffix("s")
}

/** Port of game/meta/deals.gd: three items at 30% off, rotating every UTC day (seed day * 977). */
class Deals internal constructor(private val g: GameData) {

    companion object {
        private val GROUPS = listOf(Group.CANNONS, Group.ROVERS, Group.PETS, Group.SUPERS, Group.TRAILS)

        /** The (group, item) picks for day `d` when the highest completed level is `highest`. */
        fun pick(d: Long, highest: Int): List<Pair<Group, CatalogItem>> {
            val pool = ArrayList<Pair<Group, CatalogItem>>()
            val reach = highest + 1
            for (grp in GROUPS) {
                for (it in Catalog.items(grp)) {
                    if (it.price <= 0) continue
                    if (reach < it.level) continue
                    pool.add(grp to it)
                }
            }
            if (pool.isEmpty()) return emptyList()
            val rng = GodotRandom()
            rng.seed = d * 977
            val out = ArrayList<Int>()
            var tries = 0
            while (out.size < min(3, pool.size) && tries < 50) {
                tries += 1
                val k = (rng.randi() % pool.size).toInt()
                if (k !in out) out.add(k)
            }
            return out.map { pool[it] }
        }

        fun dealPrice(item: CatalogItem): Long = (item.price.toDouble() * 0.7).toLong()
    }

    /** Deals.today(): today's deals (owned items are included, the shop shows them as OWNED). */
    fun today(): List<Deal> = pick(g.missions.today(), g.save.highestDone()).map { (grp, item) ->
        Deal(grp, item, dealPrice(item), g.catalog.owned(grp, item.id))
    }

    /** Shop deal purchase: buys at the deal price (does not equip). False when owned or not affordable. */
    fun buy(deal: Deal): Boolean = g.action {
        if (g.catalog.owned(deal.group, deal.item.id)) return@action false
        g.catalog.buy(deal.group, deal.item.copy(price = deal.price))
    }
}
