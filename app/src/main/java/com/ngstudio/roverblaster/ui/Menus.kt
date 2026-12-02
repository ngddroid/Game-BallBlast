package com.ngstudio.roverblaster.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.BuildConfig
import com.ngstudio.roverblaster.ads.Ads
import com.ngstudio.roverblaster.bridge.BattleLink
import com.ngstudio.roverblaster.data.ActionResult
import com.ngstudio.roverblaster.data.Group
import com.ngstudio.roverblaster.data.Texts
import com.ngstudio.roverblaster.legal.LegalActivity
import com.ngstudio.roverblaster.ui.kit.Fmt
import com.ngstudio.roverblaster.ui.kit.PIcon
import com.ngstudio.roverblaster.ui.kit.PaperButton
import com.ngstudio.roverblaster.ui.kit.PaperDialog
import com.ngstudio.roverblaster.ui.kit.paper
import com.ngstudio.roverblaster.ui.screens.Buy
import com.ngstudio.roverblaster.ui.screens.ConfirmPopup
import com.ngstudio.roverblaster.ui.screens.ExitPopup
import com.ngstudio.roverblaster.ui.screens.GarageTab
import com.ngstudio.roverblaster.ui.screens.GearDetailPopup
import com.ngstudio.roverblaster.ui.screens.HomeScreen
import com.ngstudio.roverblaster.ui.screens.InfoPopup
import com.ngstudio.roverblaster.ui.screens.LockedLevelPopup
import com.ngstudio.roverblaster.ui.screens.ModeUi
import com.ngstudio.roverblaster.ui.screens.ModesPopup
import com.ngstudio.roverblaster.ui.screens.NotEnoughPopup
import com.ngstudio.roverblaster.ui.screens.OnboardingScreen
import com.ngstudio.roverblaster.ui.screens.ProfilePopup
import com.ngstudio.roverblaster.ui.screens.QuestsTab
import com.ngstudio.roverblaster.ui.screens.RewardPopup
import com.ngstudio.roverblaster.ui.screens.RewardRowUi
import com.ngstudio.roverblaster.ui.screens.RewardsPopup
import com.ngstudio.roverblaster.ui.screens.RouteTab
import com.ngstudio.roverblaster.ui.screens.SettingsScreen
import com.ngstudio.roverblaster.ui.screens.ShopTab
import com.ngstudio.roverblaster.ui.screens.SplashScreen
import com.ngstudio.roverblaster.ui.screens.StudioIntroScreen
import com.ngstudio.roverblaster.ui.theme.Ink
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.Styles
import com.ngstudio.roverblaster.ui.theme.Type

/** Every native menu: splash, onboarding, Home with its tabs, Settings, and the popups they open. */
@Composable
fun Menus(app: AppModel, version: Long) {
    val game = app.activity.game
    val a = remember(version) { GameAdapter(game) }
    val ctx = app.activity

    /** Shows the result of an action taken through [ad] (toasts, "not enough" popup). */
    fun handleWith(ad: GameAdapter, buy: Buy, name: String) {
        val a = ad
        when (buy) {
            Buy.OK -> {
                val msg = (a.lastResult as? ActionResult.Ok)?.message.orEmpty()
                if (msg.isNotEmpty()) app.toast(msg, "check")
            }
            Buy.NO_COINS -> app.popup = { NotEnoughPopup("coins", onShop = { app.closePopup(); app.route = Route.Home("shop") }, onClose = app::closePopup) }
            Buy.NO_GEMS -> app.popup = { NotEnoughPopup("gems", onShop = { app.closePopup(); app.route = Route.Home("shop") }, onClose = app::closePopup) }
            Buy.LOCKED -> app.toast((a.lastResult as? ActionResult.Locked)?.message ?: "Locked", "lock")
            Buy.NONE -> when (val r = a.lastResult) {
                is ActionResult.Ok -> app.toast(r.message.ifEmpty { "$name equipped" }, "check")
                is ActionResult.NotReady -> app.toast(r.message, "clock")
                is ActionResult.Maxed -> app.toast("Already at max!", "check")
                else -> {}
            }
        }
    }

    fun handle(buy: Buy, name: String) = handleWith(a, buy, name)

    fun reward(title: String, icon: String, res: ActionResult) {
        when (res) {
            is ActionResult.Ok -> {
                val loot = res.loot
                if (loot != null && (loot.coins > 0 || loot.gems > 0)) {
                    app.popup = { RewardPopup(res.title.ifEmpty { title }, icon, loot.coins, loot.gems, null, app::closePopup) }
                } else if (res.message.isNotEmpty()) app.toast(res.message, "check")
            }
            is ActionResult.NotReady -> app.toast(res.message, "clock")
            is ActionResult.NotEnough -> handle(if (res.currency == "gems") Buy.NO_GEMS else Buy.NO_COINS, "")
            else -> {}
        }
    }

    fun locked(level: Int) {
        app.popup = {
            LockedLevelPopup(level, game.currentLevel(), Ads.gateway.isAvailable,
                onWatchAd = {
                    app.watchAd("unlock_level") { ok ->
                        if (ok) {
                            game.unlockLevelByAd(level)
                            app.closePopup()
                            app.toast("Level $level unlocked!", "check")
                            app.startBattle("level", level)
                        }
                    }
                },
                onPlayOpen = { app.closePopup(); app.startBattle("level", game.currentLevel()) },
                onClose = app::closePopup)
        }
    }

    fun dailyGift() {
        app.popup = {
            val th = LocalMenuTheme.current
            PaperDialog("DAILY GIFT", Styles.Gold, onDismiss = app::closePopup) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    a.loginDays.forEachIndexed { i, d ->
                        Box(Modifier.weight(1f).height(70.dp).paper(if (d.today) Styles.Gold else if (d.claimed) Styles.Green else th.card, 10.dp, 4.dp)) {
                            Column(Modifier.fillMaxWidth().padding(top = 3.dp, bottom = 7.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                                BasicText("D${i + 1}", style = Type.Label.copy(color = if (d.today || d.claimed) Ink.Cream else th.ink2, fontSize = 9.sp))
                                PIcon(if (d.claimed) "check" else when (d.kind) { "gems" -> "gem"; "chest" -> "chest_gold"; else -> "coin" }, 24.dp)
                                BasicText(if (d.kind == "chest") "★" else Fmt.short(d.amount), style = Type.Number.copy(color = if (d.today || d.claimed) Ink.Cream else th.card.text, fontSize = 10.sp))
                            }
                        }
                    }
                }
                PaperButton("CLAIM", Styles.Green, Modifier.fillMaxWidth(0.7f), height = 60.dp, sound = "reward_claim") {
                    app.closePopup()
                    reward("DAILY GIFT", "gift", a.claimDailyGift())
                }
            }
        }
    }

    when (val r = app.route) {
        Route.StudioIntro -> StudioIntroScreen {
            app.route = Route.Splash
        }
        Route.Splash -> SplashScreen(ready = true) {
            game.ensureToday()
            app.route = if (game.onboardingDone()) Route.Home() else Route.Onboarding
            app.activity.audio.startMusic()
        }
        Route.Onboarding -> OnboardingScreen(
            onFinish = {
                game.completeOnboarding()
                app.startBattle("level", 1)
            },
            onBackFromFirst = { ctx.moveTaskToBack(true) },
        )
        is Route.Home -> {
            LaunchedEffect(Unit) {
                app.activity.audio.startMusic()
                if (!app.dailyGiftChecked) {
                    app.dailyGiftChecked = true
                    if (game.shouldShowDailyGiftPopup()) dailyGift()
                }
            }
            HomeScreen(
                d = a,
                tab = r.tab,
                onTab = { app.route = Route.Home(it) },
                onSettings = { app.route = Route.Settings },
//                onSettings = {
//                    // TODO: Remove temporary Crashlytics test crash
//                    throw RuntimeException("Test Crash")
//                },
                onProfile = {
                    app.popup = {
                        val av = remember(version) { game.avatars() }
                        ProfilePopup(game.playerLevel(), game.profileStatsLine(), game.avatarId(), av.filter { it.unlocked }.map { it.id }.toSet(),
                            emptyList(), onAvatar = { game.setAvatar(it) }, onClose = app::closePopup)
                    }
                },
                onPlay = { app.startBattle("level", game.currentLevel()) },
                onModes = {
                    app.popup = {
                        ModesPopup(game.modes().map { ModeUi(it.mode, it.title, it.icon, it.open, it.unlockLevel, it.openSubtitle) },
                            onPick = { m ->
                                when (val res = game.canStartMode(m.id)) {
                                    is ActionResult.Ok -> { app.closePopup(); app.startBattle(m.id, 0) }
                                    is ActionResult.NotReady -> app.toast(res.message, "lock")
                                    is ActionResult.Locked -> app.toast(res.message, "lock")
                                    else -> {}
                                }
                            }, onClose = app::closePopup)
                    }
                },
                onUpgrade = { handle(a.buyTipUpgrade(), a.upgradeTitle) },
                onRewards = {
                    app.popup = {
                        val rows = listOf(
                            RewardRowUi("gift", "DAILY GIFT", "calendar", game.loginIndex() >= 0, if (game.loginIndex() >= 0) "Ready to claim!" else "Claimed today"),
                            RewardRowUi("chest", "FREE CHEST", "chest_wood", a.freeChestReady, if (a.freeChestReady) "Open now!" else "Next in " + Fmt.hm(a.freeChestLeftSec)),
                            RewardRowUi("factory", "COIN FACTORY", "factory", a.factoryReady, a.factoryWaiting),
                        )
                        RewardsPopup(rows, onPick = { row ->
                            app.closePopup()
                            when (row.id) {
                                "gift" -> if (row.ready) dailyGift() else app.toast("Come back tomorrow for the next gift", "calendar")
                                "chest" -> reward("FREE CHEST", "chest_wood_open", a.openFreeChest())
                                else -> reward("COIN FACTORY", "factory", a.claimFactory())
                            }
                        }, onClose = app::closePopup)
                    }
                },
                onExit = {
                    app.popup = {
                        ExitPopup(
                            onExit = {
                                app.closePopup()
                                ctx.finish()
                            },
                            onClose = app::closePopup,
                        )
                    }
                },
            ) { tab ->
                when (tab) {
                    "shop" -> ShopTab(a, onOpenChest = { reward("FREE CHEST", "chest_wood_open", a.openFreeChest()) }, onResult = ::handle)
                    "garage" -> {
                        val tryGear: ((String, String) -> Unit)? = if (!Ads.gateway.isAvailable) null else { group, id ->
                            // one battle with an item you do not own yet, after a rewarded ad (debug unlocks permanently)
                            app.closePopup()
                            app.watchAd("try_gear") { ok ->
                                val grp = Group.of(group)
                                if (ok && BuildConfig.DEBUG && grp != null) {
                                    game.unlockItemByAd(grp, id)
                                    app.startBattle("level", game.currentLevel())
                                } else if (ok) {
                                    val slot = when (group) { "cannons" -> "cannon"; "rovers" -> "rover"; else -> "side" }
                                    app.startBattle("level", game.currentLevel(), mapOf(slot to id))
                                }
                            }
                        }
                        GarageTab(a, onResult = ::handle, onTry = tryGear, onDetail = { group, id ->
                            app.popup = {
                                // live: rebuilt from the save on every change (buy, equip, star up)
                                val v = rememberGameVersion(game)
                                val ad = remember(v) { GameAdapter(game) }
                                GearDetailPopup(group, id, ad, onResult = { b, n -> handleWith(ad, b, n) }, onTry = tryGear, onClose = app::closePopup)
                            }
                        })
                    }
                    "route" -> RouteTab(a, onPlay = { app.startBattle("level", it) }, onLocked = ::locked)
                    "quests" -> QuestsTab(a,
                        onClaimLogin = { reward("DAILY GIFT", "gift", a.claimDailyGift()) },
                        onGo = { app.route = Route.Home("play") },
                        onReward = { title, icon, coins, gems -> app.popup = { RewardPopup(title, icon, coins, gems, null, app::closePopup) } })
                }
            }
        }
        Route.Settings -> SettingsScreen(
            s = a,
            version = BuildConfig.VERSION_NAME,
            debug = BuildConfig.DEBUG,
            onBack = { app.route = Route.Home() },
            onLegal = { page -> ctx.startActivity(LegalActivity.intent(ctx, page)) },
            onCredits = {
                app.popup = {
                    InfoPopup(Texts.CREDITS_TITLE, "Rover Blaster: Cannon Pop\nGame design, art, sound and code made for this game.\n\nPlayground built with Godot Engine (MIT license).\nFonts: Fredoka and Nunito (SIL Open Font License).", "trophy", app::closePopup)
                }
            },
            onReset = {
                app.popup = {
                    ConfirmPopup(Texts.RESET_TITLE, Texts.RESET_TEXT, Texts.RESET_YES, onYes = {
                        app.popup = {
                            ConfirmPopup(Texts.RESET2_TITLE, Texts.RESET2_TEXT, Texts.RESET2_YES, onYes = {
                                game.resetProgress()
                                app.closePopup()
                                app.route = Route.Splash
                            }, onClose = app::closePopup)
                        }
                    }, onClose = app::closePopup)
                }
            },
            onDebugCoins = { game.debugAddCoins(); app.toast("+50,000 coins", "coin") },
            onDebugGems = { game.debugAddGems(); app.toast("+100 gems", "gem") },
            onDebugAutoplay = { BattleLink.autoplay = true; app.toast("Bot autoplay ON for battles", "rocket") },
            onAudio = { m, s ->
                app.activity.audio.musicVolume = m
                app.activity.audio.sfxVolume = s
            },
        )
        is Route.Battle -> {}
    }
}
