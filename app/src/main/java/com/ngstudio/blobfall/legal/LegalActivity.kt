package com.ngstudio.blobfall.legal

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.addCallback
import androidx.activity.enableEdgeToEdge
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat

/**
 * Terms of Use / Privacy Policy screen: a game-styled top bar and a WebView. It prefers the hosted
 * web copy (see [PRIVACY_POLICY_URL] / [TERMS_URL]) and automatically falls back to the matching
 * bundled `assets/legal/` copy if the web page cannot be reached (offline, timeout, 404, ...), so
 * the pages always open. JavaScript is off; links to other sites and mailto open in the browser.
 */
class LegalActivity : ComponentActivity() {

    private lateinit var web: WebView

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        // Android 15+ draws edge-to-edge; light icons over the blue bar and the dark page.
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.light(android.graphics.Color.TRANSPARENT, android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.light(android.graphics.Color.TRANSPARENT, android.graphics.Color.TRANSPARENT),
        )
        super.onCreate(savedInstanceState)
        val page = if (intent.getStringExtra(EXTRA_PAGE) == PAGE_PRIVACY) PAGE_PRIVACY else PAGE_TERMS
        val title = if (page == PAGE_PRIVACY) "Privacy Policy" else "Terms of Use"
        // Bundled file names (match the hosted page names, not the "privacy"/"terms" page keys).
        val assetFile = if (page == PAGE_PRIVACY) "privacy_policy.html" else "terms_conditions.html"
        val assetUrl = "file:///android_asset/legal/$assetFile"
        // Prefer the hosted copy; blank falls back to the bundled asset only.
        val webUrl = (if (page == PAGE_PRIVACY) PRIVACY_POLICY_URL else TERMS_URL).trim().ifBlank { null }
        val webHost = webUrl?.let { runCatching { Uri.parse(it).host }.getOrNull() }
        val dp = resources.displayMetrics.density
        // Fredoka is a variable font; ask for the semi-bold instance (Android 8+), else the plain file.
        val display = runCatching {
            if (android.os.Build.VERSION.SDK_INT >= 26) {
                Typeface.Builder(assets, "legal/fonts/Fredoka.ttf").setFontVariationSettings("'wght' 600").build()
            } else {
                Typeface.createFromAsset(assets, "legal/fonts/Fredoka.ttf")
            }
        }.getOrNull() ?: Typeface.DEFAULT_BOLD

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(NIGHT)
        }

        val bar = FrameLayout(this).apply {
            // cream paper bar
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(0xFFFFF8EC.toInt(), 0xFFFFF3DE.toInt(), 0xFFE2CFAE.toInt()),
            )
            elevation = 8 * dp
        }
        val back = TextView(this).apply {
            text = "‹"
            setTextColor(0xFFFFF8EC.toInt())
            textSize = 34f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            contentDescription = "Back"
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                colors = intArrayOf(0xFFFF6B5B.toInt(), 0xFFC94A3E.toInt())
                setStroke((2 * dp).toInt(), 0x66FFFFFF)
            }
            setPadding(0, 0, 0, (4 * dp).toInt())
            setOnClickListener { finish() }
        }
        bar.addView(back, FrameLayout.LayoutParams((48 * dp).toInt(), (48 * dp).toInt(), Gravity.CENTER_VERTICAL or Gravity.START).apply {
            marginStart = (14 * dp).toInt()
        })
        bar.addView(TextView(this).apply {
            text = title
            setTextColor(0xFF2B2340.toInt())
            textSize = 24f
            typeface = display
            gravity = Gravity.CENTER
        }, FrameLayout.LayoutParams(-1, -1, Gravity.CENTER))
        root.addView(bar, LinearLayout.LayoutParams(-1, (72 * dp).toInt()))

        // True once the hosted page failed and we dropped to the bundled copy. Kept in onCreate scope
        // so the Back handler can leave the screen instead of returning to the failed hosted URL.
        var usedFallback = false

        web = WebView(this).apply {
            setBackgroundColor(NIGHT)
            overScrollMode = View.OVER_SCROLL_NEVER
            settings.javaScriptEnabled = false
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            settings.domStorageEnabled = false
            webViewClient = object : WebViewClient() {
                private fun fallBackToAsset(view: WebView, request: WebResourceRequest) {
                    if (webUrl != null && !usedFallback && request.isForMainFrame) {
                        usedFallback = true
                        view.loadUrl(assetUrl)
                    }
                }

                override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                    val url = request.url
                    val scheme = url.scheme
                    // Keep our own pages in the WebView: bundled assets, or links on the hosted site.
                    if (scheme == "file" && url.path?.startsWith("/android_asset/legal/") == true) return false
                    if (webHost != null && (scheme == "http" || scheme == "https") && url.host == webHost) return false
                    // Server redirects of our own page load (no user gesture) stay in the WebView.
                    if (request.isForMainFrame && !request.hasGesture() && (scheme == "http" || scheme == "https")) return false
                    // A user tapped a link to another site, or a mailto: open it outside the app.
                    if (scheme == "https" || scheme == "http" || scheme == "mailto") {
                        runCatching { startActivity(Intent(Intent.ACTION_VIEW, url)) }
                    }
                    return true
                }

                override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
                    fallBackToAsset(view, request)
                }

                override fun onReceivedHttpError(view: WebView, request: WebResourceRequest, errorResponse: WebResourceResponse) {
                    fallBackToAsset(view, request)
                }

                override fun onPageFinished(view: WebView, url: String) {
                    // Once the bundled copy is showing, drop the failed hosted URL from history so the
                    // device Back button leaves the screen instead of returning to the WebView's
                    // "web page not available" error page.
                    if (usedFallback && url == assetUrl) view.clearHistory()
                }
            }
            loadUrl(webUrl ?: assetUrl)
        }
        root.addView(web, LinearLayout.LayoutParams(-1, 0, 1f))
        setContentView(root)

        // Edge-to-edge: pad the bar below the status bar and the page above the nav bar.
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, insets ->
            val sys = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            bar.setPadding(0, sys.top, 0, 0)
            bar.layoutParams = (bar.layoutParams as LinearLayout.LayoutParams).apply { height = (72 * dp).toInt() + sys.top }
            v.setPadding(0, 0, 0, sys.bottom)
            insets
        }

        onBackPressedDispatcher.addCallback(this) {
            // After a fallback, never step back into the failed hosted page — just leave.
            if (!usedFallback && web.canGoBack()) web.goBack() else finish()
        }
    }

    override fun onDestroy() {
        web.destroy()
        super.onDestroy()
    }

    companion object {
        private const val EXTRA_PAGE = "page"
        const val PAGE_TERMS = "terms"
        const val PAGE_PRIVACY = "privacy"
        private const val NIGHT = 0xFFFFE7C2.toInt()

        /**
         * Hosted copies of the two legal pages. When a URL is set, the screen loads it from the web
         * and automatically falls back to the matching bundled asset in `assets/legal/` if the web
         * copy cannot be reached (offline, timeout, 404, ...). Set either to "" to load only the
         * bundled copy for that page.
         */
        private const val PRIVACY_POLICY_URL = "https://game-roverblastercannonpop.web.app/privacy_policy.html"
        private const val TERMS_URL = "https://game-roverblastercannonpop.web.app/terms_conditions.html"

        fun intent(context: Context, page: String): Intent =
            Intent(context, LegalActivity::class.java).putExtra(EXTRA_PAGE, page)
    }
}
