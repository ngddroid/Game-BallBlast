package com.ngstudio.roverblaster.notifications

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import com.ngstudio.roverblaster.R

/**
 * Defines and registers Android 8.0+ (API 26+) notification channels for Blobfall.
 *
 * Per Android & FCM official documentation, channels must be created before posting
 * any notification on API 26+, and [CHANNEL_GENERAL] matches
 * `com.google.firebase.messaging.default_notification_channel_id` in AndroidManifest.xml.
 */
object NotificationChannels {

    const val CHANNEL_GENERAL = "blobfall_general"
    const val CHANNEL_REWARDS = "blobfall_rewards"
    const val CHANNEL_EVENTS = "blobfall_events"

    private val ALL_CHANNELS = setOf(CHANNEL_GENERAL, CHANNEL_REWARDS, CHANNEL_EVENTS)

    fun ensureCreated(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return

        val channels = listOf(
            NotificationChannel(
                CHANNEL_GENERAL,
                context.getString(R.string.notification_channel_general_name),
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = context.getString(R.string.notification_channel_general_desc)
            },
            NotificationChannel(
                CHANNEL_REWARDS,
                context.getString(R.string.notification_channel_rewards_name),
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = context.getString(R.string.notification_channel_rewards_desc)
            },
            NotificationChannel(
                CHANNEL_EVENTS,
                context.getString(R.string.notification_channel_events_name),
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = context.getString(R.string.notification_channel_events_desc)
            },
        )
        manager.createNotificationChannels(channels)
    }

    /** Returns [channelId] if it is a known Blobfall channel, otherwise [CHANNEL_GENERAL]. */
    fun resolve(channelId: String?): String =
        if (channelId != null && channelId in ALL_CHANNELS) channelId else CHANNEL_GENERAL
}
