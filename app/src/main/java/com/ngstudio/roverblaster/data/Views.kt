package com.ngstudio.roverblaster.data

/**
 * Read-only snapshots for the native screens, with the same texts the Godot menus showed.
 * They are plain values: rebuild them after every [GameData] change (see GameData.version).
 */

/** Result of a menu action. [message]/[title] carry the toast or dialog text the Godot UI showed. */
sealed class ActionResult {
    /** Done. [loot] = coins/gems granted (claims, chests); [title]/[message] = dialog or toast text ("" if none). */
    data class Ok(val message: String = "", val loot: Loot? = null, val title: String = "") : ActionResult()

    /** Not enough coins or gems ("NOT ENOUGH" dialog). */
    data class NotEnough(val currency: String) : ActionResult() {
        val title: String get() = "NOT ENOUGH"
        val message: String get() = Texts.notEnough(currency)
    }

    /** Needs a higher level first; [message] is the toast. */
    data class Locked(val level: Int, val message: String) : ActionResult()

    /** Nothing to collect / timer still running / already claimed today; [message] is the toast. */
    data class NotReady(val message: String) : ActionResult()

    /** Upgrade or cannon stars at maximum. */
    data object Maxed : ActionResult()

    /** Unknown id, item not owned, already owned, already claimed... (the Godot UI had no button for it). */
    data object Invalid : ActionResult()

    /** Refused: a battle is running and Godot owns the save until [GameData.battleFinished]. */
    data object BattleRunning : ActionResult()

    val ok: Boolean get() = this is Ok
}

/** One level of the route map / level path. [starsMask]: 1 clear, 2 flawless, 4 speedy. */
data class LevelInfo(
    val level: Int,
    val done: Boolean,
    val open: Boolean,
    val starsMask: Int,
    val starCount: Int,
    val isBoss: Boolean,
    val planet: Int,
    val planetName: String,
    val tod: Int,
    val todName: String,
    /** Boss name for boss levels, else null. */
    val bossName: String?,
    val current: Boolean,
)

/** Garage upgrade card. */
data class UpgradeCard(
    val def: Upgrades.Def,
    val level: Int,
    val valueText: String,
    /** Value after the next level, null when maxed. */
    val nextValueText: String?,
    val maxed: Boolean,
    val cost: Long,
    val affordable: Boolean,
) {
    /** "Lv 3   4.3  →  5.0\nDamage per bolt". */
    val subtitle: String get() = "Lv $level   $valueText" + (if (nextValueText != null) "  →  $nextValueText" else "") + "\n" + def.desc
    /** "MAX" or the cost (UIKit.num). */
    val buttonText: String get() = if (maxed) "MAX" else Fmt.num(cost)
}

enum class ItemState { EQUIPPED, OWNED, LOCKED, BUYABLE }

/** Garage / shop item card (cannons, rovers, pets, supers, trails, planet themes, menu colours). */
data class ItemCard(
    val group: Group,
    val item: CatalogItem,
    val state: ItemState,
    /** Cannon stars (owned cannons), else 0. */
    val stars: Int,
    val affordable: Boolean,
    /** Cannon star-up price (coins, gems) when this is the equipped cannon below 5 stars, else null. */
    val starCost: Pair<Long, Long>?,
) {
    val owned: Boolean get() = state == ItemState.EQUIPPED || state == ItemState.OWNED
    val equipped: Boolean get() = state == ItemState.EQUIPPED

    /** Title as the garage shows it (owned cannons get their stars: "Blaster  ★★"). */
    val title: String get() = if (group == Group.CANNONS && owned) item.name + "  " + "★".repeat(stars) else item.name

    /** Garage subtitle (desc / perk); trails: "Changes the color of your bolts." */
    val subtitle: String get() = if (group == Group.TRAILS) "Changes the color of your bolts." else item.desc

    /** Button / tile label exactly like the Godot screen for this group. */
    val buttonText: String
        get() = when (group) {
            Group.TRAILS -> when (state) {
                ItemState.EQUIPPED -> "IN USE"
                ItemState.OWNED -> "USE"
                else -> Fmt.num(item.price)
            }
            Group.THEMES -> when (state) {
                ItemState.EQUIPPED -> "✓ ON"
                ItemState.OWNED -> "USE"
                ItemState.LOCKED -> "LV ${item.level}"
                ItemState.BUYABLE -> Fmt.num(item.price)
            }
            Group.UI_THEMES -> when (state) {
                ItemState.EQUIPPED -> "✓"
                ItemState.OWNED -> ""
                else -> Fmt.num(item.price)
            }
            else -> when (state) {
                ItemState.EQUIPPED -> "EQUIPPED"
                ItemState.OWNED -> "EQUIP"
                ItemState.LOCKED -> "LV ${item.level}"
                ItemState.BUYABLE -> Fmt.num(item.price)
            }
        }

    /** Cannon star button: "★ 6.6K". */
    val starButtonText: String? get() = starCost?.let { "★ " + Fmt.num(it.first) }
}

/** Shop free chest card. */
data class FreeChestInfo(val ready: Boolean, val secondsLeft: Long, val contents: Loot) {
    val title: String get() = "Wooden Chest"
    /** "Contains 240 coins + 1 gem". */
    val subtitle: String get() = "Contains ${Fmt.commas(contents.coins)} coins + ${contents.gems} gem"
    /** Shop button: "OPEN" or "3h 05m". */
    val buttonText: String get() = if (ready) "OPEN" else Fmt.hmShop(secondsLeft)
}

/** Shop Coin Factory card + rewards dialog row. */
data class FactoryInfo(val level: Int, val ratePerHour: Double, val amount: Long, val upgradeCost: Long, val canUpgrade: Boolean) {
    val title: String get() = "Coin Factory Lv $level"
    val subtitle: String get() = "Makes ${Fmt.num(ratePerHour)} coins per hour (up to 8 h). Upgrade: +25%"
    /** Rewards dialog: "120 coins waiting" (button green from 50). */
    val waitingText: String get() = "${Fmt.num(amount)} coins waiting"
    val claimReady: Boolean get() = amount >= 50
}

/** Shop gem exchange card. */
data class ExchangeInfo(val gems: Long, val coins: Long, val affordable: Boolean) {
    val title: String get() = "Gems → Coins"
    val subtitle: String get() = "Trade $gems gems for ${Fmt.commas(coins)} coins"
}

/** One row of the game modes dialog. */
data class ModeInfo(val mode: String, val title: String, val icon: String, val open: Boolean, val unlockLevel: Int, val openSubtitle: String) {
    /** Subtitle under the button ("Unlocks at Level 12" while locked). */
    val subtitle: String get() = if (open) openSubtitle else "Unlocks at Level $unlockLevel"
}

/** One node of the PLAY tab's level path (the current row of 10). */
data class PathNode(val level: Int, val done: Boolean, val current: Boolean, val boss: Boolean)

/** Everything the PLAY tab shows. */
data class PlayInfo(
    val level: Int,
    /** "LEVEL 24  ·  DAY" or "LEVEL 30  ·  BOSS". */
    val titleTop: String,
    /** Planet name, or the boss name on boss levels. */
    val titleName: String,
    val isBoss: Boolean,
    val path: List<PathNode>,
    /** "BOSS AT LEVEL 30". */
    val pathLabel: String,
    /** PLAY button sub text: "LEVEL 24". */
    val playSub: String,
    val modesHint: String,
    val modesBadge: Boolean,
    val tipKey: String,
    /** "POWER +1". */
    val tipTitle: String,
    /** "1.4K coins". */
    val tipSub: String,
    val tipCost: Long,
    val tipAffordable: Boolean,
    val rewardsHint: String,
    val rewardsBadge: Boolean,
)

/** Badge counts of the bottom tab bar and the PLAY tab tiles. */
data class Badges(val quests: Int, val shop: Int, val garage: Int, val modes: Boolean, val rewards: Boolean)

/** One row of the statistics panel. */
data class StatRow(val label: String, val value: String)

/** Settings values (see GameData.setSetting for the stored types). */
data class Settings(
    val music: Double,
    val sfx: Double,
    /** 0 off, 1 light, 2 strong. */
    val vibration: Int,
    /** "auto", "high" or "low". */
    val quality: String,
    /** 60 or 90. */
    val fps: Int,
    val focus: Boolean,
    val dmgNumbers: Boolean,
    val reducedMotion: Boolean,
    val language: String,
) {
    companion object {
        val VIBRATION_OPTIONS = listOf(0 to "OFF", 1 to "LIGHT", 2 to "STRONG")
        val QUALITY_OPTIONS = listOf("auto" to "AUTO", "high" to "HIGH", "low" to "LOW")
        val FPS_OPTIONS = listOf(60 to "60", 90 to "90")
    }
}

/** Daily gift claim: which day, what was granted. */
data class DailyGift(val day: Int, val reward: RewardSpec, val loot: Loot) {
    /** Reward dialog title: "DAY 3 GIFT". */
    val title: String get() = "DAY $day GIFT"
}
