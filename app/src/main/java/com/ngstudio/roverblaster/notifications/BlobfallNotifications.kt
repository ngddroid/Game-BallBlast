package com.ngstudio.roverblaster.notifications

import android.Manifest
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import com.google.firebase.messaging.FirebaseMessaging
import com.ngstudio.roverblaster.BuildConfig
import com.ngstudio.roverblaster.firebase.FirebaseCrashlyticsReporter

/**
 * Public entry point for Blobfall's notification system (Firebase Cloud Messaging + Local).
 */
object BlobfallNotifications {

    private const val TAG = "BlobfallFCM"
    const val TOPIC_ALL_PLAYERS = "all_players"

    @Volatile
    private var tokenListener: ((String) -> Unit)? = null

    /**
     * Initializes notification channels, syncs FCM auto-init / topic state, and fetches
     * the current FCM registration token as recommended by official FCM docs.
     */
    fun init(context: Context) {
        val appContext = context.applicationContext
        NotificationChannels.ensureCreated(appContext)
        val enabled = NotificationPreferences.isEnabled(appContext)
        runCatching {
            FirebaseMessaging.getInstance().isAutoInitEnabled = enabled
        }
        if (enabled) {
            fetchFcmToken(appContext)
            LocalNotificationManager.scheduleWeeklyReminders(appContext)
        }
    }

    /**
     * Returns true if notifications are enabled both in app preferences and at the OS level.
     */
    fun isEnabled(context: Context): Boolean =
        NotificationPreferences.isEnabled(context) &&
            NotificationPermissionHelper.canPostNotifications(context)

    /**
     * Returns the in-app notification preference (independent of OS permission).
     */
    fun isAppPreferenceEnabled(context: Context): Boolean =
        NotificationPreferences.isEnabled(context)

    /**
     * Updates the user's in-app notification preference, toggling FCM auto-init,
     * topic subscription, and canceling pending local notifications when disabled.
     */
    fun setEnabled(context: Context, enabled: Boolean) {
        val appContext = context.applicationContext
        NotificationPreferences.setEnabled(appContext, enabled)
        runCatching {
            FirebaseMessaging.getInstance().isAutoInitEnabled = enabled
            if (enabled) {
                subscribeTopic(TOPIC_ALL_PLAYERS)
                fetchFcmToken(appContext)
                LocalNotificationManager.scheduleWeeklyReminders(appContext)
            } else {
                unsubscribeTopic(TOPIC_ALL_PLAYERS)
                LocalNotificationManager.cancelAll(appContext)
            }
        }
    }

    /**
     * Fetches the current FCM registration token asynchronously and caches it locally.
     */
    fun fetchFcmToken(context: Context, onResult: ((String?) -> Unit)? = null) {
        val appContext = context.applicationContext
        runCatching {
            FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
                if (task.isSuccessful) {
                    val token = task.result
                    NotificationPreferences.setFcmToken(appContext, token)
                    if (BuildConfig.DEBUG) {
                        Log.d(TAG, "FCM token: $token")
                    }
                    onResult?.invoke(token)
                } else {
                    if (BuildConfig.DEBUG) {
                        Log.w(TAG, "Failed to fetch FCM token", task.exception)
                    }
                    FirebaseCrashlyticsReporter.log("fcm_token_fetch_failed")
                    onResult?.invoke(null)
                }
            }
        }.onFailure {
            onResult?.invoke(null)
        }
    }

    fun getCachedFcmToken(context: Context): String? =
        NotificationPreferences.getFcmToken(context)

    fun subscribeTopic(topic: String) {
        runCatching { FirebaseMessaging.getInstance().subscribeToTopic(topic) }
    }

    fun unsubscribeTopic(topic: String) {
        runCatching { FirebaseMessaging.getInstance().unsubscribeFromTopic(topic) }
    }

    fun setOnTokenRefreshListener(listener: ((String) -> Unit)?) {
        tokenListener = listener
    }

    internal fun onTokenRefreshed(token: String) {
        if (BuildConfig.DEBUG) {
            Log.d(TAG, "FCM token refreshed: $token")
        }
        tokenListener?.invoke(token)
    }

    /**
     * Returns the permission string to request on Android 13+ (API 33+), or null if
     * runtime permission is already granted or not required on this OS version.
     */
    fun runtimePermissionToRequest(context: Context): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return null
        if (NotificationPermissionHelper.isRuntimePermissionGranted(context)) return null
        return Manifest.permission.POST_NOTIFICATIONS
    }

    fun wasPermissionAsked(context: Context): Boolean =
        NotificationPreferences.wasPermissionAsked(context)

    fun markPermissionAsked(context: Context) {
        NotificationPreferences.markPermissionAsked(context)
    }

    /**
     * Extracts the target Home tab (e.g. `"play"`, `"quests"`, `"shop"`) from a
     * notification tap [Intent], or null if the intent did not originate from a notification.
     */
    fun extractRouteTab(intent: Intent?): String? =
        intent?.getStringExtra(LocalNotificationManager.EXTRA_ROUTE_TAB)
            ?.takeIf { it.isNotBlank() }
}
