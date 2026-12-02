package com.ngstudio.roverblaster.notifications

import java.util.Calendar

/**
 * Defines the 14 weekly local notification slots:
 * 7 morning notifications at 10:00 AM and 7 evening notifications at 7:00 PM (Mon–Sun).
 */
internal object WeeklyNotifications {

    data class Slot(
        val id: Int,
        val dayOfWeek: Int,
        val hourOfDay: Int,
        val minute: Int,
        val title: String,
        val body: String,
        val channelId: String,
        val routeTab: String,
    ) {
        fun toPayload(): NotificationPayload = NotificationPayload(
            id = id,
            title = title,
            body = body,
            channelId = channelId,
            routeTab = routeTab,
            repeatWeekly = true,
        )
    }

    val slots: List<Slot> = listOf(
        // ---- 10:00 AM (Morning) ----
        Slot(
            id = 2001,
            dayOfWeek = Calendar.MONDAY,
            hourOfDay = 10,
            minute = 0,
            title = "Morning Blast! ☀️",
            body = "Your daily gift is waiting in Rover Blaster: Cannon Pop. Jump in and pop some Gloobs!",
            channelId = NotificationChannels.CHANNEL_REWARDS,
            routeTab = "play",
        ),
        Slot(
            id = 2002,
            dayOfWeek = Calendar.TUESDAY,
            hourOfDay = 10,
            minute = 0,
            title = "Fresh Quests Ready! 🎯",
            body = "New daily missions just dropped. Complete them for bonus coins and gems!",
            channelId = NotificationChannels.CHANNEL_REWARDS,
            routeTab = "quests",
        ),
        Slot(
            id = 2003,
            dayOfWeek = Calendar.WEDNESDAY,
            hourOfDay = 10,
            minute = 0,
            title = "Upgrade Your Cannon! 🔧",
            body = "Power up your rover and blast through today's waves faster!",
            channelId = NotificationChannels.CHANNEL_GENERAL,
            routeTab = "garage",
        ),
        Slot(
            id = 2004,
            dayOfWeek = Calendar.THURSDAY,
            hourOfDay = 10,
            minute = 0,
            title = "Gloobs Are Falling! 💥",
            body = "Start your day with a quick run and climb higher on the Route!",
            channelId = NotificationChannels.CHANNEL_GENERAL,
            routeTab = "route",
        ),
        Slot(
            id = 2005,
            dayOfWeek = Calendar.FRIDAY,
            hourOfDay = 10,
            minute = 0,
            title = "Friday Firepower! 🚀",
            body = "Charge up your Super and show those boss Gloobs who's in control!",
            channelId = NotificationChannels.CHANNEL_EVENTS,
            routeTab = "play",
        ),
        Slot(
            id = 2006,
            dayOfWeek = Calendar.SATURDAY,
            hourOfDay = 10,
            minute = 0,
            title = "Weekend Blast-Off! 🌟",
            body = "Take your rover out for a spin—chests and rewards are up for grabs!",
            channelId = NotificationChannels.CHANNEL_REWARDS,
            routeTab = "quests",
        ),
        Slot(
            id = 2007,
            dayOfWeek = Calendar.SUNDAY,
            hourOfDay = 10,
            minute = 0,
            title = "Sunday Streak! 🎁",
            body = "Don't miss today's login gift—keep your Rover Blaster: Cannon Pop streak alive!",
            channelId = NotificationChannels.CHANNEL_REWARDS,
            routeTab = "play",
        ),

        // ---- 7:00 PM (Evening) ----
        Slot(
            id = 2101,
            dayOfWeek = Calendar.MONDAY,
            hourOfDay = 19,
            minute = 0,
            title = "Evening Boss Run! 👾",
            body = "Ready for a quick battle? Test your aim against tonight's Gloob waves!",
            channelId = NotificationChannels.CHANNEL_EVENTS,
            routeTab = "play",
        ),
        Slot(
            id = 2102,
            dayOfWeek = Calendar.TUESDAY,
            hourOfDay = 19,
            minute = 0,
            title = "Daily Deals Inside! 🛒",
            body = "Check the Shop before midnight—fresh deals and upgrades are waiting!",
            channelId = NotificationChannels.CHANNEL_REWARDS,
            routeTab = "shop",
        ),
        Slot(
            id = 2103,
            dayOfWeek = Calendar.WEDNESDAY,
            hourOfDay = 19,
            minute = 0,
            title = "Beat Your High Score! 🏆",
            body = "One more run tonight? Push further in Endless mode and stack up coins!",
            channelId = NotificationChannels.CHANNEL_EVENTS,
            routeTab = "play",
        ),
        Slot(
            id = 2104,
            dayOfWeek = Calendar.THURSDAY,
            hourOfDay = 19,
            minute = 0,
            title = "Chests & Loot Await! 💎",
            body = "Knock out your remaining quests tonight and crack open a reward chest!",
            channelId = NotificationChannels.CHANNEL_REWARDS,
            routeTab = "quests",
        ),
        Slot(
            id = 2105,
            dayOfWeek = Calendar.FRIDAY,
            hourOfDay = 19,
            minute = 0,
            title = "Friday Night Fever! ⚡",
            body = "Unleash your Super beam and clear the sky in Rover Blaster: Cannon Pop!",
            channelId = NotificationChannels.CHANNEL_EVENTS,
            routeTab = "play",
        ),
        Slot(
            id = 2106,
            dayOfWeek = Calendar.SATURDAY,
            hourOfDay = 19,
            minute = 0,
            title = "Saturday Showdown! 🔥",
            body = "Your rover is fueled up and ready—jump back in for a quick round!",
            channelId = NotificationChannels.CHANNEL_GENERAL,
            routeTab = "route",
        ),
        Slot(
            id = 2107,
            dayOfWeek = Calendar.SUNDAY,
            hourOfDay = 19,
            minute = 0,
            title = "Last Call for Sunday Quests! ⏰",
            body = "Grab your remaining weekend rewards before the new week begins!",
            channelId = NotificationChannels.CHANNEL_REWARDS,
            routeTab = "quests",
        ),
    )

    /** Computes the next wall-clock timestamp (UTC millis) for [dayOfWeek] at [hourOfDay]:[minute]. */
    fun nextTriggerMillis(
        dayOfWeek: Int,
        hourOfDay: Int,
        minute: Int,
        nowMillis: Long = System.currentTimeMillis(),
    ): Long {
        val cal = Calendar.getInstance().apply {
            timeInMillis = nowMillis
            set(Calendar.DAY_OF_WEEK, dayOfWeek)
            set(Calendar.HOUR_OF_DAY, hourOfDay)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (cal.timeInMillis <= nowMillis) {
            cal.add(Calendar.DAY_OF_YEAR, 7)
        }
        return cal.timeInMillis
    }
}
