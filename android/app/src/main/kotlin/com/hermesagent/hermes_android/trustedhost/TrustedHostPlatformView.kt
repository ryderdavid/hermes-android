package com.hermesagent.hermes_android.trustedhost

import android.content.Context
import android.view.View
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
 *    `send` (json). Both answer a boolean.
 *  - Native to Dart: `message` (json text that passed the native gate),
 *    `dropped` (reason code), `gone` (renderer process ended).
 */
class TrustedHostViewFactory(
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        TrustedHostPlatformView(context, messenger, viewId)

    companion object {
        const val VIEW_TYPE = "hermes/trusted_host_view"

        /** The only bundled directories a trusted host page may come from. */
        val ALLOWED_ASSET_ROOTS = listOf("assets/canvas/")
    }
}

private class TrustedHostPlatformView(
    context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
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
    )
    private var disposed = false

    init {
        channel.setMethodCallHandler(this)
    }

    override fun getView(): View = host.view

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
