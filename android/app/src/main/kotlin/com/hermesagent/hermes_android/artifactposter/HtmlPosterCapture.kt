package com.hermesagent.hermes_android.artifactposter

import android.annotation.SuppressLint
import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Handler
import android.os.Looper
import android.util.Base64
import android.view.Choreographer
import android.view.View
import android.view.ViewGroup
import android.webkit.PermissionRequest
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import androidx.webkit.ProfileStore
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import com.hermesagent.hermes_android.trustedhost.TrustedHostViewFactory
import com.hermesagent.hermes_android.trustedhost.TrustedHostWebView
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.security.SecureRandom
import kotlin.math.roundToInt
import org.json.JSONObject

/**
 * Captures the static poster of an HTML artifact for the transcript
 * (openspec `transcript-placement-and-streaming` P1, rule W1).
 *
 * One capture at a time: a WebView with the live preview's sandbox (script
 * on, no file or content access, no bridge, every navigation refused) and,
 * stricter still, network loads blocked and every subresource request
 * refused. The document comes from Dart already carrying the preview CSP and
 * the WebRTC removal. Where the WebView supports profiles, the view uses
 * the T2 profile like the live preview (rule W4). The view is attached to the window off screen, hidden
 * from accessibility, so the page lays out and draws as it would live; it is
 * drawn once the page finished loading plus two frames, then removed and
 * destroyed. A capture that takes longer than its timeout fails.
 *
 * `captureTrusted` draws a bundled T1 page the same way ([TrustedCapture]).
 */
class HtmlPosterCapture(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())

    /** The capture running now, of either kind: one at a time. */
    private var active: Any? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "capture" -> capture(call, result)
            "captureTrusted" -> captureTrusted(call, result)
            else -> result.notImplemented()
        }
    }

    /**
     * The poster of a bundled T1 page (a Vega-Lite view, openspec
     * hermes-catalog-v1-1 C3-D9a): the page is loaded in a [TrustedHostWebView]
     * with every guarantee the live view has (bundled files only, the response
     * CSP, the origin-scoped bridge, no network) and the T1 profile, attached
     * off screen like an HTML artifact's capture. When the page says `ready`
     * it is sent [message] with `v` and its channel added; it is drawn two
     * frames after it answers `rendered`. `error`, a dead renderer or the
     * timeout end the capture with no poster.
     */
    private fun captureTrusted(call: MethodCall, result: MethodChannel.Result) {
        val assetPath = call.argument<String>("assetPath").orEmpty()
        val types = call.argument<List<String>>("allowedTypes").orEmpty().toSet()
        val message = call.argument<String>("message")
        val width = call.argument<Number>("width")?.toDouble() ?: 0.0
        val height = call.argument<Number>("height")?.toDouble() ?: 0.0
        val background = call.argument<Number>("background")?.toLong()?.toInt() ?: 0
        val timeoutMs = call.argument<Number>("timeoutMs")?.toLong() ?: 6000L
        val allowed = TrustedHostViewFactory.ALLOWED_ASSET_ROOTS.any { assetPath.startsWith(it) }
        val json = try {
            message?.let { JSONObject(it) }
        } catch (_: Exception) {
            null
        }
        if (!allowed || json == null || width <= 0 || height <= 0 || "rendered" !in types) {
            result.error("bad_args", "assetPath, message, width and height are required", null)
            return
        }
        if (active != null) {
            result.error("busy", "one capture at a time", null)
            return
        }
        val density = activity.resources.displayMetrics.density
        val widthPx = (width * density).roundToInt().coerceIn(1, MAX_EDGE_PX)
        val heightPx = (height * density).roundToInt().coerceIn(1, MAX_EDGE_PX)
        val capture = TrustedCapture(widthPx, heightPx, background, result)
        active = capture
        try {
            capture.start(assetPath, types, json, timeoutMs)
        } catch (e: Exception) {
            capture.finish(null)
        }
    }

    private inner class TrustedCapture(
        private val widthPx: Int,
        private val heightPx: Int,
        private val background: Int,
        private val result: MethodChannel.Result,
    ) : TrustedHostWebView.Callbacks {
        private var host: TrustedHostWebView? = null
        private var frame: FrameLayout? = null
        private var message: JSONObject? = null
        private var channel: String = ""
        private var done = false
        private val timeout = Runnable { finish(null) }

        fun start(assetPath: String, types: Set<String>, message: JSONObject, timeoutMs: Long) {
            val assets = activity.applicationContext.assets
            val loader = FlutterInjector.instance().flutterLoader()
            val view = TrustedHostWebView(
                activity,
                { path -> assets.open(loader.getLookupKeyForAsset(path)) },
                this,
                profileName = TrustedHostViewFactory.PROFILES.getValue("t1"),
            )
            host = view
            channel = newChannelId()
            this.message = message.put("v", TrustedHostWebView.PROTOCOL_VERSION).put("channel", channel)
            view.view.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            view.view.isFocusable = false
            view.view.isVerticalScrollBarEnabled = false
            view.view.isHorizontalScrollBarEnabled = false
            // Off screen and hidden from accessibility, but attached, so the
            // page is laid out and drawn as it would be live.
            val layout = FrameLayout(activity).apply {
                importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
                translationX = -(widthPx + OFFSCREEN_GAP_PX).toFloat()
                addView(view.view, FrameLayout.LayoutParams(widthPx, heightPx))
            }
            frame = layout
            (activity.window.decorView as ViewGroup).addView(layout, ViewGroup.LayoutParams(widthPx, heightPx))
            main.postDelayed(timeout, timeoutMs)
            if (!view.load(assetPath, channel, types)) finish(null)
        }

        override fun onMessage(json: String) {
            main.post {
                if (done) return@post
                val type = try {
                    JSONObject(json).optString("type")
                } catch (_: Exception) {
                    ""
                }
                when (type) {
                    "ready" -> {
                        val text = message?.toString()
                        if (text == null || host?.send(text) != true) finish(null)
                    }
                    "rendered" -> {
                        // Two frames after the page drew, so its paint has landed.
                        val choreographer = Choreographer.getInstance()
                        choreographer.postFrameCallback {
                            choreographer.postFrameCallback { draw() }
                        }
                    }
                    "error" -> finish(null)
                }
            }
        }

        override fun onRenderProcessGone() {
            main.post { finish(null) }
        }

        private fun draw() {
            val view = host?.view ?: return
            if (done) return
            val bitmap = try {
                Bitmap.createBitmap(widthPx, heightPx, Bitmap.Config.ARGB_8888).also {
                    val canvas = Canvas(it)
                    canvas.drawColor(background)
                    view.draw(canvas)
                }
            } catch (e: Throwable) {
                finish(null)
                return
            }
            release()
            Thread {
                val png = try {
                    ByteArrayOutputStream().use { out ->
                        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                        out.toByteArray()
                    }
                } catch (e: Throwable) {
                    null
                } finally {
                    bitmap.recycle()
                }
                main.post { finish(png) }
            }.start()
        }

        private fun release() {
            main.removeCallbacks(timeout)
            val view = host ?: return
            host = null
            frame?.let { (it.parent as? ViewGroup)?.removeView(it) }
            frame = null
            view.destroy()
        }

        fun finish(png: ByteArray?) {
            if (done) return
            done = true
            release()
            if (active === this) active = null
            result.success(png)
        }
    }

    private fun capture(call: MethodCall, result: MethodChannel.Result) {
        val html = call.argument<String>("html")
        val width = call.argument<Number>("width")?.toDouble() ?: 0.0
        val height = call.argument<Number>("height")?.toDouble() ?: 0.0
        val background = call.argument<Number>("background")?.toLong()?.toInt() ?: 0
        val timeoutMs = call.argument<Number>("timeoutMs")?.toLong() ?: 3000L
        if (html == null || width <= 0 || height <= 0) {
            result.error("bad_args", "html, width and height are required", null)
            return
        }
        if (active != null) {
            result.error("busy", "one capture at a time", null)
            return
        }
        val density = activity.resources.displayMetrics.density
        val widthPx = (width * density).roundToInt().coerceIn(1, MAX_EDGE_PX)
        val heightPx = (height * density).roundToInt().coerceIn(1, MAX_EDGE_PX)
        val capture = Capture(widthPx, heightPx, background, result)
        active = capture
        try {
            capture.start(html, timeoutMs)
        } catch (e: Exception) {
            capture.finish(null)
        }
    }

    private inner class Capture(
        private val widthPx: Int,
        private val heightPx: Int,
        private val background: Int,
        private val result: MethodChannel.Result,
    ) {
        private var webView: WebView? = null
        private var host: FrameLayout? = null
        private var done = false
        private val timeout = Runnable { finish(null) }

        @SuppressLint("SetJavaScriptEnabled")
        fun start(html: String, timeoutMs: Long) {
            val view = WebView(activity)
            webView = view
            // Before anything else touches the view: a profile can only be
            // set on a WebView that has not been used yet.
            useT2Profile(view)
            view.settings.apply {
                // As the live preview (webview_flutter's defaults plus the
                // card's own settings), so the page lays out the same.
                javaScriptEnabled = true
                allowFileAccess = false
                allowContentAccess = false
                domStorageEnabled = true
                loadWithOverviewMode = true
                useWideViewPort = false
                javaScriptCanOpenWindowsAutomatically = false
                setSupportMultipleWindows(true)
                // Stricter than live: no network even if the CSP failed.
                blockNetworkLoads = true
            }
            view.setBackgroundColor(background)
            view.isVerticalScrollBarEnabled = false
            view.isHorizontalScrollBarEnabled = false
            view.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            view.isFocusable = false
            view.webChromeClient = object : WebChromeClient() {
                override fun onPermissionRequest(request: PermissionRequest) = request.deny()
            }
            view.webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(
                    view: WebView,
                    request: WebResourceRequest,
                ): Boolean = true

                override fun shouldInterceptRequest(
                    view: WebView,
                    request: WebResourceRequest,
                ): WebResourceResponse? {
                    val scheme = request.url.scheme
                    return if (scheme == "data" || scheme == "blob") null else refusal()
                }

                override fun onPageFinished(view: WebView, url: String?) {
                    // Two frames after load, so the first paint has landed.
                    val choreographer = Choreographer.getInstance()
                    choreographer.postFrameCallback {
                        choreographer.postFrameCallback { draw() }
                    }
                }
            }
            // Off screen and hidden from accessibility, but attached, so
            // the page is laid out and drawn as it would be live.
            val frame = FrameLayout(activity).apply {
                importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
                translationX = -(widthPx + OFFSCREEN_GAP_PX).toFloat()
                addView(view, FrameLayout.LayoutParams(widthPx, heightPx))
            }
            host = frame
            (activity.window.decorView as ViewGroup).addView(
                frame,
                ViewGroup.LayoutParams(widthPx, heightPx),
            )
            main.postDelayed(timeout, timeoutMs)
            view.loadDataWithBaseURL(null, html, "text/html", null, null)
        }

        private fun draw() {
            val view = webView ?: return
            if (done) return
            val bitmap = try {
                Bitmap.createBitmap(widthPx, heightPx, Bitmap.Config.ARGB_8888).also {
                    view.draw(Canvas(it))
                }
            } catch (e: Throwable) {
                finish(null)
                return
            }
            // The WebView is no longer needed once drawn.
            release()
            Thread {
                val png = try {
                    ByteArrayOutputStream().use { out ->
                        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                        out.toByteArray()
                    }
                } catch (e: Throwable) {
                    null
                } finally {
                    bitmap.recycle()
                }
                main.post { finish(png) }
            }.start()
        }

        private fun release() {
            main.removeCallbacks(timeout)
            val view = webView ?: return
            webView = null
            host?.let { (it.parent as? ViewGroup)?.removeView(it) }
            host = null
            view.stopLoading()
            view.webViewClient = WebViewClient()
            view.destroy()
        }

        fun finish(png: ByteArray?) {
            if (done) return
            done = true
            release()
            if (active === this) active = null
            result.success(png)
        }
    }

    /** Puts [view] in the T2 profile; where unsupported or refused it stays on the default. */
    private fun useT2Profile(view: WebView) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE)) return
        val name = TrustedHostViewFactory.PROFILES.getValue("t2")
        try {
            ProfileStore.getInstance().getOrCreateProfile(name)
            WebViewCompat.setProfile(view, name)
        } catch (_: RuntimeException) {
            // Refused: the capture proceeds on the default profile.
        }
    }

    private companion object {
        /** 256 random bits, base64url without padding, as Dart makes channel ids. */
        fun newChannelId(): String {
            val bytes = ByteArray(32).also { SecureRandom().nextBytes(it) }
            return Base64.encodeToString(bytes, Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP)
        }

        /** Bounds the bitmap: 4096 x 4096 ARGB is 64 MiB. */
        const val MAX_EDGE_PX = 4096
        const val OFFSCREEN_GAP_PX = 64

        fun refusal() = WebResourceResponse(
            "text/plain",
            "utf-8",
            403,
            "Forbidden",
            mapOf("Cache-Control" to "no-store"),
            ByteArrayInputStream(ByteArray(0)),
        )
    }
}
