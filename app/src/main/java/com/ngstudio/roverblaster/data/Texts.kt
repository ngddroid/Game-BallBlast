package com.ngstudio.roverblaster.data

/** Fixed texts of the Godot menus/dialogs that belong to game logic (toasts, dialog bodies). */
object Texts {
    fun notEnough(currency: String): String =
        if (currency == "coins") "Win levels, finish quests and claim the Coin Factory to earn more coins."
        else "Gems come from bosses, quests, achievements and the daily gift."

    // garage / shop
    fun reachLevelToUnlock(level: Int, name: String) = "Reach Level $level to unlock $name"
    fun reachPlanetFirst(name: String, level: Int) = "Reach $name (Level $level) first"
    const val UNLOCKED_TITLE = "UNLOCKED!"
    fun unlockedEquipped(name: String) = "$name is yours and equipped."
    const val DEAL_TITLE = "DEAL!"
    fun dealUnlocked(name: String) = "$name unlocked. Equip it in the Garage."
    const val CANNON_STAR_UP = "Cannon star up! +6% damage"
    const val PLANET_THEMES_HINT = "Lock in your favourite battlefield backdrop."

    // rewards
    const val FREE_CHEST_TITLE = "FREE CHEST"
    fun nextFreeChest(hm: String) = "Next free chest in $hm"
    const val FACTORY_WORKING = "The Coin Factory is still working…"
    fun factoryCollected(coins: Long) = "+${Fmt.commas(coins)} coins from the factory!"
    const val GIFT_CLAIMED_TODAY = "Gift claimed today. See you tomorrow!"
    const val GIFT_COME_BACK = "Come back tomorrow for the next gift"
    const val DAILY_GIFT_TITLE = "DAILY GIFT"
    fun achievementGems(gems: Long) = "+$gems gems"
    fun achievementReached(name: String, tier: Int) = "Achievement: $name ${Achievements.TIER_NAMES[tier]}"

    // modes
    const val DAILY_LOCKED = "Daily Challenge unlocks at Level 12"
    const val DAILY_DONE = "Today's challenge is done. Come back tomorrow!"
    const val ENDLESS_LOCKED = "Endless Storm unlocks at Level 15"
    const val BOSSRUSH_LOCKED = "Boss Rush unlocks at Level 30"

    // route / unlock dialog
    fun unlockLevelTitle(level: Int) = "LEVEL $level"
    const val UNLOCK_WITH_AD = "Watch a short ad to unlock this level right now."
    fun finishLevelFirst(current: Int) = "Finish Level $current first to keep travelling the Star Route."
    fun playLevel(current: Int) = "PLAY LEVEL $current"
    fun levelUnlocked(level: Int) = "Level $level unlocked!"

    // profile
    fun playerLevel(level: Int) = "PLAYER LEVEL $level"
    fun reachPlayerLevel(level: Int) = "Reach player level $level to unlock"

    // settings
    const val RESET_TITLE = "RESET?"
    const val RESET_TEXT = "This erases ALL progress: levels, coins, gems and unlocks. This cannot be undone."
    const val RESET_YES = "RESET"
    const val RESET2_TITLE = "ARE YOU SURE?"
    const val RESET2_TEXT = "Last chance! Your whole journey will start again from Level 1."
    const val RESET2_YES = "ERASE"
    const val CREDITS_TITLE = "CREDITS"
    const val CREDITS_TEXT = "Rover Blaster: Cannon Pop\nGame design, art, sound and code made for this game.\n\nBuilt with Godot Engine (MIT license).\nFonts: Lilita One and Nunito (SIL Open Font License)."
    const val FOCUS_SUB = "Lift your finger to slow time instead of pausing"
    const val DMG_NUMBERS_SUB = "Show floating damage on hits"
    const val REDUCED_MOTION_SUB = "No screen shake or flashes"
    const val DEBUG_UNLOCK_HINT = "Debug: tap any locked level on the Route map to test the Watch-Ad unlock."

    // battle results (shown natively from Godot's "finished" event)
    const val REVIVE_TITLE = "REVIVE?"
    fun reviveProgress(percent: Int) = "Keep your progress: $percent% cleared!"
    fun upgradeTip(name: String) = "Tip: upgrade $name to hit harder!"

    // exit dialog
    const val EXIT_TITLE = "EXIT GAME?"
    const val EXIT_TEXT = "Leaving so soon? Zippy will miss blasting gloobs with you!"
    const val EXIT_STAY = "STAY"
    const val EXIT_YES = "EXIT"
}
