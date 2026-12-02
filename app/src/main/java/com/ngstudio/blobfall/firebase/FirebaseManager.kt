package com.ngstudio.blobfall.firebase

import android.content.Context
import com.google.firebase.FirebaseApp
import com.ngstudio.blobfall.notifications.BlobfallNotifications

/**
 * Entry point for initializing Firebase services in the app.
 */
object FirebaseManager {

    fun init(context: Context) {
        runCatching {
            if (FirebaseApp.getApps(context).isEmpty()) {
                FirebaseApp.initializeApp(context)
            }
            FirebaseAnalyticsTracker.init()
            FirebaseCrashlyticsReporter.init()
            BlobfallNotifications.init(context)
        }
    }
}
