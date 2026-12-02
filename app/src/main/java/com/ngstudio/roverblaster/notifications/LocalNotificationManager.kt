package com.ngstudio.roverblaster.notifications

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.ngstudio.roverblaster.MainActivity
import com.ngstudio.roverblaster.R
import java.net.HttpURLConnection
import java.net.URL

/**
 * Displays immediate notifications and schedules future local notifications via [AlarmManager].
 *
 * Follows official Android notification guidelines:
 * - Ensures [NotificationChannels] exist before posting.
 * - Verifies `POST_NOTIFICATIONS` permission on API 33+ and OS notification enablement.
 * - Uses `PendingIntent.FLAG_IMMUTABLE` for all activity and broadcast intents.
 * - Uses `setAndAllowWhileIdle` for battery-friendly reminder scheduling without needing
 *   `SCHEDULE_EXACT_ALARM`.
 */
object LocalNotificationManager {

    const val EXTRA_NOTIFICATION_ID = "blobfall_notification_id"
    const val EXTRA_TITLE = "blobfall_notification_title"
    const val EXTRA_BODY = "blobfall_notification_body"
    const val EXTRA_CHANNEL_ID = "blobfall_notification_channel_id"
    const val EXTRA_ROUTE_TAB = "blobfall_notification_route_tab"
    const val EXTRA_REPEAT_WEEKLY = "blobfall_notification_repeat_weekly"

    const val ID_DAILY_REWARD = 1001
    const val ID_CHEST_READY = 1002
    const val ID_COMEBACK = 1003

    /**
     * Posts a notification immediately if notifications are enabled in app preferences
     * and permitted by the OS. Returns true if posted.
     */
    @SuppressLint("MissingPermission")
    fun show(context: Context, payload: NotificationPayload): Boolean {
        val appContext = context.applicationContext
        if (!NotificationPreferences.isEnabled(appContext)) return false
        if (!NotificationPermissionHelper.canPostNotifications(appContext)) return false

        NotificationChannels.ensureCreated(appContext)
        val channelId = NotificationChannels.resolve(payload.channelId)

        val tapIntent = Intent(appContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_NOTIFICATION_ID, payload.id)
            payload.routeTab?.let { putExtra(EXTRA_ROUTE_TAB, it) }
        }
        val contentIntent = PendingIntent.getActivity(
            appContext,
            payload.id,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val bigPicture = payload.imageUrl
            ?.takeIf { it.isNotBlank() && Looper.myLooper() != Looper.getMainLooper() }
            ?.let(::downloadBitmap)

        val builder = NotificationCompat.Builder(appContext, channelId)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setColor(ContextCompat.getColor(appContext, R.color.notification_accent))
            .setContentTitle(payload.title)
            .setContentText(payload.body)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)

        if (bigPicture != null) {
            builder
                .setLargeIcon(bigPicture)
                .setStyle(
                    NotificationCompat.BigPictureStyle()
                        .bigPicture(bigPicture)
                        .bigLargeIcon(null as Bitmap?),
                )
        } else {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(payload.body))
        }

        val notification = builder.build()

        return runCatching {
            NotificationManagerCompat.from(appContext).notify(payload.id, notification)
            true
        }.getOrDefault(false)
    }

    /**
     * Schedules a local notification at [triggerAtMillis] (wall-clock UTC millis).
     * If [triggerAtMillis] is already in the past, the notification is not scheduled.
     */
    fun schedule(
        context: Context,
        payload: NotificationPayload,
        triggerAtMillis: Long,
    ) {
        val appContext = context.applicationContext
        if (!NotificationPreferences.isEnabled(appContext)) return
        if (triggerAtMillis <= System.currentTimeMillis()) return

        NotificationChannels.ensureCreated(appContext)
        NotificationPreferences.upsertScheduled(
            appContext,
            ScheduledNotificationRecord(payload = payload, triggerAtMillis = triggerAtMillis),
        )
        scheduleAlarmInternal(appContext, payload, triggerAtMillis)
    }

    /** Convenience helper to schedule a notification after [delayMillis] from now. */
    fun scheduleAfterDelay(
        context: Context,
        payload: NotificationPayload,
        delayMillis: Long,
    ) {
        if (delayMillis <= 0L) return
        schedule(context, payload, System.currentTimeMillis() + delayMillis)
    }

    /** Cancels a scheduled or currently displayed notification by [notificationId]. */
    fun cancel(context: Context, notificationId: Int) {
        val appContext = context.applicationContext
        val alarmManager = appContext.getSystemService(AlarmManager::class.java)
        val pending = buildReceiverPendingIntent(
            appContext,
            NotificationPayload(id = notificationId, title = "", body = ""),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pending != null) {
            alarmManager?.cancel(pending)
            pending.cancel()
        }
        NotificationPreferences.removeScheduled(appContext, notificationId)
        NotificationManagerCompat.from(appContext).cancel(notificationId)
    }

    /** Cancels all scheduled and currently displayed Blobfall notifications. */
    fun cancelAll(context: Context) {
        val appContext = context.applicationContext
        val alarmManager = appContext.getSystemService(AlarmManager::class.java)
        NotificationPreferences.getScheduled(appContext).forEach { record ->
            val pending = buildReceiverPendingIntent(
                appContext,
                record.payload,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pending != null) {
                alarmManager?.cancel(pending)
                pending.cancel()
            }
        }
        NotificationPreferences.clearScheduled(appContext)
        NotificationManagerCompat.from(appContext).cancelAll()
    }

    /** Restores future alarms after device reboot or app update. */
    internal fun rescheduleAll(context: Context) {
        val appContext = context.applicationContext
        if (!NotificationPreferences.isEnabled(appContext)) return
        val now = System.currentTimeMillis()
        val records = NotificationPreferences.getScheduled(appContext)
        records.forEach { record ->
            if (record.triggerAtMillis > now) {
                scheduleAlarmInternal(appContext, record.payload, record.triggerAtMillis)
            } else {
                NotificationPreferences.removeScheduled(appContext, record.payload.id)
            }
        }
    }

    /** Schedules all 14 weekly local notifications (7 at 10:00 AM and 7 at 7:00 PM). */
    fun scheduleWeeklyReminders(context: Context) {
        val appContext = context.applicationContext
        if (!NotificationPreferences.isEnabled(appContext)) return
        val now = System.currentTimeMillis()
        WeeklyNotifications.slots.forEach { slot ->
            val triggerAt = WeeklyNotifications.nextTriggerMillis(
                dayOfWeek = slot.dayOfWeek,
                hourOfDay = slot.hourOfDay,
                minute = slot.minute,
                nowMillis = now,
            )
            schedule(appContext, slot.toPayload(), triggerAt)
        }
    }

    /** Cancels all 14 weekly local notifications. */
    fun cancelWeeklyReminders(context: Context) {
        WeeklyNotifications.slots.forEach { slot -> cancel(context, slot.id) }
    }

    /** Reschedules a weekly notification slot for its next occurrence (+7 days). */
    internal fun rescheduleNextWeek(context: Context, payload: NotificationPayload) {
        val slot = WeeklyNotifications.slots.firstOrNull { it.id == payload.id }
        val nextTrigger = if (slot != null) {
            WeeklyNotifications.nextTriggerMillis(
                dayOfWeek = slot.dayOfWeek,
                hourOfDay = slot.hourOfDay,
                minute = slot.minute,
            )
        } else {
            System.currentTimeMillis() + 7L * 24L * 60L * 60L * 1000L
        }
        schedule(context, payload.copy(repeatWeekly = true), nextTrigger)
    }

    /** Schedules a reminder when a timed chest is ready to open. */
    fun scheduleChestReadyReminder(context: Context, readyAtEpochSeconds: Long) {
        val triggerAtMillis = readyAtEpochSeconds * 1000L
        if (triggerAtMillis <= System.currentTimeMillis()) {
            cancel(context, ID_CHEST_READY)
            return
        }
        schedule(
            context = context,
            payload = NotificationPayload(
                id = ID_CHEST_READY,
                title = "Your Chest is Ready!",
                body = "Pop back into Rover Blaster: Cannon Pop to crack open your chest and grab your loot.",
                channelId = NotificationChannels.CHANNEL_REWARDS,
                routeTab = "quests",
            ),
            triggerAtMillis = triggerAtMillis,
        )
    }

    /** Schedules a daily reward reminder (defaults to 24 hours from now). */
    fun scheduleDailyRewardReminder(
        context: Context,
        delayMillis: Long = 24L * 60L * 60L * 1000L,
    ) {
        scheduleAfterDelay(
            context = context,
            payload = NotificationPayload(
                id = ID_DAILY_REWARD,
                title = "Daily Reward Waiting!",
                body = "Your daily gift and fresh quests are ready in Rover Blaster: Cannon Pop.",
                channelId = NotificationChannels.CHANNEL_REWARDS,
                routeTab = "play",
            ),
            delayMillis = delayMillis,
        )
    }

    private fun scheduleAlarmInternal(
        appContext: Context,
        payload: NotificationPayload,
        triggerAtMillis: Long,
    ) {
        val alarmManager = appContext.getSystemService(AlarmManager::class.java) ?: return
        val pending = buildReceiverPendingIntent(
            appContext,
            payload,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        ) ?: return
        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
    }

    private fun buildReceiverPendingIntent(
        appContext: Context,
        payload: NotificationPayload,
        flags: Int,
    ): PendingIntent? {
        val intent = Intent(appContext, NotificationReceiver::class.java).apply {
            action = NotificationReceiver.ACTION_SHOW_SCHEDULED
            putExtra(EXTRA_NOTIFICATION_ID, payload.id)
            putExtra(EXTRA_TITLE, payload.title)
            putExtra(EXTRA_BODY, payload.body)
            putExtra(EXTRA_CHANNEL_ID, payload.channelId)
            putExtra(EXTRA_REPEAT_WEEKLY, payload.repeatWeekly)
            payload.routeTab?.let { putExtra(EXTRA_ROUTE_TAB, it) }
        }
        return PendingIntent.getBroadcast(appContext, payload.id, intent, flags)
    }

    private fun downloadBitmap(imageUrl: String): Bitmap? = runCatching {
        val connection = (URL(imageUrl).openConnection() as HttpURLConnection).apply {
            connectTimeout = 5_000
            readTimeout = 5_000
            instanceFollowRedirects = true
            doInput = true
        }
        try {
            connection.connect()
            if (connection.responseCode in 200..299) {
                connection.inputStream.use { BitmapFactory.decodeStream(it) }
            } else {
                null
            }
        } finally {
            connection.disconnect()
        }
    }.getOrNull()
}
