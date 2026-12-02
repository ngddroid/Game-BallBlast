package com.ngstudio.roverblaster.notifications

import android.content.Context
import android.content.SharedPreferences
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Serializable
internal data class ScheduledNotificationRecord(
    val payload: NotificationPayload,
    val triggerAtMillis: Long,
)

/**
 * Persists notification preferences, the latest FCM registration token, and scheduled
 * local notification records so alarms can be restored across app restarts and device reboots.
 */
internal object NotificationPreferences {

    private const val PREFS_NAME = "blobfall_notifications"
    private const val KEY_FCM_TOKEN = "fcm_token"
    private const val KEY_NOTIFICATIONS_ENABLED = "notifications_enabled"
    private const val KEY_PERMISSION_ASKED = "permission_asked"
    private const val KEY_SCHEDULED = "scheduled_notifications"

    private val json = Json { ignoreUnknownKeys = true }

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun getFcmToken(context: Context): String? =
        prefs(context).getString(KEY_FCM_TOKEN, null)

    fun setFcmToken(context: Context, token: String?) {
        prefs(context).edit().putString(KEY_FCM_TOKEN, token).apply()
    }

    fun isEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_NOTIFICATIONS_ENABLED, true)

    fun setEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_NOTIFICATIONS_ENABLED, enabled).apply()
    }

    fun wasPermissionAsked(context: Context): Boolean =
        prefs(context).getBoolean(KEY_PERMISSION_ASKED, false)

    fun markPermissionAsked(context: Context) {
        prefs(context).edit().putBoolean(KEY_PERMISSION_ASKED, true).apply()
    }

    fun getScheduled(context: Context): List<ScheduledNotificationRecord> {
        val raw = prefs(context).getString(KEY_SCHEDULED, null) ?: return emptyList()
        return runCatching {
            json.decodeFromString<List<ScheduledNotificationRecord>>(raw)
        }.getOrDefault(emptyList())
    }

    fun upsertScheduled(context: Context, record: ScheduledNotificationRecord) {
        val updated = getScheduled(context)
            .filterNot { it.payload.id == record.payload.id } + record
        saveScheduled(context, updated)
    }

    fun removeScheduled(context: Context, notificationId: Int) {
        val updated = getScheduled(context).filterNot { it.payload.id == notificationId }
        saveScheduled(context, updated)
    }

    fun clearScheduled(context: Context) {
        prefs(context).edit().remove(KEY_SCHEDULED).apply()
    }

    private fun saveScheduled(context: Context, records: List<ScheduledNotificationRecord>) {
        val encoded = runCatching { json.encodeToString(records) }.getOrNull() ?: return
        prefs(context).edit().putString(KEY_SCHEDULED, encoded).apply()
    }
}
