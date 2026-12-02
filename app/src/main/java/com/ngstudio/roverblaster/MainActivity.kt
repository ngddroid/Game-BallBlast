package com.ngstudio.roverblaster

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.widget.FrameLayout
import androidx.activity.addCallback
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.fragment.app.FragmentActivity
import androidx.core.view.ViewCompat
import com.ngstudio.roverblaster.bridge.BlastBridge
import com.ngstudio.roverblaster.bridge.SafeArea
import com.ngstudio.roverblaster.firebase.FirebaseManager
import com.ngstudio.roverblaster.notifications.BlobfallNotifications
import com.ngstudio.roverblaster.notifications.LocalNotificationManager
import com.ngstudio.roverblaster.notifications.NotificationPermissionHelper
import com.ngstudio.roverblaster.platform.InAppUpdateManager
import org.godotengine.godot.Godot
import org.godotengine.godot.GodotFragment
import org.godotengine.godot.GodotHost
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.utils.ProcessPhoenix
import java.lang.ref.WeakReference

/**
 * The only game Activity. Two layers:
 * - bottom: the Godot engine (one fragment for the app's lifetime), used ONLY for the battle playground
 *   (cannon, rover, falling Gloobs, effects);
 * - top: the native Jetpack Compose app (every menu, plus the HUD and panels drawn over the playground).
 * Godot idles behind the menus and starts a battle when [com.ngstudio.roverblaster.bridge.BattleLink] tells it to.
 */
class MainActivity : FragmentActivity(), GodotHost {

    private var godotFragment: GodotFragment? = null
    private var bridge: BlastBridge? = null

    @Volatile
    var uiReady = false
    private var fullScreen = false
    var pendingNotificationTab by mutableStateOf<String?>(null)
    private var notificationPermissionCallback: ((Boolean) -> Unit)? = null
    private val notificationPermissionLauncher =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            BlobfallNotifications.markPermissionAsked(this)
            val callback = notificationPermissionCallback
            notificationPermissionCallback = null
            callback?.invoke(granted)
        }
    private val inAppUpdateLauncher =
        registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { result ->
            if (::inAppUpdate.isInitialized) inAppUpdate.onActivityResult(result.resultCode)
        }
    lateinit var inAppUpdate: InAppUpdateManager
        private set
    lateinit var audio: com.ngstudio.roverblaster.audio.MenuAudio
        private set
    lateinit var haptics: com.ngstudio.roverblaster.platform.Haptics
        private set
    /** Save file + menu game logic (the native app owns the save while menus are on screen). */
    lateinit var game: com.ngstudio.roverblaster.data.GameData
        private set

    override fun onCreate(savedInstanceState: Bundle?) {
        latest = WeakReference(this)
        val splash = installSplashScreen()
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        FirebaseManager.init(this)
        inAppUpdate = InAppUpdateManager(this, inAppUpdateLauncher)
        pendingNotificationTab = BlobfallNotifications.extractRouteTab(intent)
        // Keep the system splash until the native UI has drawn its first frame.
        splash.setKeepOnScreenCondition { !uiReady }
        game = com.ngstudio.roverblaster.data.GameData(filesDir)
        audio = com.ngstudio.roverblaster.audio.MenuAudio(this)
        haptics = com.ngstudio.roverblaster.platform.Haptics(this)
        game.settings().let {
            audio.musicVolume = it.music.toFloat()
            audio.sfxVolume = it.sfx.toFloat()
            haptics.level = it.vibration
        }
        applySystemBars()
        com.ngstudio.roverblaster.platform.FrameRate.attach(this)

        val container = FrameLayout(this).apply {
            id = CONTAINER_ID
            setBackgroundColor(BRAND_NIGHT)
        }
        setContentView(container)
        // Track the real safe area (status bar + cutout, even while hidden) for the game's HUD.
        ViewCompat.setOnApplyWindowInsetsListener(container) { _, insets ->
            SafeArea.update(insets)
            insets
        }

        // Godot never takes focus, so the Back key always reaches the native app (not the playground).
        val godotBox = FrameLayout(this).apply {
            id = GODOT_ID
            descendantFocusability = android.view.ViewGroup.FOCUS_BLOCK_DESCENDANTS
        }
        container.addView(godotBox, FrameLayout.LayoutParams(-1, -1))
        godotFragment = supportFragmentManager.findFragmentByTag(GODOT_TAG) as? GodotFragment
            ?: GodotFragment().also {
                supportFragmentManager.beginTransaction().replace(GODOT_ID, it, GODOT_TAG).commitNow()
            }

        // Lowest-priority Back: leave the game running in the background (Compose screens register their own
        // handlers above this one for dialogs, sub-screens and the battle pause).
        onBackPressedDispatcher.addCallback(this) { moveTaskToBack(true) }

        val ui = androidx.compose.ui.platform.ComposeView(this).apply {
            setContent { com.ngstudio.roverblaster.ui.BlobfallApp(this@MainActivity) }
        }
        container.addView(ui, FrameLayout.LayoutParams(-1, -1))
    }

    override fun onDestroy() {
        if (::inAppUpdate.isInitialized) inAppUpdate.release()
        super.onDestroy()
        // Godot can't restart inside the same process: when the game is closed for good,
        // end the process so the next launch starts cleanly (progress is saved on pause).
        if (isFinishing) {
            if (::audio.isInitialized) audio.release()
            quitProcess()
        }
        if (latest.get() === this) latest.clear()
    }

    /**
     * Ends the process, or, if a newer instance has already replaced this one, restarts the
     * process cleanly into it. Android 17 relaunches a task after an app update; if the user
     * opened the game during that moment, a second instance starts while the first one is
     * still closing, and killing the process would close the game the user just opened.
     */
    private fun quitProcess() {
        if (quitting) return
        quitting = true
        val newer = latest.get()?.takeIf { it !== this && !it.isFinishing && !it.isDestroyed }
        if (newer != null) {
            ProcessPhoenix.triggerRebirth(newer)
        } else {
            ProcessPhoenix.forceQuit(this)
        }
    }

    /** The Super button reacts on touch-down without taking the touch (see [com.ngstudio.roverblaster.ui.battle.SuperTouch]). */
    override fun dispatchTouchEvent(ev: MotionEvent): Boolean {
        com.ngstudio.roverblaster.ui.battle.SuperTouch.onTouch(ev)
        return super.dispatchTouchEvent(ev)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) applySystemBars()
    }

    fun setFullScreen(enabled: Boolean) {
        if (fullScreen == enabled) return
        fullScreen = enabled
        applySystemBars()
    }

    private fun applySystemBars() {
        WindowInsetsControllerCompat(window, window.decorView).apply {
            if (fullScreen) {
                hide(WindowInsetsCompat.Type.systemBars())
                systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            } else {
                show(WindowInsetsCompat.Type.systemBars())
                systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_DEFAULT
            }
        }
    }

    // ---- GodotHost ----
    override fun getActivity(): Activity = this

    override fun getGodot(): Godot? = godotFragment?.godot

    /** QA launch overrides: `adb shell am start -n ... -e args "--qa-screen shop"`. */
    override fun getCommandLine(): List<String> = buildList {
        intent?.getStringExtra("renderer")?.let { addAll(listOf("--rendering-method", it)) }
        intent?.getStringExtra("args")?.let { add("++"); addAll(it.split(' ').filter(String::isNotBlank)) }
    }

    override fun getHostPlugins(engine: Godot): Set<GodotPlugin> =
        setOf(bridge ?: BlastBridge(engine).also { bridge = it })

    override fun onGodotMainLoopStarted() {}

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        BlobfallNotifications.extractRouteTab(intent)?.let { tab ->
            pendingNotificationTab = tab
        }
    }

    fun requestNotificationPermission(onResult: (Boolean) -> Unit = {}) {
        val permission = BlobfallNotifications.runtimePermissionToRequest(this)
        if (permission == null) {
            onResult(NotificationPermissionHelper.canPostNotifications(this))
            return
        }
        notificationPermissionCallback = onResult
        notificationPermissionLauncher.launch(permission)
    }

    override fun onResume() {
        super.onResume()
        if (::inAppUpdate.isInitialized) inAppUpdate.onResume()
        if (::audio.isInitialized) audio.onResume()
        // evenly paced frames: the display runs at the game's chosen rate (60 or 90 Hz)
        if (::game.isInitialized) com.ngstudio.roverblaster.platform.FrameRate.request(game.settings().fps)
        // a new UTC day may have started while the app was away (daily missions, deals, gifts)
        if (::game.isInitialized && !game.battleRunning) game.ensureToday()
        LocalNotificationManager.cancel(this, LocalNotificationManager.ID_DAILY_REWARD)
    }

    override fun onStop() {
        if (::game.isInitialized && !game.battleRunning) game.flush()
        if (BlobfallNotifications.isEnabled(this)) {
            LocalNotificationManager.scheduleWeeklyReminders(this)
        }
        super.onStop()
    }

    override fun onPause() {
        if (::audio.isInitialized) audio.onPause()
        super.onPause()
    }

    override fun onGodotForceQuit(instance: Godot) {
        runOnUiThread { quitProcess() }
    }

    override fun onGodotRestartRequested(instance: Godot) {
        runOnUiThread { ProcessPhoenix.triggerRebirth(this) }
    }

    private companion object {
        const val GODOT_TAG = "godot"
        val CONTAINER_ID = View.generateViewId()
        val GODOT_ID = View.generateViewId()
        const val BRAND_NIGHT = 0xFFFFE7C2.toInt()

        /** The most recently created instance (main thread only). */
        var latest = WeakReference<MainActivity>(null)

        /** Set once the process is being ended or restarted. */
        var quitting = false
    }
}
