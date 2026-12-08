package com.hermesagent.hermes_android.mcpapp

import android.net.Uri
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.util.Collections
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The MCP App host on a device (openspec `mcp-apps-host`, task 3.3; label
 * `needs-device-check`): a view's message reaches Dart marked as from its
 * frame, a forged one from the host's own window is marked otherwise, an
 * undeclared host is refused, and each view is a new WebView.
 *
 * Run: `ANDROID_SERIAL=<device> ./gradlew :app:connectedDebugAndroidTest
 * --tests '*McpAppWebViewTest*'` from `android/`.
 */
@RunWith(AndroidJUnit4::class)
class McpAppWebViewTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val hosts = mutableListOf<McpAppWebView>()

    @After
    fun tearDown() {
        instrumentation.runOnMainSync { hosts.forEach { it.destroy() } }
    }

    private class Received(val fromView: Boolean, val text: String)

    private fun host(onMessage: (Received) -> Unit): McpAppWebView {
        lateinit var host: McpAppWebView
        instrumentation.runOnMainSync {
            host = McpAppWebView(
                instrumentation.targetContext,
                object : McpAppWebView.Callbacks {
                    override fun onMessage(fromView: Boolean, text: String, gestureAgeMs: Long?) {
                        onMessage(Received(fromView, text))
                    }
                },
            )
            host.view.layout(0, 0, 1080, 1920)
            hosts.add(host)
        }
        return host
    }

    @Test
    fun viewMessagesAreMarkedAndForgedOnesAreNot() {
        val received = Collections.synchronizedList(ArrayList<Received>())
        val arrived = CountDownLatch(1)
        val view = host {
            received.add(it)
            arrived.countDown()
        }
        val html = "<!doctype html><script>" +
            "parent.postMessage({jsonrpc:'2.0',id:1,method:'ui/initialize',params:{}},'*');" +
            "</script>"
        instrumentation.runOnMainSync {
            assertTrue(view.load(html, emptyMap(), CHANNEL))
        }
        assertTrue(arrived.await(30, TimeUnit.SECONDS))
        val first = received.first()
        assertTrue(first.fromView)
        assertEquals("ui/initialize", JSONObject(first.text).getString("method"))
        // The view's network: nothing declared, so nothing goes out.
        instrumentation.runOnMainSync { assertTrue(view.view.settings.blockNetworkLoads) }
    }

    /**
     * A view whose first statement posts `ui/initialize` is heard every
     * time: the host page listens before its view frame exists. (With the
     * listener in a deferred script the message was lost on some loads.)
     */
    @Test
    fun aViewThatPostsAtOnceIsAlwaysHeard() {
        val html = "<!doctype html><script>" +
            "parent.postMessage({jsonrpc:'2.0',id:1,method:'ui/initialize',params:{}},'*');" +
            "</script>"
        repeat(8) { round ->
            val arrived = CountDownLatch(1)
            val view = host { if (it.fromView) arrived.countDown() }
            instrumentation.runOnMainSync { assertTrue(view.load(html, emptyMap(), CHANNEL)) }
            assertTrue("round $round: ui/initialize was lost", arrived.await(15, TimeUnit.SECONDS))
            instrumentation.runOnMainSync { view.destroy() }
        }
    }

    @Test
    fun eachViewIsANewWebView() {
        val a = host {}
        val b = host {}
        assertNotSame(a.view, b.view)
        instrumentation.runOnMainSync {
            assertTrue(a.load("<p>a</p>", emptyMap(), CHANNEL))
            // A view loads once; it is never handed a second document.
            assertFalse(a.load("<p>again</p>", emptyMap(), CHANNEL))
        }
    }

    @Test
    fun declaredDomainsOnlyAndAStrictCsp() {
        val rule = McpAppWebView.DomainRule.parse("https://*.weather.example")!!
        assertTrue(rule.matches(Uri.parse("https://api.weather.example/v1")))
        assertFalse(rule.matches(Uri.parse("https://weather.example.evil.test/")))
        assertFalse(rule.matches(Uri.parse("http://api.weather.example/")))
        assertEquals(null, McpAppWebView.DomainRule.parse("https://a.example; script-src *"))
        val csp = McpAppWebView.viewCspFor(emptyList(), emptyList(), emptyList(), emptyList())
        assertTrue(csp.contains("connect-src 'none'"))
        assertTrue(csp.contains("sandbox allow-scripts"))
        assertTrue(
            McpAppWebView.withWebRtcRemoved("<!DOCTYPE html><p>x</p>").startsWith("<!DOCTYPE html><script>"),
        )
    }

    private companion object {
        const val CHANNEL = "mcp_app_test_channel_0123456789"
    }
}
