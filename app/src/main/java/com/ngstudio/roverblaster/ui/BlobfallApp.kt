package com.ngstudio.roverblaster.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import com.ngstudio.roverblaster.MainActivity
import com.ngstudio.roverblaster.ads.Ads
import com.ngstudio.roverblaster.bridge.BattleLink
import com.ngstudio.roverblaster.firebase.FirebaseAnalyticsTracker
import com.ngstudio.roverblaster.firebase.FirebaseCrashlyticsReporter
import com.ngstudio.roverblaster.notifications.BlobfallNotifications
import com.ngstudio.roverblaster.ui.battle.BattleOverlay
import com.ngstudio.roverblaster.ui.battle.Hud
import com.ngstudio.roverblaster.ui.battle.Panel
import com.ngstudio.roverblaster.ui.battle.PauseSettings
import com.ngstudio.roverblaster.ui.battle.b
import com.ngstudio.roverblaster.ui.battle.f
import com.ngstudio.roverblaster.ui.battle.i
import com.ngstudio.roverblaster.ui.battle.s
import com.ngstudio.roverblaster.ui.kit.Feedback
import com.ngstudio.roverblaster.ui.kit.ProvideFeedback
import com.ngstudio.roverblaster.ui.theme.LocalMenuTheme
import com.ngstudio.roverblaster.ui.theme.Themes
import kotlinx.coroutines.delay
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject

/** Top-level destinations of the native app. The battle playground itself is drawn by Godot underneath. */
sealed class Route {
    data object StudioIntro : Route()
    data object Splash : Route()
    data object Onboarding : Route()
    data class Home(val tab: String = "play") : Route()
    data object Settings : Route()
    data class Battle(val mode: String, val level: Int) : Route()
}

/** UI state of a running battle (HUD values and the panel on top). */
class BattleUi {
    val hud = Hud()
    var panel by mutableStateOf<Panel>(Panel.None)
    var banner by mutableStateOf<Pair<String, Color>?>(null)
    var hurtTick by mutableIntStateOf(0)
    var tutorial by mutableStateOf<String?>(null)
    var startTitle by mutableStateOf<Pair<String, String>?>(null)

    fun reset() {
        panel = Panel.None
        banner = null
        tutorial = null
        startTitle = null
    }
}

/**
 * App state holder. Owns navigation, the battle UI and the link to Godot. Screens read and change state through it.
 */
class AppModel(val activity: MainActivity) {
    var route by mutableStateOf<Route>(Route.StudioIntro)
    /** Popup shown over the menus (null = none). */
    var popup by mutableStateOf<(@Composable () -> Unit)?>(null)
    var toastText by mutableStateOf<String?>(null)
    var toastIcon by mutableStateOf<String?>(null)
    var toastKey by mutableIntStateOf(0)
    var dailyGiftChecked = false

    fun toast(text: String, icon: String? = null) {
        toastText = text
        toastIcon = icon
        toastKey++
    }

    fun closePopup() {
        popup = null
    }
    val battle = BattleUi()
    var godotReady by mutableStateOf(BattleLink.ready)
    /** Hooks the data layer plugs into (flush before a battle, reload after it). */
    var beforeBattle: () -> Unit = {}
    var afterBattle: () -> Unit = {}
    var upgradeTip: () -> String? = { null }
    var pauseSettings: () -> PauseSettings = { PauseSettings(0.8f, 0.9f, 1) }
    var onPauseSettings: (PauseSettings) -> Unit = {}

    val feedback = object : Feedback {
        override fun sound(name: String) = activity.audio.play(name)
        override fun haptic(kind: String) = activity.haptics.pulse(kind)
    }

    private val listener = object : BattleLink.Listener {
        override fun onReady() {
            godotReady = true
            FirebaseCrashlyticsReporter.setGodotReady(true)
        }

        override fun onState(state: JsonObject) = battle.hud.apply(state)

        override fun onEvent(kind: String, data: JsonObject) {
            when (kind) {
                "started" -> {
                    battle.reset()
                    battle.startTitle = data.s("title") to data.s("sub")
                }
                "banner" -> battle.banner = data.s("text") to parseColor(data.s("color", "FFC23D"))
                "hurt" -> battle.hurtTick++
                "tutorial" -> battle.tutorial = data.s("kind")
                "touch" -> battle.tutorial = null
                "intro" -> battle.panel = Panel.Intro(data.s("name"), data.s("desc"))
                "paused" -> if (battle.panel == Panel.None) battle.panel = Panel.Pause
                "revive_offer" -> battle.panel = Panel.Revive(data.f("progress"), data.i("gems"), data.i("cost", 10), data.b("ads"))
                "revive_failed" -> activity.haptics.pulse("error")
                "finished" -> {
                    afterBattle()
                    battle.tutorial = null
                    battle.panel = Panel.Result(data)
                    val won = data.b("won")
                    val score = data.i("score")
                    FirebaseAnalyticsTracker.logBattleEnd(
                        mode = battle.hud.mode,
                        level = battle.hud.level,
                        won = won,
                        score = score,
                    )
                    FirebaseCrashlyticsReporter.log("battle_end:${battle.hud.mode}:${battle.hud.level}:won=$won:score=$score")
                }
                "closed" -> {
                    afterBattle()
                    battle.reset()
                    route = Route.Home()
                    activity.audio.startMusic()
                }
            }
        }
    }

    fun attach() {
        BattleLink.listener = listener
        val game = activity.game
        beforeBattle = { game.prepareBattle() }
        afterBattle = {
            game.battleFinished().forEach { (def, tier) ->
                toast("Achievement: ${def.name} " + "★".repeat(tier), "trophy")
            }
        }
        upgradeTip = { com.ngstudio.roverblaster.data.Texts.upgradeTip(game.upgrades.bestTip().name) }
        pauseSettings = {
            val st = game.settings()
            PauseSettings(st.music.toFloat(), st.sfx.toFloat(), st.vibration)
        }
    }

    fun detach() {
        if (BattleLink.listener === listener) BattleLink.listener = null
    }

    /** Hands the save file to Godot and starts a battle on the playground. */
    fun startBattle(mode: String, level: Int, trial: Map<String, String> = emptyMap()) {
        beforeBattle()
        battle.reset()
        battle.hud.mode = mode
        battle.hud.level = level
        battle.hud.progress = 0f
        activity.audio.stopMusic()
        route = Route.Battle(mode, level)
        FirebaseAnalyticsTracker.logBattleStart(mode, level)
        FirebaseCrashlyticsReporter.setBattleContext(mode, level)
        FirebaseCrashlyticsReporter.log("battle_start:$mode:$level")
        BattleLink.start(mode, level, trial)
    }

    fun leaveBattle() = BattleLink.send("quit")

    fun applyPauseSettings(p: PauseSettings) {
        onPauseSettings(p)
        activity.audio.musicVolume = p.music
        activity.audio.sfxVolume = p.sfx
        activity.haptics.level = p.vibration
        BattleLink.send("settings", buildJsonObject {
            put("music", JsonPrimitive(p.music))
            put("sfx", JsonPrimitive(p.sfx))
            put("vibration", JsonPrimitive(p.vibration))
        })
    }

    fun watchAd(placement: String, done: (Boolean) -> Unit) {
        Ads.gateway.showRewarded(activity, placement) { ok ->
            FirebaseAnalyticsTracker.logRewardedAd(placement, ok)
            FirebaseCrashlyticsReporter.log("rewarded_ad:$placement:completed=$ok")
            activity.runOnUiThread { done(ok) }
        }
    }

    private fun parseColor(hex: String): Color = runCatching {
        Color(android.graphics.Color.parseColor("#" + hex.removePrefix("#").take(6)))
    }.getOrDefault(Color(0xFFFFC23D))
}

@Composable
fun BlobfallApp(activity: MainActivity) {
    val app = remember { AppModel(activity) }
    DisposableEffect(Unit) {
        app.attach()
        onDispose { app.detach() }
    }
    LaunchedEffect(Unit) { activity.uiReady = true }
    LaunchedEffect(app.route) {
        activity.setFullScreen(app.route is Route.Battle)
        val screenName = when (val r = app.route) {
            is Route.StudioIntro -> "studio_intro"
            is Route.Splash -> "splash"
            is Route.Onboarding -> "onboarding"
            is Route.Home -> "home_${r.tab}"
            is Route.Settings -> "settings"
            is Route.Battle -> "battle_${r.mode}"
        }
        FirebaseAnalyticsTracker.logScreen(screenName)
        FirebaseCrashlyticsReporter.log("screen:$screenName")
        if (app.route is Route.Home) {
            activity.inAppUpdate.checkForUpdate()
            if (!BlobfallNotifications.wasPermissionAsked(activity) &&
                BlobfallNotifications.isAppPreferenceEnabled(activity)
            ) {
                activity.requestNotificationPermission()
            }
        }
    }
    LaunchedEffect(activity.pendingNotificationTab, app.route) {
        val tab = activity.pendingNotificationTab ?: return@LaunchedEffect
        if (app.route !is Route.StudioIntro && app.route !is Route.Splash && app.route !is Route.Battle) {
            app.route = Route.Home(tab)
            activity.pendingNotificationTab = null
        }
    }
    val version = rememberGameVersion(activity.game)
    val theme = remember(version) { Themes.byId(activity.game.uiTheme().id) }
    ProvideFeedback(app.feedback) {
        CompositionLocalProvider(LocalMenuTheme provides theme) {
            Box(Modifier.fillMaxSize()) {
                when (val r = app.route) {
                    is Route.Battle -> BattleOverlay(
                        hud = app.battle.hud,
                        panel = app.battle.panel,
                        setPanel = { app.battle.panel = it },
                        banner = app.battle.banner,
                        hurtTick = app.battle.hurtTick,
                        tutorial = app.battle.tutorial,
                        startTitle = app.battle.startTitle,
                        upgradeTip = app.upgradeTip(),
                        settings = app.pauseSettings(),
                        onSettings = app::applyPauseSettings,
                        watchAd = { done -> app.watchAd("revive", done) },
                        onNext = { lvl -> app.startBattle("level", lvl) },
                        onRetry = { app.startBattle(r.mode, r.level) },
                        onLeave = { app.leaveBattle() },
                    )
                    else -> Menus(app, version)
                }
                if (app.route !is Route.Battle) app.popup?.invoke()
                if (app.route !is Route.Battle &&
                    app.route !is Route.StudioIntro &&
                    app.route !is Route.Splash &&
                    activity.inAppUpdate.updateDownloaded &&
                    !activity.inAppUpdate.promptDismissed
                ) {
                    com.ngstudio.roverblaster.ui.screens.UpdateReadyBanner(
                        onRestart = {
                            activity.game.flush()
                            activity.inAppUpdate.completeUpdate()
                        },
                        onDismiss = { activity.inAppUpdate.dismissPrompt() },
                    )
                }
                app.toastText?.let { t -> com.ngstudio.roverblaster.ui.screens.Toast(t, app.toastIcon, app.toastKey) { app.toastText = null } }
            }
        }
    }
}

/** Re-composes when the save changes (every committed action bumps the data version). */
@Composable
fun rememberGameVersion(game: com.ngstudio.roverblaster.data.GameData): Long {
    var v by remember { androidx.compose.runtime.mutableLongStateOf(game.version) }
    DisposableEffect(game) {
        val l = com.ngstudio.roverblaster.data.GameDataListener { ver, _ -> v = ver }
        game.addListener(l)
        onDispose { game.removeListener(l) }
    }
    return v
}
