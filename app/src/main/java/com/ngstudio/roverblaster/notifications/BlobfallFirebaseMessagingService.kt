package com.ngstudio.roverblaster.notifications

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import com.ngstudio.roverblaster.firebase.FirebaseCrashlyticsReporter

/**
 * Firebase Cloud Messaging service following official FCM Android documentation.
 *
 * Handles:
 * - [onNewToken]: Persists and forwards refreshed FCM registration tokens.
 * - [onMessageReceived]: Builds and displays notifications for foreground `notification`
 *   messages as well as `data`-only messages in any app state.
 */
class BlobfallFirebaseMessagingService : FirebaseMessagingService() {

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        NotificationPreferences.setFcmToken(applicationContext, token)
        BlobfallNotifications.onTokenRefreshed(token)
    }

    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        super.onMessageReceived(remoteMessage)
        val data = remoteMessage.data
        val notif = remoteMessage.notification

        val title = notif?.title ?: data["title"] ?: return
        val body = notif?.body ?: data["body"] ?: ""
        val channelId = NotificationChannels.resolve(notif?.channelId ?: data["channel_id"])
        val routeTab = data["route_tab"]
        val imageUrl = notif?.imageUrl?.toString()
            ?: data["image"]
            ?: data["image_url"]
            ?: data["imageUrl"]
        val id = data["notification_id"]?.toIntOrNull()
            ?: (remoteMessage.messageId?.hashCode() ?: System.currentTimeMillis().toInt())

        val payload = NotificationPayload(
            id = id,
            title = title,
            body = body,
            channelId = channelId,
            routeTab = routeTab,
            imageUrl = imageUrl,
            data = data,
        )

        FirebaseCrashlyticsReporter.log("fcm_message_received:channel=$channelId")
        LocalNotificationManager.show(applicationContext, payload)
    }
}
