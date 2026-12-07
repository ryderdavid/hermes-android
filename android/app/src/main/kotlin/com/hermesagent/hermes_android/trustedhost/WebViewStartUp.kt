package com.hermesagent.hermes_android.trustedhost

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewOutcomeReceiver
import androidx.webkit.WebViewStartUpConfig
import androidx.webkit.WebViewStartUpResult
import androidx.webkit.WebViewStartupException
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executor

/**
 * Starts the WebView provider in the background (placement rule W2). Dart
 * calls `startUp` on `com.hermesagent.hermes_android/webview_startup` once,
 * when the first surface whose workspace is a WebView becomes visible; never
 * at launch. It answers `started` or `failed`.
 *
 * Only background start-up tasks run here. The UI-thread part waits for the
 * first WebView, so warming never takes a frame from the chat list. On a
 * WebView without async start-up, androidx.webkit itself only preloads the
 * provider off the UI thread and the first WebView is created the ordinary
 * way. No WebView is created here.
 */
class WebViewStartUp(private val context: Context) {
    private val main = Handler(Looper.getMainLooper())
    private var answer: String? = null
    private val waiting = mutableListOf<MethodChannel.Result>()

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startUp" -> startUp(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun startUp(result: MethodChannel.Result) {
        answer?.let { return result.success(it) }
        waiting += result
        if (waiting.size > 1) return
        val background = Executor { task -> Thread(task, "webview-startup").start() }
        val config = WebViewStartUpConfig.Builder(background)
            .setShouldRunUiThreadStartUpTasks(false)
            .build()
        try {
            WebViewCompat.startUpWebView(
                context.applicationContext,
                config,
                object : WebViewOutcomeReceiver<WebViewStartUpResult, WebViewStartupException> {
                    override fun onResult(value: WebViewStartUpResult) {
                        Log.i(
                            TAG,
                            "started; ui thread ${value.totalTimeInUiThreadMillis} ms, " +
                                "longest task ${value.maxTimePerTaskInUiThreadMillis} ms",
                        )
                        main.post { finish("started") }
                    }

                    override fun onError(error: WebViewStartupException) {
                        Log.w(TAG, "start-up failed: ${error.message}")
                        main.post { finish("failed") }
                    }
                },
            )
        } catch (error: RuntimeException) {
            Log.w(TAG, "start-up failed: ${error.message}")
            finish("failed")
        }
    }

    private fun finish(value: String) {
        answer = value
        val results = waiting.toList()
        waiting.clear()
        results.forEach { it.success(value) }
    }

    companion object {
        const val CHANNEL = "com.hermesagent.hermes_android/webview_startup"
        private const val TAG = "HermesWebViewStartUp"
    }
}
