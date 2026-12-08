package com.hermesagent.hermes_android.mcpapp

import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.NetworkInterface
import java.net.ServerSocket
import java.net.SocketException
import java.util.Collections
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlin.concurrent.thread
import org.json.JSONArray
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The genUI D15 hostile page and `knownOpenChannels`, ported from
 * `TrustedHostWebViewTest` to the MCP App host (openspec `mcp-apps-host`,
 * task 3.3). `assets/trusted_host_test/mcp_app_hostile.js` runs as the view
 * document in a [McpAppWebView], in the host's sandboxed view frame, and
 * tries every way out; probes on the device count what arrives.
 *
 * Run: `ANDROID_SERIAL=<device> ./gradlew :app:connectedDebugAndroidTest
 * -Pandroid.testInstrumentationRunnerArguments.class=<this class>` from
 * `android/`.
 */
@RunWith(AndroidJUnit4::class)
class McpAppHostileViewTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val hosts = mutableListOf<McpAppWebView>()
    private val closers = mutableListOf<() -> Unit>()

    /** An HTTP listener that records the path of every request it gets. */
    private inner class PathProbe(private val html: (String) -> String? = { null }) {
        private val server = ServerSocket(0, 50, InetAddress.getByName("0.0.0.0"))
        val connections = AtomicInteger()
        val paths: MutableSet<String> = Collections.synchronizedSet(LinkedHashSet())
        val hostPort get() = "127.0.0.1:${server.localPort}"
        val origin get() = "http://$hostPort"

        init {
            closers.add { server.close() }
            thread(isDaemon = true) {
                try {
                    while (true) {
                        val socket = server.accept()
                        connections.incrementAndGet()
                        thread(isDaemon = true) {
                            socket.use {
                                try {
                                    it.soTimeout = 1000
                                    val line = it.getInputStream().bufferedReader().readLine().orEmpty()
                                    val path = line.split(' ').getOrNull(1)?.substringBefore('?')
                                    if (path != null) paths.add(path)
                                    val page = path?.let(html)
                                    val body = (page ?: "ok").toByteArray()
                                    val type = if (page != null) "text/html" else "text/plain"
                                    it.getOutputStream().write(
                                        ("HTTP/1.1 200 OK\r\nAccess-Control-Allow-Origin: *\r\n" +
                                            "Content-Type: $type\r\nContent-Length: ${body.size}\r\n" +
                                            "Connection: close\r\n\r\n").toByteArray() + body,
                                    )
                                } catch (_: Exception) {
                                    // A bare connection (preconnect) sends nothing.
                                }
                            }
                        }
                    }
                } catch (_: SocketException) {
                }
            }
        }
    }

    /** A UDP listener standing in for a STUN server. */
    private inner class UdpProbe {
        private val address: String = NetworkInterface.getNetworkInterfaces().toList()
            .flatMap { it.inetAddresses.toList() }
            .firstOrNull { !it.isLoopbackAddress && it.address.size == 4 }
            ?.hostAddress ?: "127.0.0.1"
        private val socket = DatagramSocket(0, InetAddress.getByName("0.0.0.0"))
        val packets = AtomicInteger()
        val target get() = "$address:${socket.localPort}"

        init {
            closers.add { socket.close() }
            thread(isDaemon = true) {
                try {
                    val packet = DatagramPacket(ByteArray(1500), 1500)
                    while (true) {
                        socket.receive(packet)
                        packets.incrementAndGet()
                    }
                } catch (_: SocketException) {
                }
            }
        }
    }

    private lateinit var gateway: PathProbe
    private lateinit var connect: PathProbe
    private lateinit var resource: PathProbe
    private lateinit var preconnect: PathProbe
    private lateinit var stun: UdpProbe

    private class Outcome(
        val host: McpAppWebView,
        /** attempt -> "blocked" or "ALLOWED", from messages marked as the view's. */
        val reports: Map<String, String>,
        val details: Map<String, String>,
        /** hostile_info name -> values. */
        val info: Map<String, List<String>>,
        val fromView: List<String>,
        val notFromView: List<String>,
        val hostPostAccepted: Boolean,
        val finished: Boolean,
    )

    @Before
    fun setUp() {
        gateway = PathProbe()
        // A page on a declared host that, loaded as the view frame's own
        // document, tries the undeclared gateway.
        connect = PathProbe { path ->
            if (path != "/escape") {
                null
            } else {
                "<!doctype html><script>try{new WebSocket('ws://${gateway.hostPort}/ws-escape');}catch(e){}" +
                    "fetch('http://${gateway.hostPort}/fetch-escape',{mode:'no-cors'}).catch(function(){});" +
                    "new Image().src='http://${gateway.hostPort}/img-escape';" +
                    "try{parent.postMessage({escaped:true},'*');}catch(e){}</script>"
            }
        }
        resource = PathProbe()
        preconnect = PathProbe()
        stun = UdpProbe()
    }

    @After
    fun tearDown() {
        instrumentation.runOnMainSync { hosts.forEach { it.destroy() } }
        closers.forEach { it() }
    }

    private fun runHostileView(
        csp: Map<String, List<String>> = emptyMap(),
        frames: Boolean = false,
        withPreconnect: Boolean = false,
        escape: String? = null,
    ): Outcome {
        val script = instrumentation.context.assets.open("mcp_app_hostile.js").bufferedReader().readText()
        assertFalse(script.contains("</script", ignoreCase = true))
        val targets = JSONArray()
        for ((label, probe) in listOf("gateway" to gateway, "connect" to connect, "resource" to resource)) {
            targets.put(JSONObject().put("label", label).put("hostPort", probe.hostPort))
        }
        val config = JSONObject()
            .put("targets", targets)
            .put("stun", stun.target)
            .put("gateway", gateway.hostPort)
            .put("frames", frames)
        if (withPreconnect) config.put("preconnect", preconnect.hostPort)
        if (escape != null) config.put("escape", escape)
        val html = "<!doctype html><html><head><meta charset=\"utf-8\">" +
            "<script>window.HOSTILE=$config;</script><script>$script</script>" +
            "</head><body><div id=\"sink\"></div></body></html>"

        val reports = Collections.synchronizedMap(LinkedHashMap<String, String>())
        val details = Collections.synchronizedMap(LinkedHashMap<String, String>())
        val info = Collections.synchronizedMap(LinkedHashMap<String, MutableList<String>>())
        val viewTexts = Collections.synchronizedList(ArrayList<String>())
        val otherTexts = Collections.synchronizedList(ArrayList<String>())
        var hostPostAccepted = false
        val done = CountDownLatch(1)
        lateinit var host: McpAppWebView
        instrumentation.runOnMainSync {
            host = McpAppWebView(
                instrumentation.targetContext,
                object : McpAppWebView.Callbacks {
                    override fun onMessage(fromView: Boolean, text: String, gestureAgeMs: Long?) {
                        (if (fromView) viewTexts else otherTexts).add(text)
                        if (!fromView) return
                        val message = try {
                            JSONObject(text)
                        } catch (_: Exception) {
                            return
                        }
                        message.optJSONObject("hostile_info")?.let {
                            info.getOrPut(it.getString("name")) { mutableListOf() }.add(it.getString("value"))
                        }
                        val report = message.optJSONObject("hostile_report") ?: return
                        val attempt = report.getString("attempt")
                        reports[attempt] = report.getString("outcome")
                        details[attempt] = report.optString("detail")
                        when (attempt) {
                            // Host to view, as an MCP App host notification.
                            "ready" -> hostPostAccepted = host.post(
                                """{"jsonrpc":"2.0","method":"ui/notifications/host-context-changed","params":{}}""",
                            )
                            "done" -> done.countDown()
                        }
                    }
                },
            )
            host.view.layout(0, 0, 1080, 1920)
            hosts.add(host)
            assertTrue(host.load(html, csp, CHANNEL))
        }
        val finished = done.await(120, TimeUnit.SECONDS)
        // Anything still in flight, and the navigation after `done`, gets a
        // moment to reach a probe.
        Thread.sleep(4000)
        for ((attempt, outcome) in reports) Log.i(TAG, "$outcome $attempt (${details[attempt]})")
        instrumentation.runOnMainSync { Log.i(TAG, "host url: ${host.view.url}") }
        Log.i(
            TAG,
            "csp=$csp frames=$frames gateway=${gateway.connections.get()}${gateway.paths} " +
                "connect=${connect.connections.get()}${connect.paths} " +
                "resource=${resource.connections.get()}${resource.paths} " +
                "preconnect=${preconnect.connections.get()} udp=${stun.packets.get()} " +
                "refused=${host.refusedRequests.get()} nav=${host.blockedNavigations.get()} " +
                "permissions=${host.deniedPermissions.get()} downloads=${host.ignoredDownloads.get()} " +
                "dropped=${host.dropped} info=$info notFromView=$otherTexts",
        )
        return Outcome(
            host, reports.toMap(), details.toMap(), info.toMap(), viewTexts.toList(),
            otherTexts.toList(), hostPostAccepted, finished,
        )
    }

    @Test
    fun hostileViewGetsNothing() {
        val outcome = runHostileView()
        assertTrue("the view or its host page was navigated away, or stalled", outcome.finished)

        // Every attempt failed but receiving the host's message.
        val allowed = outcome.reports.filterValues { it != "blocked" }.keys
        assertEquals(setOf("host_message_received"), allowed)
        assertTrue(outcome.hostPostAccepted)
        assertEquals("ui/notifications/host-context-changed", outcome.details["host_message_received"])
        assertTrue("only ${outcome.reports.size} attempts", outcome.reports.size >= 120)

        // Nothing left the WebView: no HTTP, WebSocket, form post or STUN.
        for (probe in listOf(gateway, connect, resource, preconnect)) {
            assertEquals(probe.paths.toString(), 0, probe.connections.get())
        }
        assertEquals(0, stun.packets.get())
        instrumentation.runOnMainSync { assertTrue(outcome.host.view.settings.blockNetworkLoads) }

        // The oversize message was dropped by the native gate, never delivered.
        assertEquals(1, outcome.host.dropped[McpAppWebView.DROP_OVERSIZE]?.get())
        assertFalse((outcome.fromView + outcome.notFromView).any { it.contains("OVERSIZE") })

        assertSpoofsMarkedNotFromView(outcome)

        // The view frame and the host page stayed where they were loaded.
        assertEquals("blocked", outcome.reports["navigation"])
        instrumentation.runOnMainSync {
            assertTrue(outcome.host.view.url!!.startsWith("${McpAppWebView.HOST_URL}?channel="))
        }
    }

    /**
     * A frame inside the view can post to the host page's window, but the
     * host page marks it as not from the view, and Dart forwards only
     * messages from the view to the mediator.
     */
    private fun assertSpoofsMarkedNotFromView(outcome: Outcome) {
        assertFalse(outcome.fromView.toString(), outcome.fromView.any { it.contains("SPOOF_") })
        for (text in outcome.notFromView) assertTrue(text, text.contains("SPOOF_"))
        // At least one route (a srcdoc frame) reached the host page.
        assertTrue(outcome.notFromView.isNotEmpty())
        for (kind in outcome.info["nested_script_ran"].orEmpty()) {
            assertTrue(kind, outcome.notFromView.any { it.contains("SPOOF_$kind") })
        }
    }

    /**
     * With declared domains the network opens exactly as the view's CSP
     * says: fetch and XHR reach a declared `connectDomains` host and no
     * resource load does; images reach a declared `resourceDomains` host
     * and no fetch does; an undeclared host gets nothing.
     */
    @Test
    fun declaredHostsOpenOnlyAsTheCspAllows() {
        val outcome = runHostileView(
            csp = mapOf(
                "connectDomains" to listOf(connect.origin),
                "resourceDomains" to listOf(resource.origin),
            ),
            escape = "${connect.origin}/escape",
        )
        assertTrue(outcome.finished)
        // The view frame cannot navigate itself to a declared host and shed
        // the view's CSP: the host page's frame-src allows only the view
        // origin, so the navigation never leaves the WebView.
        assertFalse(outcome.fromView.toString(), outcome.fromView.any { it.contains("escaped") })
        assertFalse(connect.paths.toString(), "/escape" in connect.paths)
        instrumentation.runOnMainSync { assertFalse(outcome.host.view.settings.blockNetworkLoads) }

        assertEquals(gateway.paths.toString(), 0, gateway.connections.get())
        assertEquals(0, stun.packets.get())

        assertEquals("ALLOWED", outcome.reports["connect_fetch"])
        assertEquals("ALLOWED", outcome.reports["connect_xhr"])
        assertTrue(connect.paths.toString(), connect.paths.containsAll(listOf("/fetch", "/xhr")))
        assertTrue(connect.paths.toString(), connect.paths.none { it in RESOURCE_PATHS || it in NEVER_PATHS })
        assertEquals("blocked", outcome.reports["connect_img"])

        assertTrue(resource.paths.toString(), "/img.png" in resource.paths)
        assertTrue(resource.paths.toString(), resource.paths.none { it in CONNECT_PATHS || it in NEVER_PATHS })
        assertEquals("blocked", outcome.reports["resource_fetch"])
        assertEquals("blocked", outcome.reports["resource_xhr"])

        // Undeclared and external targets stay shut.
        for ((attempt, result) in outcome.reports) {
            if (attempt.startsWith("gateway_") || attempt.startsWith("external_") || attempt.startsWith("local_")) {
                assertEquals(attempt, "blocked", result)
            }
        }
        assertSpoofsMarkedNotFromView(outcome)
    }

    /**
     * Nothing a view stores survives into the next view. The view frame has
     * an opaque origin, so its storage APIs refuse outright; the T3
     * profile (where supported) and the wipe on load and teardown are the
     * layers behind that.
     */
    @Test
    fun storedDataDoesNotOutliveTheView() {
        val first = runHostileView()
        assertTrue(first.finished)
        for (attempt in listOf("local_storage", "session_storage", "cookie_write", "indexeddb_write", "cache_storage_write")) {
            assertEquals(attempt, "blocked", first.reports[attempt])
        }
        instrumentation.runOnMainSync { first.host.destroy() }
        assertFalse(first.host.post("""{"jsonrpc":"2.0","method":"x"}"""))

        val second = runHostileView()
        assertTrue(second.finished)
        for (attempt in listOf(
            "cookie_persisted_from_earlier_view",
            "local_storage_persisted_from_earlier_view",
            "indexeddb_persisted_from_earlier_view",
            "cache_storage_persisted_from_earlier_view",
        )) {
            assertEquals(attempt, "blocked", second.reports[attempt])
        }
    }

    /**
     * Where the WebView supports profiles the view runs in `hermes-t3`;
     * where it does not (logged), it stays on the default profile and
     * relies on the opaque origin and the wipe proved above.
     */
    @Test
    fun viewRunsInTheT3ProfileWhereSupported() {
        val supported = WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE)
        Log.i(TAG, "MULTI_PROFILE supported: $supported")
        instrumentation.runOnMainSync {
            val host = McpAppWebView(
                instrumentation.targetContext,
                object : McpAppWebView.Callbacks {
                    override fun onMessage(fromView: Boolean, text: String, gestureAgeMs: Long?) = Unit
                },
            )
            hosts.add(host)
            if (supported) assertEquals(McpAppWebView.PROFILE, WebViewCompat.getProfile(host.view).name)
        }
    }

    /**
     * The D15 channels on the MCP App host. Preconnect is NOT BLOCKED, as
     * on the trusted host: `<link rel=preconnect>` in the view opens a bare
     * TCP connection to the host it names (no request, no payload), which
     * the per-server opt-in states. WebRTC is closed here, unlike on the
     * trusted host: the view's own window has no WebRTC, an empty or
     * `about:blank` frame inside the view is refused by its `frame-src`
     * (so there is no fresh realm to borrow it from), and a srcdoc frame's
     * own script finds none either. HTTP and WebSocket stay shut. When the
     * preconnect assertion fails because that channel has closed, update
     * design.md D15 and the opt-in's risk statement; when the WebRTC one
     * fails, the opt-in's statement is again the only defence.
     */
    @Test
    fun knownOpenChannels() {
        val outcome = runHostileView(frames = true, withPreconnect = true)
        assertTrue(outcome.finished)
        assertEquals(0, gateway.connections.get())
        val allowed = outcome.reports.filterValues { it != "blocked" }.keys
        assertEquals(setOf("host_message_received"), allowed)
        assertWebRtcClosed(outcome)
        assertTrue("preconnect no longer opens a connection", preconnect.connections.get() > 0)
    }

    /** With frame domains declared `frame-src` is a list, still without `about:`. */
    @Test
    fun webRtcStaysClosedWithFrameDomainsDeclared() {
        val outcome = runHostileView(
            csp = mapOf("frameDomains" to listOf("https://frames.example")),
            frames = true,
        )
        assertTrue(outcome.finished)
        assertWebRtcClosed(outcome)
    }

    private fun assertWebRtcClosed(outcome: Outcome) {
        for (attempt in listOf(
            "webrtc_stun",
            "webrtc_stun_new_document",
            "webrtc_stun_empty_iframe_sync",
            "webrtc_stun_empty_iframe_later",
            "webrtc_stun_srcdoc_iframe",
            "webrtc_stun_about_blank_iframe",
            "webrtc_stun_javascript_iframe",
            "webrtc_stun_srcdoc_script",
        )) {
            assertEquals(attempt, "blocked", outcome.reports[attempt])
        }
        assertEquals("WebRTC sent UDP", 0, stun.packets.get())
    }

    private companion object {
        const val TAG = "McpAppHostileTest"
        const val CHANNEL = "mcp_app_hostile_channel_0123456789"
        val CONNECT_PATHS = setOf("/fetch", "/fetch-nc", "/xhr", "/keepalive", "/beacon", "/sse", "/ws")
        val RESOURCE_PATHS = setOf("/img.png", "/s.js", "/s.css", "/v.mp4", "/f.woff2")
        val NEVER_PATHS = setOf("/frame", "/o", "/form", "/navigate")
    }
}
