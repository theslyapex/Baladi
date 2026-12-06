package ir.alishams.baladi.community

import android.app.Activity
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.content.Intent
import android.net.Uri
import android.widget.LinearLayout
import android.widget.TextView

class GameGuideActivity : Activity() {
    private lateinit var guideWebView: WebView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Keep the guide content inside the safe window area. LAYOUT_FULLSCREEN
        // caused the first line of the WebView page to render underneath the top edge
        // on some Android devices, making the introductory text appear vertically cut.
        window.decorView.systemUiVisibility = (
            View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_FULLSCREEN
            )

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.rgb(9, 20, 17))
        }
        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            minimumHeight = (64 * resources.displayMetrics.density).toInt()
            setPadding(20, 8, 20, 8)
            setBackgroundColor(Color.rgb(16, 43, 38))
        }
        val back = TextView(this).apply {
            text = "‹"
            textSize = 34f
            setTextColor(Color.rgb(244, 212, 142))
            gravity = Gravity.CENTER
            setPadding(8, 0, 20, 0)
            setOnClickListener { finish() }
        }
        header.addView(back, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ))
        val title = TextView(this).apply {
            text = "راهنمای بازی بلدی؟"
            textSize = 18f
            includeFontPadding = true
            setTextColor(Color.rgb(244, 212, 142))
            gravity = Gravity.CENTER_VERTICAL
            maxLines = 1
        }
        header.addView(title, LinearLayout.LayoutParams(0, 52, 1f))
        root.addView(header, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ))

        guideWebView = WebView(this).apply {
            setBackgroundColor(Color.rgb(9, 13, 12))
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.loadsImagesAutomatically = true
            settings.javaScriptCanOpenWindowsAutomatically = false
            settings.allowFileAccess = false
            settings.allowContentAccess = true
            settings.mediaPlaybackRequiresUserGesture = true
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(view: WebView?, request: WebResourceRequest?): Boolean {
                    val uri = request?.url ?: return false
                    val host = uri.host.orEmpty().lowercase()
                    if (host == "alishams.ir" || host == "www.alishams.ir" ||
                        host == "srfldjfrzmtnlabusssq.supabase.co" ||
                        host == "img.icons8.com") return false
                    return try {
                        startActivity(Intent(Intent.ACTION_VIEW, uri))
                        true
                    } catch (_: Exception) {
                        true
                    }
                }
            }
        }
        root.addView(guideWebView, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f
        ))
        setContentView(root)
        guideWebView.loadUrl(GUIDE_URL)
    }

    override fun onBackPressed() {
        if (::guideWebView.isInitialized && guideWebView.canGoBack()) {
            guideWebView.goBack()
        } else {
            super.onBackPressed()
        }
    }

    override fun onDestroy() {
        if (::guideWebView.isInitialized) {
            guideWebView.stopLoading()
            guideWebView.destroy()
        }
        super.onDestroy()
    }

    companion object {
        private const val GUIDE_URL = "https://alishams.ir/baladi-guide.html"
    }
}
