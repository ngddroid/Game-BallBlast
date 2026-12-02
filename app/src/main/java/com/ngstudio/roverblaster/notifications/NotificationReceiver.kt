package com.ngstudio.roverblaster.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Receives scheduled [android.app.AlarmManager] broadcasts to display local notifications.
 */
class NotificationReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_SHOW_SCHEDULED) return

        val id = intent.getIntExtra(LocalNotificationManager.EXTRA_NOTIFICATION_ID, 0)
        val title = intent.getStringExtra(LocalNotificationManager.EXTRA_TITLE).orEmpty()
        val body = intent.getStringExtra(LocalNotificationManager.EXTRA_BODY).orEmpty()
        if (title.isBlank() && body.isBlank()) return

        val channelId = intent.getStringExtra(LocalNotificationManager.EXTRA_CHANNEL_ID)
            ?: NotificationChannels.CHANNEL_GENERAL
        val routeTab = intent.getStringExtra(LocalNotificationManager.EXTRA_ROUTE_TAB)
        val repeatWeekly = intent.getBooleanExtra(LocalNotificationManager.EXTRA_REPEAT_WEEKLY, false)

        val payload = NotificationPayload(
            id = id,
            title = title,
            body = body,
            channelId = channelId,
            routeTab = routeTab,
            repeatWeekly = repeatWeekly,
        )

        NotificationPreferences.removeScheduled(context, id)
        LocalNotificationManager.show(context, payload)
        if (repeatWeekly) {
            LocalNotificationManager.rescheduleNextWeek(context, payload)
        }
    }

    companion object {
        const val ACTION_SHOW_SCHEDULED = "com.ngstudio.roverblaster.notifications.SHOW_SCHEDULED"
    }
}

/**
 * Restores scheduled local notifications after device reboot or app package replacement.
 */
class NotificationBootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> LocalNotificationManager.rescheduleAll(context)
        }
    }
}
