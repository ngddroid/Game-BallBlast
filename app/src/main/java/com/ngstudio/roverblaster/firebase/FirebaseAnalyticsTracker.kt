package com.ngstudio.roverblaster.firebase

import com.google.firebase.Firebase
import com.google.firebase.analytics.FirebaseAnalytics
import com.google.firebase.analytics.analytics
import com.google.firebase.analytics.logEvent

/**
 * Logs gameplay and navigation events to Firebase Analytics.
 */
object FirebaseAnalyticsTracker {

    private var analytics: FirebaseAnalytics? = null

    internal fun init() {
        runCatching {
            analytics = Firebase.analytics
        }
    }

    fun logScreen(screenName: String, screenClass: String = "BlobfallApp") {
        runCatching {
            analytics?.logEvent(FirebaseAnalytics.Event.SCREEN_VIEW) {
                param(FirebaseAnalytics.Param.SCREEN_NAME, screenName)
                param(FirebaseAnalytics.Param.SCREEN_CLASS, screenClass)
            }
        }
    }

    fun logBattleStart(mode: String, level: Int) {
        runCatching {
            analytics?.logEvent(FirebaseAnalytics.Event.LEVEL_START) {
                param(FirebaseAnalytics.Param.LEVEL_NAME, "${mode}_$level")
                param("mode", mode)
                param("level", level.toLong())
            }
        }
    }

    fun logBattleEnd(mode: String, level: Int, won: Boolean, score: Int) {
        runCatching {
            analytics?.logEvent(FirebaseAnalytics.Event.LEVEL_END) {
                param(FirebaseAnalytics.Param.LEVEL_NAME, "${mode}_$level")
                param(FirebaseAnalytics.Param.SUCCESS, if (won) 1L else 0L)
                param("mode", mode)
                param("level", level.toLong())
                param("score", score.toLong())
            }
        }
    }

    fun logRewardedAd(placement: String, completed: Boolean) {
        runCatching {
            analytics?.logEvent("rewarded_ad") {
                param("placement", placement)
                param("completed", if (completed) 1L else 0L)
            }
        }
    }
}
