package com.ngstudio.roverblaster.notifications

import kotlinx.serialization.Serializable

/**
 * Unified notification model shared between local scheduled notifications and FCM push messages.
 */
@Serializable
data class NotificationPayload(
    val id: Int,
    val title: String,
    val body: String,
    val channelId: String = NotificationChannels.CHANNEL_GENERAL,
    val routeTab: String? = null,
    val imageUrl: String? = null,
    val repeatWeekly: Boolean = false,
    val data: Map<String, String> = emptyMap(),
)
