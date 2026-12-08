package com.hermesagent.hermes_android.mcpapp

import android.content.Context
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Registers the `hermes/mcp_app_view` platform view. Each view owns one
 * fresh [McpAppWebView] and talks to Dart over `hermes/mcp_app_view/<id>`:
 *
 *  - Dart to native: `load` (html, csp, channelId), `post` (json), `release`
 *    (destroy the WebView now). Each answers a boolean.
 *  - Native to Dart: `message` ({fromView, text, gestureAgeMs}), `gone`.
 */
class McpAppViewFactory(
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        McpAppPlatformView(context, messenger, viewId)

    companion object {
        const val VIEW_TYPE = "hermes/mcp_app_view"
    }
}

private class McpAppPlatformView(
    context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
) : PlatformView, MethodChannel.MethodCallHandler, McpAppWebView.Callbacks {
    private val channel = MethodChannel(messenger, "${McpAppViewFactory.VIEW_TYPE}/$viewId")

    // Always the T3 profile: whatever Dart sends, an MCP App view never
    // shares storage with a Hermes page.
    private val host = McpAppWebView(context, this)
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
                val html = call.argument<String>("html").orEmpty()
                val channelId = call.argument<String>("channelId").orEmpty()
                val raw = call.argument<Map<String, Any?>>("csp").orEmpty()
                val csp = raw.mapValues { (_, value) ->
                    (value as? List<*>)?.filterIsInstance<String>().orEmpty()
                }
                result.success(host.load(html, csp, channelId))
            }
            "post" -> result.success(host.post(call.argument<String>("json").orEmpty()))
            "release" -> {
                host.destroy()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun onMessage(fromView: Boolean, text: String, gestureAgeMs: Long?) {
        if (disposed) return
        channel.invokeMethod(
            "message",
            mapOf("fromView" to fromView, "text" to text, "gestureAgeMs" to gestureAgeMs),
        )
    }

    override fun onRenderProcessGone() {
        if (!disposed) channel.invokeMethod("gone", null)
    }
}
