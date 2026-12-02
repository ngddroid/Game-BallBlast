package com.ngstudio.roverblaster.data

import java.io.File

/** Wall clock in unix seconds (UTC). Injectable for tests. */
fun interface GameClock {
    fun unixSeconds(): Double

    companion object {
        val SYSTEM = GameClock { System.currentTimeMillis() / 1000.0 }
    }
}

/** Called on the main thread after every committed change. */
fun interface GameDataListener {
    fun onGameDataChanged(version: Long, keys: Set<String>)
}

/**
 * The menu-side game state: the loaded save plus every menu rule ported from GDScript.
 *
 * Main thread only. Observe [version] / [addListener]; every action commits once (one version
 * bump, one listener call, and with [autoFlush] one atomic file write). Getters never notify;
 * the few getters that write the save like the GDScript does (today's missions, starting the
 * coin factory) only mark it dirty, and those writes go out with the next action or [flush].
 *
 * Battle handover: [prepareBattle] before Godot starts, [battleFinished] after it wrote the save.
 */
class GameData(
    /** Godot's user:// folder: `context.filesDir` on Android. */
    val dir: File,
    val clock: GameClock = GameClock.SYSTEM,
    /** Write the file after every action (Godot debounced by 1.5 s; native taps are rare). */
    var autoFlush: Boolean = true,
) {
    val save = SaveStore(dir)
    val catalog = Catalog(this)
    val upgrades = Upgrades(this)
    val missions = Missions(this)
    val achievements = Achievements(this)
    val rewards = Rewards(this)
    val deals = Deals(this)
    val daily = Daily(this)
    val endless = Endless(this)
    val bossRush = BossRush(this)
    val player = Player(this)

    /** Increases on every committed change (handy as a Compose state key). */
    var version: Long = 0L
        private set

    /** True between [prepareBattle] and [battleFinished]: Godot owns the file, actions are refused. */
    var battleRunning: Boolean = false
        private set

    private val listeners = ArrayList<GameDataListener>()

    @PublishedApi
    internal var depth = 0

    init {
        save.pendingKeys.clear()
    }

    fun addListener(l: GameDataListener) {
        if (l !in listeners) listeners.add(l)
    }

    fun removeListener(l: GameDataListener) {
        listeners.remove(l)
    }

    /** Runs a mutation; the outermost call commits (version, listeners, auto flush). */
    @PublishedApi
    internal inline fun <T> action(block: () -> T): T {
        depth++
        try {
            return block()
        } finally {
            depth--
            if (depth == 0) commit()
        }
    }

    @PublishedApi
    internal fun commit() {
        if (save.pendingKeys.isEmpty()) return
        val keys = LinkedHashSet(save.pendingKeys)
        save.pendingKeys.clear()
        version++
        if (autoFlush && save.dirty && !battleRunning) save.flush()
        for (l in listeners.toList()) l.onGameDataChanged(version, keys)
    }

    private inline fun guarded(block: () -> ActionResult): ActionResult =
        if (battleRunning) ActionResult.BattleRunning else action(block)

    // ================================================================ battle handover

    /**
     * Makes sure today's daily missions exist in the save (Missions.refresh). Godot's
     * Missions.track() regenerates missions when `daily.mission_day` is not today; since this
     * writes the identical missions (same seed, same PCG32), Godot finds them and keeps them.
     * Returns true when the missions were (re)generated.
     */
    fun ensureToday(): Boolean = action { missions.refresh() }

    /** Writes the save now (atomic, with backup). */
    fun flush(): Boolean = save.flush()

    /** Re-reads the file (e.g. after Godot wrote it). Unflushed in-memory changes are dropped. */
    fun reload() {
        save.reload()
        action { }
        save.pendingKeys.clear()
    }

    private var tiersBeforeBattle: Map<String, Int> = emptyMap()

    /** Call right before telling Godot to start: [ensureToday] + [flush], then locks the actions. */
    fun prepareBattle(): Boolean {
        ensureToday()
        val ok = save.flush()
        tiersBeforeBattle = Achievements.DEFS.associate { it.id to achievements.tier(it) }
        battleRunning = true
        return ok
    }

    /**
     * Call when Godot sent "finished"/"closed" (it flushed the file): reloads and unlocks.
     * Returns the achievement tiers reached during the battle (Godot's Achievements.check() already
     * stored them in `ach_seen` and toasted "Achievement: <name> <tier>"), for a native toast.
     */
    fun battleFinished(): List<Pair<AchievementDef, Int>> {
        battleRunning = false
        save.reload()
        save.pendingKeys.add("all")
        action { }
        val before = tiersBeforeBattle
        tiersBeforeBattle = emptyMap()
        if (before.isEmpty()) return emptyList()
        return Achievements.DEFS.mapNotNull { d ->
            val t = achievements.tier(d)
            if (t > (before[d.id] ?: 0)) d to t else null
        }
    }

    // ================================================================ basic reads

    fun coins(): Long = save.coins()
    fun gems(): Long = save.gems()
    fun xp(): Long = player.xp()
    fun playerLevel(): Int = player.level()
    fun playerLevelFraction(): Double = player.levelFraction()
    fun avatarId(): Int = player.avatarId()
    fun currentLevel(): Int = save.currentLevel()
    fun highestDone(): Int = save.highestDone()
    fun totalStars(): Int = save.totalStars()
    fun isDone(level: Int): Boolean = save.isDone(level)
    fun isOpen(level: Int): Boolean = save.isOpen(level)
    fun starsMask(level: Int): Int = save.starsMask(level)
    fun starCount(level: Int): Int = save.starCount(level)
    fun stat(key: String): Long = save.stat(key)
    fun flag(key: String): Boolean = save.flag(key)
    fun onboardingDone(): Boolean = save.flag("onboarding_done")
    fun loadout(): Loadout = player.loadout()
    fun dashUnlocked(): Boolean = player.dashUnlocked()
    fun bestEndlessWave(): Long = endless.bestWave()
    fun bestBossRush(): Long = bossRush.best()
    fun equipped(group: Group): String = catalog.equipped(group)
    fun owned(group: Group, id: String): Boolean = catalog.owned(group, id)
    fun uiTheme(): UiTheme = Catalog.uiTheme(Gd.str(Gd.dictAt(save.data, "equipped")["ui_theme"] ?: "sky"))

    fun level(l: Int): LevelInfo = LevelInfo(
        level = l, done = save.isDone(l), open = save.isOpen(l), starsMask = save.starsMask(l), starCount = save.starCount(l),
        isBoss = Difficulty.isBoss(l), planet = Difficulty.planet(l), planetName = Difficulty.planetName(l),
        tod = Difficulty.tod(l), todName = Difficulty.todName(l),
        bossName = if (Difficulty.isBoss(l)) Difficulty.bossName(l) else null, current = l == save.currentLevel(),
    )

    fun settings(): Settings = Settings(
        music = Gd.toDouble(save.setting("music", 0.8)),
        sfx = Gd.toDouble(save.setting("sfx", 0.9)),
        vibration = Gd.toInt(save.setting("vibration", 1L)),
        quality = Gd.str(save.setting("quality", "auto") ?: "auto"),
        fps = Gd.toInt(save.setting("fps", 60L)),
        focus = Gd.truthy(save.setting("focus", false)),
        dmgNumbers = Gd.truthy(save.setting("dmg_numbers", true)),
        reducedMotion = Gd.truthy(save.setting("reduced_motion", false)),
        language = Gd.str(save.setting("language", "en") ?: "en"),
    )

    // ================================================================ screens

    /** Bottom bar badges (home.gd TabBar2) and the PLAY tab tile badges. */
    fun badges(): Badges {
        val login = missions.loginIndex() >= 0
        val quests = missions.claimable() + achievements.claimableCount() + (if (login) 1 else 0)
        val chest = rewards.freeChestReady()
        return Badges(
            quests = quests,
            shop = if (chest) 1 else 0,
            garage = if (save.coins() >= upgrades.cost(upgrades.bestTip().key)) 1 else 0,
            modes = daily.unlocked() && !daily.doneToday(),
            rewards = rewardReady(),
        )
    }

    /** play_tab.gd _reward_ready(): gift ready, free chest ready or 50+ coins in the factory. */
    fun rewardReady(): Boolean = missions.loginIndex() >= 0 || rewards.freeChestReady() || rewards.factoryAmount() >= 50

    /** home.gd: open the daily gift popup on the PLAY tab when it is ready and level 1 is done. */
    fun shouldShowDailyGiftPopup(): Boolean = missions.loginIndex() >= 0 && save.highestDone() >= 1

    fun playTab(): PlayInfo {
        val lvl = save.currentLevel()
        val boss = Difficulty.isBoss(lvl)
        val first = (Difficulty.row(lvl) - 1) * 10 + 1
        val path = (0 until 10).map { i -> PathNode(first + i, save.isDone(first + i), first + i == lvl, i == 9) }
        val tip = upgrades.bestTip()
        val cost = upgrades.cost(tip.key)
        val modesHint = if (daily.unlocked() && !daily.doneToday()) "Daily ready!" else {
            val n = (if (daily.unlocked()) 1 else 0) + (if (endless.unlocked()) 1 else 0) + (if (bossRush.unlocked()) 1 else 0)
            "$n of 3 open"
        }
        val ready = rewardReady()
        return PlayInfo(
            level = lvl,
            titleTop = "LEVEL ${Fmt.commas(lvl)}  ·  " + (if (boss) "BOSS" else Difficulty.todName(lvl).uppercase()),
            titleName = if (boss) Difficulty.bossName(lvl) else Difficulty.planetName(lvl),
            isBoss = boss,
            path = path,
            pathLabel = "BOSS AT LEVEL ${Fmt.commas(first + 9)}",
            playSub = "LEVEL ${Fmt.commas(lvl)}",
            modesHint = modesHint,
            modesBadge = daily.unlocked() && !daily.doneToday(),
            tipKey = tip.key,
            tipTitle = tip.name.uppercase() + " +1",
            tipSub = Fmt.num(cost) + " coins",
            tipCost = cost,
            tipAffordable = save.coins() >= cost,
            rewardsHint = if (ready) "Ready!" else "Chest " + Fmt.hmPlay(rewards.freeChestLeft()),
            rewardsBadge = ready,
        )
    }

    /** The GAME MODES dialog rows (mode ids as Godot's battle "mode" param). */
    fun modes(): List<ModeInfo> = listOf(
        ModeInfo("daily", "DAILY CHALLENGE", "target", daily.unlocked(), Daily.UNLOCK_LEVEL,
            if (!daily.unlocked()) "" else if (daily.doneToday()) "Done today, come back tomorrow" else "A new hand-picked level every day"),
        ModeInfo("endless", "ENDLESS STORM", "flame", endless.unlocked(), Endless.UNLOCK_LEVEL, "How long can you last?"),
        ModeInfo("bossrush", "BOSS RUSH", "crown", bossRush.unlocked(), BossRush.UNLOCK_LEVEL, "Beat the bosses back to back"),
    )

    /** Whether a mode can start now (Ok) or the toast to show instead. Battles of these modes use level 0. */
    fun canStartMode(mode: String): ActionResult = when (mode) {
        "daily" -> if (!daily.unlocked()) ActionResult.NotReady(Texts.DAILY_LOCKED)
        else if (daily.doneToday()) ActionResult.NotReady(Texts.DAILY_DONE) else ActionResult.Ok()
        "endless" -> if (!endless.unlocked()) ActionResult.NotReady(Texts.ENDLESS_LOCKED) else ActionResult.Ok()
        "bossrush" -> if (!bossRush.unlocked()) ActionResult.NotReady(Texts.BOSSRUSH_LOCKED) else ActionResult.Ok()
        "level" -> ActionResult.Ok()
        else -> ActionResult.Invalid
    }

    fun upgradeCards(): List<UpgradeCard> = Upgrades.LIST.map { u ->
        val lv = upgrades.level(u.key)
        val maxed = upgrades.maxed(u.key)
        val cost = upgrades.cost(u.key)
        UpgradeCard(u, lv, Upgrades.valueText(u.key, lv), if (maxed) null else Upgrades.valueText(u.key, lv + 1), maxed, cost, save.coins() >= cost)
    }

    /**
     * Cards for a garage section (cannons, rovers, pets incl. "No pet", supers) or a shop list
     * (trails, planet themes, menu colours), in Godot's order with Godot's states.
     */
    fun items(group: Group): List<ItemCard> {
        val list = when (group) {
            Group.PETS -> listOf(Catalog.NO_PET) + Catalog.PETS
            Group.SIDES -> listOf(Catalog.NO_SIDE) + Catalog.SIDES
            else -> Catalog.items(group)
        }
        return list.map { itemCard(group, it) }
    }

    fun itemCard(group: Group, item: CatalogItem): ItemCard {
        val eqMap = Gd.dictAt(save.data, "equipped")
        val owned = when (group) {
            Group.PETS, Group.THEMES, Group.SIDES -> item.id == "" || catalog.owned(group, item.id)
            else -> catalog.owned(group, item.id)
        }
        val equipped = when (group) {
            Group.TRAILS -> (eqMap[group.slot] ?: "classic") == item.id
            Group.UI_THEMES -> (eqMap[group.slot] ?: "galaxy") == item.id
            else -> (eqMap[group.slot] ?: "") == item.id
        }
        val stars = if (group == Group.CANNONS && owned) catalog.cannonStars(item.id) else 0
        val lockable = group != Group.TRAILS && group != Group.UI_THEMES
        val state = when {
            equipped -> ItemState.EQUIPPED
            owned -> ItemState.OWNED
            lockable && save.highestDone() + 1 < item.level -> ItemState.LOCKED
            else -> ItemState.BUYABLE
        }
        val affordable = if (item.currency == "coins") save.coins() >= item.price else save.gems() >= item.price
        val starCost = if (group == Group.CANNONS && state == ItemState.EQUIPPED && stars < 5) Catalog.cannonStarCost(stars) else null
        return ItemCard(group, item, state, stars, affordable, starCost)
    }

    fun deals(): List<Deal> = deals.today()

    fun freeChest(): FreeChestInfo = FreeChestInfo(rewards.freeChestReady(), rewards.freeChestLeft(), rewards.chestContents("chest_wood"))

    fun factory(): FactoryInfo = FactoryInfo(
        rewards.factoryLevel(), rewards.factoryRate(), rewards.factoryAmount(), rewards.factoryUpgradeCost(),
        save.gems() >= rewards.factoryUpgradeCost(),
    )

    fun exchange(): ExchangeInfo = ExchangeInfo(Rewards.EXCHANGE_GEMS, rewards.exchangeCoins(), save.gems() >= Rewards.EXCHANGE_GEMS)

    /** Today's missions (generates them first if needed, like the Quests tab). */
    fun missions(): List<Mission> = missions.list()

    fun loginIndex(): Int = missions.loginIndex()

    fun loginTrack(): List<LoginTile> = missions.loginTrack()

    fun achievements(): List<AchievementView> = achievements.views()

    fun dailyChallenge(): Daily.Challenge = daily.challenge()

    fun avatars(): List<Avatar> = player.avatars()

    /** Quests tab STATISTICS panel rows. */
    fun stats(): List<StatRow> {
        val secs = save.stat("play_seconds")
        val acc = 100.0 * save.stat("hits").toDouble() / maxOf(1.0, save.stat("shots").toDouble() * 1.6)
        return listOf(
            StatRow("Levels won", Fmt.commas(save.stat("levels_won"))),
            StatRow("Highest level", Fmt.commas(save.highestDone())),
            StatRow("Stars", Fmt.commas(save.totalStars())),
            StatRow("Gloobs popped", Fmt.commas(save.stat("pops"))),
            StatRow("Bosses beaten", Fmt.commas(save.stat("bosses"))),
            StatRow("Perfect levels", Fmt.commas(save.stat("perfect"))),
            StatRow("Best Endless wave", endless.bestWave().toString()),
            StatRow("Best Boss Rush", bossRush.best().toString()),
            StatRow("Play time", Fmt.playTime(secs)),
            StatRow("Accuracy", "${minOf(100.0, acc).toInt()}%"),
        )
    }

    /** Profile dialog stats line. */
    fun profileStatsLine(): String =
        "Levels won: ${Fmt.commas(save.stat("levels_won"))}   ·   Stars: ${Fmt.commas(save.totalStars())}   ·   Bosses: ${Fmt.commas(save.stat("bosses"))}"

    // ================================================================ actions

    /** Garage upgrade / PLAY tab "next upgrade" tile. */
    fun buyUpgrade(key: String): ActionResult = guarded {
        if (Upgrades.def(key) == null) return@guarded ActionResult.Invalid
        when {
            upgrades.maxed(key) -> ActionResult.Maxed
            upgrades.buy(key) -> ActionResult.Ok()
            else -> ActionResult.NotEnough("coins")
        }
    }

    /**
     * Buys an item the way its screen does: garage items, trails, planet themes and menu colours
     * are equipped right after buying. Already owned -> just equips. Locked -> the toast text.
     */
    fun buy(group: Group, id: String): ActionResult = guarded {
        val item = Catalog.item(group, id) ?: return@guarded ActionResult.Invalid
        val card = itemCard(group, item)
        when (card.state) {
            ItemState.EQUIPPED -> ActionResult.Ok()
            ItemState.OWNED -> equipNow(group, id)
            ItemState.LOCKED -> ActionResult.Locked(item.level,
                if (group == Group.THEMES) Texts.reachPlanetFirst(item.name, item.level) else Texts.reachLevelToUnlock(item.level, item.name))
            ItemState.BUYABLE -> {
                if (!catalog.buy(group, item)) {
                    ActionResult.NotEnough(if (group == Group.THEMES || group == Group.UI_THEMES) "coins" else item.currency)
                } else {
                    setEquipped(group, id)
                    when (group) {
                        Group.CANNONS, Group.ROVERS, Group.PETS, Group.SUPERS, Group.SIDES ->
                            ActionResult.Ok(Texts.unlockedEquipped(item.name), title = Texts.UNLOCKED_TITLE)
                        else -> ActionResult.Ok()
                    }
                }
            }
        }
    }

    /** Equips an owned item ("" = no pet / follow the route). */
    fun equip(group: Group, id: String): ActionResult = guarded {
        val item = Catalog.item(group, id) ?: return@guarded ActionResult.Invalid
        val card = itemCard(group, item)
        if (!card.owned) ActionResult.Invalid else equipNow(group, id)
    }

    private fun equipNow(group: Group, id: String): ActionResult {
        setEquipped(group, id)
        return ActionResult.Ok()
    }

    private fun setEquipped(group: Group, id: String) {
        Gd.dictAt(save.data, "equipped")[group.slot] = id
        save.markDirty("equipped")
    }

    /** Garage cannon star-up (equipped cannon, below 5 stars): coins + gems, +6% damage per star. */
    fun starUpCannon(id: String): ActionResult = guarded {
        if (!catalog.owned(Group.CANNONS, id)) return@guarded ActionResult.Invalid
        val stars = catalog.cannonStars(id)
        if (stars >= 5) return@guarded ActionResult.Maxed
        val cost = Catalog.cannonStarCost(stars)
        if (save.coins() < cost.first) return@guarded ActionResult.NotEnough("coins")
        if (save.gems() < cost.second) return@guarded ActionResult.NotEnough("gems")
        save.spend("coins", cost.first)
        save.spend("gems", cost.second)
        Gd.dictAt(Gd.dictAt(save.data, "owned"), "cannons")[id] = (stars + 1).toLong()
        save.markDirty("owned")
        ActionResult.Ok(Texts.CANNON_STAR_UP)
    }

    /** Shop daily deal (not equipped, like the Godot shop). */
    fun buyDeal(deal: Deal): ActionResult = guarded {
        when {
            catalog.owned(deal.group, deal.item.id) -> ActionResult.Invalid
            deals.buy(deal) -> ActionResult.Ok(Texts.dealUnlocked(deal.item.name), title = Texts.DEAL_TITLE)
            else -> ActionResult.NotEnough(deal.item.currency)
        }
    }

    /** Free wooden chest (every 4 h). Not ready -> toast with the shop timer format. */
    fun openFreeChest(): ActionResult = guarded {
        val loot = rewards.openFreeChest()
        if (loot == null) ActionResult.NotReady(Texts.nextFreeChest(Fmt.hmShop(rewards.freeChestLeft())))
        else ActionResult.Ok(loot = loot, title = Texts.FREE_CHEST_TITLE)
    }

    fun claimFactory(): ActionResult = guarded {
        val a = rewards.factoryClaim()
        if (a <= 0) ActionResult.NotReady(Texts.FACTORY_WORKING) else ActionResult.Ok(Texts.factoryCollected(a), Loot(a, 0))
    }

    fun upgradeFactory(): ActionResult = guarded {
        if (rewards.upgradeFactory()) ActionResult.Ok() else ActionResult.NotEnough("gems")
    }

    /** Shop exchange: 10 gems for coins. */
    fun exchangeGems(): ActionResult = guarded {
        val coins = rewards.exchangeCoins()
        if (rewards.exchangeGems()) ActionResult.Ok(loot = Loot(coins, 0)) else ActionResult.NotEnough("gems")
    }

    /** Daily login gift. [ActionResult.Ok.loot] holds what was granted (chest = gold chest contents). */
    fun claimDailyGift(): ActionResult = guarded {
        val idx = missions.loginIndex()
        if (idx < 0) return@guarded ActionResult.NotReady(Texts.GIFT_CLAIMED_TODAY)
        val got = missions.claimLogin() ?: return@guarded ActionResult.NotReady(Texts.GIFT_CLAIMED_TODAY)
        val loot = when (got.kind) {
            "coins" -> Loot(got.amount, 0)
            "gems" -> Loot(0, got.amount)
            else -> rewards.chestContents("chest_gold")
        }
        ActionResult.Ok(loot = loot, title = DailyGift(idx + 1, got, loot).title)
    }

    fun claimMission(index: Int): ActionResult = guarded {
        val spec = missions.claim(index) ?: return@guarded ActionResult.Invalid
        ActionResult.Ok("+${Fmt.commas(spec.amount)} ${spec.kind}",
            if (spec.kind == "coins") Loot(spec.amount, 0) else Loot(0, spec.amount))
    }

    fun claimAchievement(id: String): ActionResult = guarded {
        val def = Achievements.def(id) ?: return@guarded ActionResult.Invalid
        if (achievements.tier(def) <= achievements.claimed(def)) return@guarded ActionResult.Invalid
        val gems = achievements.claim(def)
        ActionResult.Ok(Texts.achievementGems(gems), Loot(0, gems))
    }

    /** Profile avatar (1..8, unlocked by player level). */
    fun setAvatar(id: Int): ActionResult = guarded {
        if (id !in 1..Player.AVATAR_COUNT) return@guarded ActionResult.Invalid
        val need = Player.avatarUnlockLevel(id)
        if (player.level() < need) return@guarded ActionResult.Locked(need, Texts.reachPlayerLevel(need))
        Gd.dictAt(save.data, "equipped")["avatar"] = id.toLong()
        save.markDirty("equipped")
        ActionResult.Ok()
    }

    /**
     * Raw setting write, stored with the GDScript types: music/sfx Double 0..1, vibration Int
     * (0/1/2), quality "auto"/"high"/"low", fps Int (60/90), focus/dmg_numbers/reduced_motion Boolean.
     */
    fun setSetting(key: String, value: Any?): ActionResult = guarded {
        val v: Any? = when (value) {
            is Int -> value.toLong()
            is Float -> value.toDouble()
            else -> value
        }
        save.setSetting(key, v)
        ActionResult.Ok()
    }

    fun setMusic(v: Double) = setSetting("music", v)
    fun setSfx(v: Double) = setSetting("sfx", v)
    fun setVibration(level: Int) = setSetting("vibration", level)
    fun setQuality(q: String) = setSetting("quality", q)
    fun setFps(fps: Int) = setSetting("fps", fps)
    fun setFocus(on: Boolean) = setSetting("focus", on)
    fun setDmgNumbers(on: Boolean) = setSetting("dmg_numbers", on)
    fun setReducedMotion(on: Boolean) = setSetting("reduced_motion", on)

    /** Pause-menu style toggle (music/sfx: 0.0 <-> 0.85, vibration: 0 <-> 1). */
    fun toggleQuickSetting(key: String): ActionResult {
        val on = Gd.toDouble(save.setting(key, 1.0)) > 0.0
        return if (key == "vibration") setSetting(key, if (on) 0 else 1) else setSetting(key, if (on) 0.0 else 0.85)
    }

    fun setFlag(key: String, value: Boolean = true): ActionResult = guarded {
        save.setFlag(key, value)
        ActionResult.Ok()
    }

    /** Onboarding finished: set_flag("onboarding_done") + flush. */
    fun completeOnboarding(): ActionResult = guarded {
        save.setFlag("onboarding_done")
        save.flush()
        ActionResult.Ok()
    }

    /** Watch-ad unlock of a locked route level (Dialogs.unlock_level): unlock + flush. */
    fun unlockLevelByAd(level: Int): ActionResult = guarded {
        if (level !in 1..SaveStore.MAX_LEVEL) return@guarded ActionResult.Invalid
        save.unlock(level)
        save.flush()
        ActionResult.Ok(Texts.levelUnlocked(level))
    }

    /** Debug-only watch-ad unlock of a garage item: grants ownership, equips it, and flushes. */
    fun unlockItemByAd(group: Group, id: String): ActionResult = guarded {
        val item = Catalog.item(group, id) ?: return@guarded ActionResult.Invalid
        if (id.isEmpty()) return@guarded ActionResult.Invalid
        catalog.grant(group, id)
        setEquipped(group, id)
        save.flush()
        ActionResult.Ok(Texts.unlockedEquipped(item.name), title = Texts.UNLOCKED_TITLE)
    }

    /** Settings RESET PROGRESS (after both confirmations): Save.reset_all(). */
    fun resetProgress(): ActionResult = guarded {
        save.resetAll()
        ActionResult.Ok()
    }

    /** Debug tools: "+50K COINS". */
    fun debugAddCoins(n: Long = 50000): ActionResult = guarded {
        save.addCoins(n)
        ActionResult.Ok("+${Fmt.commas(n)} coins")
    }

    /** Debug tools: "+100 GEMS". */
    fun debugAddGems(n: Long = 100): ActionResult = guarded {
        save.addGems(n)
        ActionResult.Ok("+$n gems")
    }
}
