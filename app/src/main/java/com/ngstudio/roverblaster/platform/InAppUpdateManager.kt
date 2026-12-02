package com.ngstudio.roverblaster.platform

import android.app.Activity
import android.content.IntentSender
import android.util.Log
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.ActivityResult
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability

/**
 * Manages Google Play Flexible In-App Updates following the official Play Core guide:
 * - Checks for an available [AppUpdateType.FLEXIBLE] update on launch.
 * - Tracks download state via [InstallStateUpdatedListener].
 * - Checks in [onResume] for updates that finished downloading while backgrounded.
 * - Exposes [updateDownloaded] so the UI can prompt the user to restart and call [completeUpdate].
 */
class InAppUpdateManager(
    activity: Activity,
    private val updateLauncher: ActivityResultLauncher<IntentSenderRequest>,
) {
    private val appUpdateManager: AppUpdateManager = AppUpdateManagerFactory.create(activity.applicationContext)
    private var listenerRegistered = false
    private var checkedThisSession = false

    /** True once a flexible update has finished downloading and is ready to install. */
    var updateDownloaded by mutableStateOf(false)
        private set

    /** True if the user dismissed the restart prompt for the current session. */
    var promptDismissed by mutableStateOf(false)
        private set

    private val installStateListener = InstallStateUpdatedListener { state ->
        when (state.installStatus()) {
            InstallStatus.DOWNLOADED -> {
                updateDownloaded = true
                promptDismissed = false
            }
            InstallStatus.INSTALLED -> {
                updateDownloaded = false
                unregisterListener()
            }
            InstallStatus.FAILED,
            InstallStatus.CANCELED -> {
                unregisterListener()
            }
            else -> Unit
        }
    }

    /** Checks Google Play for an available flexible update (once per app session). */
    fun checkForUpdate() {
        if (checkedThisSession) return
        checkedThisSession = true

        appUpdateManager.appUpdateInfo
            .addOnSuccessListener { appUpdateInfo ->
                handleUpdateInfo(appUpdateInfo, startIfAvailable = true)
            }
            .addOnFailureListener { e ->
                // Expected on sideloaded builds or devices without Google Play Services.
                Log.d(TAG, "In-app update check unavailable: ${e.message}")
            }
    }

    /**
     * Checks in `onResume()` if a flexible update finished downloading while the app was
     * backgrounded, or re-attaches the listener if a download is still in progress.
     */
    fun onResume() {
        appUpdateManager.appUpdateInfo
            .addOnSuccessListener { appUpdateInfo ->
                handleUpdateInfo(appUpdateInfo, startIfAvailable = false)
            }
            .addOnFailureListener { e ->
                Log.d(TAG, "In-app update resume check skipped: ${e.message}")
            }
    }

    private fun handleUpdateInfo(
        appUpdateInfo: com.google.android.play.core.appupdate.AppUpdateInfo,
        startIfAvailable: Boolean,
    ) {
        when (appUpdateInfo.installStatus()) {
            InstallStatus.DOWNLOADED -> {
                updateDownloaded = true
                return
            }
            InstallStatus.DOWNLOADING,
            InstallStatus.PENDING -> {
                registerListener()
                return
            }
            else -> Unit
        }
        if (startIfAvailable &&
            appUpdateInfo.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
            appUpdateInfo.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
        ) {
            registerListener()
            try {
                appUpdateManager.startUpdateFlowForResult(
                    appUpdateInfo,
                    updateLauncher,
                    AppUpdateOptions.newBuilder(AppUpdateType.FLEXIBLE).build(),
                )
            } catch (e: IntentSender.SendIntentException) {
                Log.w(TAG, "Failed to start flexible update flow", e)
                unregisterListener()
            }
        }
    }

    /** Handles the result from the Play update confirmation activity. */
    fun onActivityResult(resultCode: Int) {
        when (resultCode) {
            Activity.RESULT_OK -> {
                // User accepted the flexible update; listener will track download completion.
            }
            Activity.RESULT_CANCELED -> {
                unregisterListener()
            }
            ActivityResult.RESULT_IN_APP_UPDATE_FAILED -> {
                Log.w(TAG, "Flexible update flow failed with RESULT_IN_APP_UPDATE_FAILED")
                unregisterListener()
            }
        }
    }

    /** Triggers installation and app restart once [updateDownloaded] is true. */
    fun completeUpdate() {
        appUpdateManager.completeUpdate()
            .addOnFailureListener { e ->
                Log.w(TAG, "Failed to complete flexible update", e)
            }
    }

    fun dismissPrompt() {
        promptDismissed = true
    }

    fun release() {
        unregisterListener()
    }

    private fun registerListener() {
        if (!listenerRegistered) {
            appUpdateManager.registerListener(installStateListener)
            listenerRegistered = true
        }
    }

    private fun unregisterListener() {
        if (listenerRegistered) {
            appUpdateManager.unregisterListener(installStateListener)
            listenerRegistered = false
        }
    }

    private companion object {
        const val TAG = "InAppUpdateManager"
    }
}
