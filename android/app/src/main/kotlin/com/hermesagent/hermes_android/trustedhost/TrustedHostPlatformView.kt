package com.hermesagent.hermes_android.trustedhost

import android.content.Context
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Registers the `hermes/trusted_host_view` platform view. Each view owns one
 * [TrustedHostWebView] and talks to Dart over its own method channel,
 * `hermes/trusted_host_view/<view id>`:
 *
 *  - Dart to native: `load` (assetPath, channelId, allowedTypes, query),
 *    `send` (json), `release` (destroy the WebView now, before Flutter
 *    disposes the platform view, which waits for a frame). Each answers a
 *    boolean.
 *  - Native to Dart: `message` (json text that passed the native gate),
 *    `dropped` (reason code), `gone` (renderer process ended).
 */
class TrustedHostViewFactory(
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        TrustedHostPlatformView(context, messenger, viewId, profileNameOf(args))

    companion object {
        const val VIEW_TYPE = "hermes/trusted_host_view"

        /** The only bundled directories a trusted host page may come from. */
        // Bundled trusted pages the native load accepts: the canvas, the
        // Mock Studio (hmy-b9hc.4.2/4.3; the Studio was refused here until
        // 2026-12-08, found by hmy-b9hc.4.10) and the Vega-Lite page
        // (hmy-b9hc.3.6).
        val ALLOWED_ASSET_ROOTS = listOf("assets/canvas/", "assets/mock_studio/", "assets/vega_lite/")

        /** Storage profiles by trust tier (placement rule W4). */
        val PROFILES = mapOf(
            "t1" to "hermes-t1",
            "t2" to "hermes-t2",
            "t3" to "hermes-t3",
        )

        /** The profile for the tier Dart created the view with; T1 if none. */
        fun profileNameOf(args: Any?): String =
            PROFILES[(args as? Map<*, *>)?.get("tier") as? String] ?: PROFILES.getValue("t1")
    }
}

private class TrustedHostPlatformView(
    context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
    profileName: String,
) : PlatformView, MethodChannel.MethodCallHandler, TrustedHostWebView.Callbacks {
    private val channel =
        MethodChannel(messenger, "${TrustedHostViewFactory.VIEW_TYPE}/$viewId")
    private val appAssets = context.applicationContext.assets
    private val loader = FlutterInjector.instance().flutterLoader()
    private val host = TrustedHostWebView(
        context,
        // The page's URL path is its Flutter asset key.
        { path -> appAssets.open(loader.getLookupKeyForAsset(path)) },
        this,
        profileName = profileName,
    )
    // The view Flutter holds. `release` destroys the WebView inside it while
    // the app is in the background, when no frame disposes the platform
    // view; the empty container stays until Flutter does (placement rule W5).
    private val container = FrameLayout(context).apply {
        addView(
            host.view,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
    }
    private var disposed = false

    init {
        channel.setMethodCallHandler(this)
    }

    override fun getView(): View = container

    override fun dispose() {
        if (disposed) return
        disposed = true
        channel.setMethodCallHandler(null)
        host.destroy()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "load" -> {
                val assetPath = call.argument<String>("assetPath").orEmpty()
                val channelId = call.argument<String>("channelId").orEmpty()
                val types = call.argument<List<String>>("allowedTypes").orEmpty()
                val query = call.argument<Map<String, String>>("query").orEmpty()
                val allowed = TrustedHostViewFactory.ALLOWED_ASSET_ROOTS.any {
                    assetPath.startsWith(it)
                }
                result.success(
                    allowed && host.load(assetPath, channelId, types.toSet(), query),
                )
            }
            "send" -> result.success(host.send(call.argument<String>("json").orEmpty()))
            "release" -> {
                // destroy() takes the WebView out of the container and is
                // safe to call again from dispose().
                host.destroy()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun onMessage(json: String) {
        if (!disposed) channel.invokeMethod("message", json)
    }

    override fun onDropped(reason: String) {
        if (!disposed) channel.invokeMethod("dropped", reason)
    }

    override fun onRenderProcessGone() {
        if (!disposed) channel.invokeMethod("gone", null)
    }
}
