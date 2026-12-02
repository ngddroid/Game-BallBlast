package com.ngstudio.roverblaster.ads

import android.app.Activity
import com.ngstudio.roverblaster.BuildConfig

/**
 * One place for rewarded ads. Screens never talk to an ad SDK directly.
 *
 * - Debug builds: [FakeAdGateway] shows a full-screen "Ad placeholder" with a countdown.
 * - Release builds: [NoAdGateway] until a real SDK is added. To add AdMob later, write an
 *   `AdMobGateway : AdGateway` (plus the UMP consent flow) and return it from [Ads.gateway].
 */
interface AdGateway {
    val isAvailable: Boolean
    fun showRewarded(activity: Activity, placement: String, onResult: (rewarded: Boolean) -> Unit)
}

object Ads {
    val gateway: AdGateway by lazy { if (BuildConfig.DEBUG) FakeAdGateway else NoAdGateway }
}

object NoAdGateway : AdGateway {
    override val isAvailable = false
    override fun showRewarded(activity: Activity, placement: String, onResult: (Boolean) -> Unit) = onResult(false)
}

object FakeAdGateway : AdGateway {
    private var pending: ((Boolean) -> Unit)? = null

    override val isAvailable = true

    override fun showRewarded(activity: Activity, placement: String, onResult: (Boolean) -> Unit) {
        pending?.invoke(false)
        pending = onResult
        activity.startActivity(FakeAdActivity.intent(activity, placement))
    }

    /** Called once by [FakeAdActivity] when it closes. */
    internal fun finish(rewarded: Boolean) {
        val cb = pending
        pending = null
        cb?.invoke(rewarded)
    }
}
