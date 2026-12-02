package com.ngstudio.roverblaster.firebase

import com.google.firebase.Firebase
import com.google.firebase.crashlytics.crashlytics
import com.google.firebase.crashlytics.setCustomKeys

/**
 * Records crash context, breadcrumbs, and non-fatal errors to Firebase Crashlytics.
 */
object FirebaseCrashlyticsReporter {

    internal fun init() {
        runCatching {
            Firebase.crashlytics.isCrashlyticsCollectionEnabled = true
        }
    }

    fun log(message: String) {
        runCatching {
            Firebase.crashlytics.log(message)
        }
    }

    fun setGodotReady(ready: Boolean) {
        runCatching {
            Firebase.crashlytics.setCustomKey("godot_ready", ready)
        }
    }

    fun setBattleContext(mode: String, level: Int) {
        runCatching {
            Firebase.crashlytics.setCustomKeys {
                key("battle_mode", mode)
                key("battle_level", level)
            }
        }
    }

    fun recordNonFatal(tag: String, throwable: Throwable) {
        runCatching {
            Firebase.crashlytics.apply {
                log(tag)
                recordException(throwable)
            }
        }
    }
}
