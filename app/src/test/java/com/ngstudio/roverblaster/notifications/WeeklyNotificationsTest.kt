package com.ngstudio.roverblaster.notifications

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar

class WeeklyNotificationsTest {

    @Test
    fun has14UniqueSlotsAcrossAll7DaysAt10AmAnd7Pm() {
        val slots = WeeklyNotifications.slots
        assertEquals(14, slots.size)
        assertEquals(14, slots.map { it.id }.toSet().size)

        val morning = slots.filter { it.hourOfDay == 10 && it.minute == 0 }
        val evening = slots.filter { it.hourOfDay == 19 && it.minute == 0 }
        assertEquals(7, morning.size)
        assertEquals(7, evening.size)

        val expectedDays = setOf(
            Calendar.MONDAY,
            Calendar.TUESDAY,
            Calendar.WEDNESDAY,
            Calendar.THURSDAY,
            Calendar.FRIDAY,
            Calendar.SATURDAY,
            Calendar.SUNDAY,
        )
        assertEquals(expectedDays, morning.map { it.dayOfWeek }.toSet())
        assertEquals(expectedDays, evening.map { it.dayOfWeek }.toSet())
    }

    @Test
    fun nextTriggerMillisIsAlwaysInFutureWithinSevenDays() {
        val now = 1_796_188_200_000L // arbitrary fixed UTC timestamp
        val sevenDaysMs = 7L * 24L * 60L * 60L * 1000L

        WeeklyNotifications.slots.forEach { slot ->
            val trigger = WeeklyNotifications.nextTriggerMillis(
                dayOfWeek = slot.dayOfWeek,
                hourOfDay = slot.hourOfDay,
                minute = slot.minute,
                nowMillis = now,
            )
            assertTrue("Trigger must be > now", trigger > now)
            assertTrue("Trigger must be <= now + 7 days", trigger <= now + sevenDaysMs)
        }
    }
}
