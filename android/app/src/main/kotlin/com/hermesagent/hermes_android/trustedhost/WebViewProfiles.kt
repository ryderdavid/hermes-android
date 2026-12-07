package com.hermesagent.hermes_android.trustedhost

import android.util.Log
import android.webkit.WebView
import androidx.webkit.ProfileStore
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

/**
 * Puts a WebView the `webview_flutter` plugin created into a trust tier's
 * storage profile (placement rule W4). Dart calls `setProfile` (webView:
 * the plugin's identifier, profile: a name from
 * [TrustedHostViewFactory.PROFILES]) on
 * `com.hermesagent.hermes_android/webview_profile` before the view loads
 * anything, and gets whether the profile was set. Where the WebView lacks
 * multi-profile support, or refuses (the view was already used), the view
 * stays on the default profile.
 */
class WebViewProfiles(private val engine: FlutterEngine) {
    fun register() {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setProfile" -> {
                    val id = (call.argument<Any>("webView") as? Number)?.toLong()
                    val name = call.argument<String>("profile")
                    result.success(id != null && name != null && setProfile(id, name))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun setProfile(id: Long, name: String): Boolean {
        if (name !in TrustedHostViewFactory.PROFILES.values) return false
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE)) return false
        @Suppress("DEPRECATION") // The binding overload needs a plugin binding.
        val view: WebView = WebViewFlutterAndroidExternalApi.getWebView(engine, id) ?: return false
        return try {
            ProfileStore.getInstance().getOrCreateProfile(name)
            WebViewCompat.setProfile(view, name)
            true
        } catch (error: RuntimeException) {
            Log.w(TAG, "profile $name refused: ${error.message}")
            false
        }
    }

    companion object {
        const val CHANNEL = "com.hermesagent.hermes_android/webview_profile"
        private const val TAG = "HermesWebViewProfiles"
    }
}
