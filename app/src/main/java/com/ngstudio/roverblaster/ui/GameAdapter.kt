package com.ngstudio.roverblaster.ui

import androidx.compose.ui.graphics.Color
import com.ngstudio.roverblaster.data.ActionResult
import com.ngstudio.roverblaster.data.GameData
import com.ngstudio.roverblaster.data.Group
import com.ngstudio.roverblaster.data.ItemState
import com.ngstudio.roverblaster.ui.screens.AchievementUi
import com.ngstudio.roverblaster.ui.screens.Buy
import com.ngstudio.roverblaster.ui.screens.DealUi
import com.ngstudio.roverblaster.ui.screens.GarageData
import com.ngstudio.roverblaster.ui.screens.GearUi
import com.ngstudio.roverblaster.ui.screens.HomeData
import com.ngstudio.roverblaster.ui.screens.LoginDayUi
import com.ngstudio.roverblaster.ui.screens.MenuThemeUi
import com.ngstudio.roverblaster.ui.screens.MissionUi
import com.ngstudio.roverblaster.ui.screens.PlanetThemeUi
import com.ngstudio.roverblaster.ui.screens.QuestsData
import com.ngstudio.roverblaster.ui.screens.SettingsAccess
import com.ngstudio.roverblaster.ui.screens.ShopData
import com.ngstudio.roverblaster.ui.screens.TrailUi
import com.ngstudio.roverblaster.ui.screens.UpgradeUi

/**
 * Maps the data layer's snapshots onto what each native screen needs, and screen actions onto [GameData] calls.
 * One instance per data version: the composition rebuilds it when the save changes.
 */
class GameAdapter(val game: GameData) : HomeData, ShopData, GarageData, QuestsData, SettingsAccess {
    /** The last action's full result (for toasts and dialog texts). */
    var lastResult: ActionResult? = null
        private set

    private fun r(res: ActionResult): Buy {
        lastResult = res
        return when (res) {
            is ActionResult.Ok -> Buy.OK
            is ActionResult.NotEnough -> if (res.currency == "gems") Buy.NO_GEMS else Buy.NO_COINS
            is ActionResult.Locked -> Buy.LOCKED
            else -> Buy.NONE
        }
    }

    private val play by lazy { game.playTab() }
    private val badgeInfo by lazy { game.badges() }
    private val loadout by lazy { game.loadout() }

    // ------------------------------------------------------------ Home
    override val coins get() = game.coins()
    override val gems get() = game.gems()
    override val avatar get() = game.avatarId()
    override val playerLevel get() = game.playerLevel()
    override val xpFrac get() = game.playerLevelFraction().toFloat()
    override val currentLevel get() = game.currentLevel()
    override val rover get() = loadout.rover
    override val cannon get() = loadout.weapon
    override val side get() = loadout.side
    override fun isDone(level: Int) = game.isDone(level)
    override fun isOpen(level: Int) = game.isOpen(level)
    override fun stars(level: Int) = game.starCount(level)
    override fun planetName(level: Int) = game.level(level).planetName
    override fun todName(level: Int) = game.level(level).todName
    override fun isBoss(level: Int) = game.level(level).isBoss
    override fun bossName(level: Int) = game.level(level).bossName ?: "Boss"
    override val modesHint get() = play.modesHint
    override val modesBadge get() = play.modesBadge
    override val upgradeTitle get() = play.tipTitle
    override val upgradeCost get() = play.tipCost
    override val upgradeAffordable get() = play.tipAffordable
    override val rewardsHint get() = play.rewardsHint
    override val rewardsBadge get() = play.rewardsBadge
    override fun badge(tab: String) = when (tab) {
        "quests" -> badgeInfo.quests
        "shop" -> badgeInfo.shop
        "garage" -> badgeInfo.garage
        else -> 0
    }
    fun buyTipUpgrade(): Buy = r(game.buyUpgrade(play.tipKey))

    // ------------------------------------------------------------ Shop
    private val chest by lazy { game.freeChest() }
    private val dealList by lazy { game.deals() }
    private val factoryInfo by lazy { game.factory() }
    override val freeChestReady get() = chest.ready
    override val freeChestLeftSec get() = chest.secondsLeft
    override val freeChestCoins get() = chest.contents.coins
    override val freeChestGems get() = chest.contents.gems
    override val deals: List<DealUi>
        get() = dealList.map { d ->
            // cannons, rovers and pets show their own sprite (like the Garage); other groups their group icon
            val (icon, prefix) = when (d.group) {
                Group.CANNONS -> d.item.id to "pc_"
                Group.ROVERS -> "${d.item.id}_body" to "pr_"
                Group.PETS -> d.item.id to "pp_"
                else -> groupIcon(d.group) to "pi_"
            }
            DealUi(d.item.name, icon, d.group.key.replaceFirstChar { it.uppercase() }, d.item.currency, d.price, d.owned, prefix)
        }
    override val planetThemes: List<PlanetThemeUi>
        get() = game.items(Group.THEMES).map { c ->
            PlanetThemeUi(c.item.id, c.item.name, c.item.level, c.item.price, c.owned, c.equipped, c.state == ItemState.LOCKED, hex(c.item.color, Color(0xFFFFC23D)),
                image = if (c.item.planet >= 0) "pb_planet_${c.item.planet}" else null)
        }
    override val menuThemes: List<MenuThemeUi>
        get() = game.items(Group.UI_THEMES).map { c -> MenuThemeUi(c.item.id, c.item.name, c.item.price, c.owned, c.equipped) }
    override val trails: List<TrailUi>
        get() = game.items(Group.TRAILS).map { c ->
            TrailUi(c.item.id, c.item.name, hex(c.item.color, Color(0xFF5FE8FF)), c.item.currency, c.item.price, c.owned, c.equipped)
        }
    override val coinsFor10Gems get() = game.exchange().coins
    override val factoryLevel get() = factoryInfo.level
    override val factoryRatePerHour get() = factoryInfo.ratePerHour.toLong()
    override val factoryUpgradeGems get() = factoryInfo.upgradeCost
    override fun buyDeal(i: Int): Buy = dealList.getOrNull(i)?.let { r(game.buyDeal(it)) } ?: Buy.NONE
    override fun pickPlanetTheme(id: String) = pick(Group.THEMES, id)
    override fun pickMenuTheme(id: String) = pick(Group.UI_THEMES, id)
    override fun pickTrail(id: String) = pick(Group.TRAILS, id)
    override fun exchange(): Buy = r(game.exchangeGems())
    override fun upgradeFactory(): Buy = r(game.upgradeFactory())

    private fun pick(group: Group, id: String): Buy {
        val owned = id == "" || game.owned(group, id)
        return r(if (owned) game.equip(group, id) else game.buy(group, id))
    }

    fun openFreeChest() = game.openFreeChest().also { lastResult = it }
    fun claimFactory() = game.claimFactory().also { lastResult = it }
    fun claimDailyGift() = game.claimDailyGift().also { lastResult = it }
    val factoryReady get() = factoryInfo.claimReady
    val factoryWaiting get() = factoryInfo.waitingText
    val chestButton get() = chest.buttonText

    // ------------------------------------------------------------ Garage
    override val firepower get() = loadout.firepowerText.substringAfter("FIREPOWER").trim()
    override val upgrades: List<UpgradeUi>
        get() = game.upgradeCards().map { u ->
            UpgradeUi(u.def.key, u.def.name, u.def.icon, u.level, u.valueText, u.nextValueText ?: "", u.def.desc, u.maxed, u.cost)
        }
    override val cannons get() = gear(Group.CANNONS)
    override val rovers get() = gear(Group.ROVERS)
    override val pets get() = gear(Group.PETS)
    override val supers get() = gear(Group.SUPERS)
    override val sides get() = gear(Group.SIDES)
    override fun buyUpgrade(key: String): Buy = r(game.buyUpgrade(key))
    override fun equip(group: String, id: String) {
        Group.of(group)?.let { r(game.equip(it, id)) }
    }
    override fun buy(group: String, id: String): Buy = Group.of(group)?.let { r(game.buy(it, id)) } ?: Buy.NONE
    override fun starUp(id: String): Buy = r(game.starUpCannon(id))

    private fun gear(group: Group): List<GearUi> = game.items(group).map { c ->
        GearUi(
            c.item.id, c.title, c.subtitle, c.item.level, c.item.currency, c.item.price, c.owned, c.equipped, c.state == ItemState.LOCKED,
            c.stars, c.starCost?.first ?: 0L, rarity = c.item.rarity,
        )
    }

    // ------------------------------------------------------------ Quests
    private val missionList by lazy { game.missions() }
    private val achList by lazy { game.achievements() }
    override val loginDays: List<LoginDayUi>
        get() = game.loginTrack().map { LoginDayUi(it.reward.kind, it.reward.amount, it.got, it.now) }
    override val loginClaimable get() = game.loginIndex()
    override val missions: List<MissionUi>
        get() = missionList.map { MissionUi(it.text, it.progress, it.goal, it.reward.kind, it.reward.amount, it.claimed) }
    override val achievements: List<AchievementUi>
        get() = achList.map { AchievementUi(it.def.name, it.def.icon, it.tier, it.value, it.nextGoal, it.claimGems) }
    override val stats: List<Pair<String, String>> get() = game.stats().map { it.label to it.value }
    override fun claimMission(i: Int): Pair<String, Long>? {
        val m = missionList.getOrNull(i) ?: return null
        val res = game.claimMission(m.index)
        lastResult = res
        return if (res is ActionResult.Ok) m.reward.kind to m.reward.amount else null
    }
    override fun claimAchievement(i: Int): Long {
        val a = achList.getOrNull(i) ?: return 0
        val res = game.claimAchievement(a.def.id)
        lastResult = res
        return if (res is ActionResult.Ok) a.claimGems else 0
    }

    // ------------------------------------------------------------ Settings
    private val settingsInfo by lazy { game.settings() }
    override fun float(key: String, d: Float) = when (key) {
        "music" -> settingsInfo.music.toFloat()
        "sfx" -> settingsInfo.sfx.toFloat()
        else -> d
    }
    override fun int(key: String, d: Int) = when (key) {
        "vibration" -> settingsInfo.vibration
        "fps" -> settingsInfo.fps
        else -> d
    }
    override fun bool(key: String, d: Boolean) = when (key) {
        "focus" -> settingsInfo.focus
        "dmg_numbers" -> settingsInfo.dmgNumbers
        "reduced_motion" -> settingsInfo.reducedMotion
        else -> d
    }
    override fun string(key: String, d: String) = if (key == "quality") settingsInfo.quality else d
    override fun set(key: String, value: Any) {
        val v: Any = if (value is Float) value.toDouble() else value
        lastResult = game.setSetting(key, v)
        if (key == "fps") com.ngstudio.roverblaster.platform.FrameRate.request((v as? Number)?.toInt() ?: 60)
    }

    companion object {
        fun groupIcon(g: Group) = when (g) {
            Group.CANNONS -> "target"
            Group.ROVERS -> "garage"
            Group.PETS -> "paw"
            Group.SUPERS -> "lightning"
            Group.TRAILS -> "trail"
            else -> "gift"
        }

        fun hex(s: String, d: Color): Color = runCatching {
            if (s.isBlank()) d else Color(android.graphics.Color.parseColor(if (s.startsWith("#")) s else "#$s"))
        }.getOrDefault(d)
    }
}
