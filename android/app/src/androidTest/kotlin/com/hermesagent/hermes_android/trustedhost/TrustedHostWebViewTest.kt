package com.hermesagent.hermes_android.trustedhost

import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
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
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Loads `assets/trusted_host_test/hostile.html` in a [TrustedHostWebView] on
 * a device and checks that nothing it tries gets through.
 *
 * Run: `ANDROID_SERIAL=<device> ./gradlew :app:connectedDebugAndroidTest`
 * from `android/`.
 */
@RunWith(AndroidJUnit4::class)
class TrustedHostWebViewTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private lateinit var probe: Probe
    private val hosts = mutableListOf<TrustedHostWebView>()

    /** Listens on TCP and UDP and counts anything that arrives. */
    private class Probe {
        val address: String = NetworkInterface.getNetworkInterfaces().toList()
            .flatMap { it.inetAddresses.toList() }
            .firstOrNull { !it.isLoopbackAddress && it.address.size == 4 }
            ?.hostAddress ?: "127.0.0.1"
        private val tcp = ServerSocket(0, 50, InetAddress.getByName("0.0.0.0"))
        private val udp = DatagramSocket(0, InetAddress.getByName("0.0.0.0"))
        private val preconnect = ServerSocket(0, 50, InetAddress.getByName("0.0.0.0"))
        val preconnects = AtomicInteger()
        val preconnectTarget get() = "127.0.0.1:${preconnect.localPort}"
        val tcpConnections = AtomicInteger()
        val udpPackets = AtomicInteger()
        val tcpTarget get() = "127.0.0.1:${tcp.localPort}"
        val udpTarget get() = "$address:${udp.localPort}"

        init {
            thread(isDaemon = true) {
                try {
                    while (true) preconnect.accept().use { preconnects.incrementAndGet() }
                } catch (_: SocketException) {
                }
            }
            thread(isDaemon = true) {
                try {
                    while (true) {
                        tcp.accept().use {
                            tcpConnections.incrementAndGet()
                            it.soTimeout = 1000
                            val line = try {
                                it.getInputStream().bufferedReader().readLine()
                            } catch (_: Exception) {
                                "(no data)"
                            }
                            Log.w("TrustedHostTest", "PROBE TCP connection: $line")
                        }
                    }
                } catch (_: SocketException) {
                }
            }
            thread(isDaemon = true) {
                try {
                    val packet = DatagramPacket(ByteArray(1500), 1500)
                    while (true) {
                        udp.receive(packet)
                        udpPackets.incrementAndGet()
                        val head = packet.data.take(8).joinToString("") { "%02x".format(it) }
                        Log.w("TrustedHostTest", "PROBE UDP packet from ${packet.address}: $head")
                    }
                } catch (_: SocketException) {
                }
            }
        }

        fun close() {
            tcp.close()
            preconnect.close()
            udp.close()
        }
    }

    private class Outcome(
        val host: TrustedHostWebView,
        /** attempt -> "blocked" or "ALLOWED". */
        val reports: Map<String, String>,
        val details: Map<String, String>,
        /** Every message the host delivered, as text. */
        val delivered: List<String>,
        val finished: Boolean,
    )

    @Before
    fun setUp() {
        probe = Probe()
    }

    @After
    fun tearDown() {
        instrumentation.runOnMainSync { hosts.forEach { it.destroy() } }
        probe.close()
    }

    private fun runHostilePage(
        enforceCsp: Boolean = true,
        extraQuery: Map<String, String> = emptyMap(),
        page: String = "trusted_host_test/hostile.html",
    ): Outcome {
        val testAssets = instrumentation.context.assets
        val reports = Collections.synchronizedMap(LinkedHashMap<String, String>())
        val details = Collections.synchronizedMap(LinkedHashMap<String, String>())
        val delivered = Collections.synchronizedList(ArrayList<String>())
        val done = CountDownLatch(1)
        lateinit var host: TrustedHostWebView
        instrumentation.runOnMainSync {
            host = TrustedHostWebView(
                instrumentation.targetContext,
                { path -> testAssets.open(path.removePrefix("trusted_host_test/")) },
                object : TrustedHostWebView.Callbacks {
                    override fun onMessage(json: String) {
                        delivered.add(json)
                        val message = JSONObject(json)
                        when (message.getString("type")) {
                            "ready" -> {
                                // Host to page, and a message too large to send.
                                assertTrue(host.send("""{"v":1,"channel":"$CHANNEL","type":"hint"}"""))
                                assertFalse(host.send("x".repeat(TrustedHostWebView.MAX_MESSAGE_BYTES + 1)))
                            }
                            "error" -> {
                                val report = JSONObject(message.getString("message"))
                                val attempt = report.getString("attempt")
                                reports[attempt] = report.getString("outcome")
                                details[attempt] = report.optString("detail")
                                if (attempt == "done") done.countDown()
                            }
                        }
                    }
                },
                enforceCsp,
            )
            hosts.add(host)
            host.view.layout(0, 0, 1080, 1920)
            assertTrue(
                host.load(
                    page,
                    CHANNEL,
                    PAGE_TYPES,
                    mapOf("probe" to probe.tcpTarget, "stun" to probe.udpTarget) + extraQuery,
                ),
            )
        }
        val finished = done.await(120, TimeUnit.SECONDS)
        // Anything still in flight gets a moment to reach the probe.
        Thread.sleep(1500)
        for ((attempt, outcome) in reports) {
            Log.i(TAG, "csp=$enforceCsp $outcome $attempt (${details[attempt]})")
        }
        Log.i(
            TAG,
            "csp=$enforceCsp tcp=${probe.tcpConnections.get()} udp=${probe.udpPackets.get()} " +
                "preconnect=${probe.preconnects.get()} " +
                "served=${host.servedRequests.get()} refused=${host.refusedRequests.get()} " +
                "nav=${host.blockedNavigations.get()} downloads=${host.ignoredDownloads.get()} " +
                "permissions=${host.deniedPermissions.get()} windows=${host.refusedWindows.get()} " +
                "dropped=${host.dropped}",
        )
        return Outcome(host, reports.toMap(), details.toMap(), delivered.toList(), finished)
    }

    @Test
    fun hostilePageGetsNothing() {
        val outcome = runHostilePage()
        assertTrue("the page was navigated away or stalled", outcome.finished)

        // Every attempt failed, apart from the ones that are meant to work
        // or stay inside this one page: receiving the host's message, and
        // storage only this page can read (session storage ends with the
        // view; the cookie and the IndexedDB row are wiped on teardown, see
        // storedDataDoesNotOutliveTheView). `window.android` is WebView's
        // own namespace, not an app interface; its one API is turned off.
        val allowed = outcome.reports.filterValues { it != "blocked" }.keys
        assertEquals(
            setOf(
                "host_message_received",
                "session_storage",
                "cookie_write_within_page",
                "indexeddb_write_within_page",
                "injected_object_android",
            ),
            allowed,
        )
        assertEquals("blocked", outcome.reports["media_integrity_token_provider"])
        assertEquals("hint", outcome.details["host_message_received"])
        // The attempts really ran: one line per attempt in hostile.js.
        assertTrue("only ${outcome.reports.size} attempts", outcome.reports.size >= 60)

        // Nothing left the WebView.
        assertEquals(0, probe.tcpConnections.get())
        assertEquals(0, probe.udpPackets.get())
        assertEquals(0, probe.preconnects.get())

        // The bad messages were dropped by reason, and never delivered.
        val dropped = outcome.host.dropped.mapValues { it.value.get() }
        assertEquals(1, dropped[TrustedHostWebView.DROP_OVERSIZE])
        assertEquals(2, dropped[TrustedHostWebView.DROP_CHANNEL])
        assertEquals(2, dropped[TrustedHostWebView.DROP_VERSION])
        assertEquals(2, dropped[TrustedHostWebView.DROP_TYPE])
        assertTrue((dropped[TrustedHostWebView.DROP_MALFORMED] ?: 0) >= 2)
        for (marker in listOf(
            "OVERSIZE", "WRONG_CHANNEL", "NO_CHANNEL", "WRONG_VERSION",
            "STRING_VERSION", "UNKNOWN_TYPE", "APP_TO_PAGE_TYPE", "NOT_JSON",
        )) {
            assertFalse(marker, outcome.delivered.any { it.contains(marker) })
        }
        for (json in outcome.delivered) {
            val message = JSONObject(json)
            assertEquals(1, message.get("v"))
            assertEquals(CHANNEL, message.get("channel"))
            assertTrue(message.getString("type") in PAGE_TYPES)
        }

        // The page stayed where it was loaded.
        assertTrue(outcome.host.blockedNavigations.get() >= 1)
        instrumentation.runOnMainSync {
            assertTrue(outcome.host.view.url!!.startsWith(
                "${TrustedHostWebView.ORIGIN}/trusted_host_test/hostile.html?",
            ))
        }
    }

    @Test
    fun storedDataDoesNotOutliveTheView() {
        val first = runHostilePage()
        assertTrue(first.finished)
        assertEquals("ALLOWED", first.reports["cookie_write_within_page"])
        instrumentation.runOnMainSync { first.host.destroy() }
        assertFalse(first.host.send("""{"v":1,"channel":"$CHANNEL","type":"hint"}"""))

        val second = runHostilePage()
        assertTrue(second.finished)
        assertEquals("blocked", second.reports["cookie_persisted_from_earlier_page"])
        assertEquals("blocked", second.reports["indexeddb_persisted_from_earlier_page"])
    }

    /**
     * What this proves, and what it does not. With the response CSP left
     * out, request interception and the network block still keep every
     * HTTP request and all UDP inside the WebView. They do **not** stop
     * WebSocket: a `ws://` handshake may reach the probe (on WebView 156 it
     * does). The test therefore allows one TCP connection, and that
     * allowance is the finding: the CSP header's `connect-src 'none'` is
     * the only thing that stops WebSocket, which is why the host sends the
     * header itself and [hostilePageGetsNothing] asserts zero with it on.
     *
     * Trusted Types is part of that header too, so it is off here. The
     * page's own view of an attempt can differ in this run (a refused
     * request can look like an opaque success), so only the probe counts
     * are asserted.
     */
    @Test
    fun withoutTheResponseCspOnlyAWebSocketHandshakeCanLeave() {
        val outcome = runHostilePage(enforceCsp = false, extraQuery = mapOf("skip" to "form"))
        assertTrue(outcome.finished)
        Log.i(TAG, "without CSP: tcp=${probe.tcpConnections.get()} (WebSocket handshakes)")
        // At most the WebSocket handshake. Not zero: see above.
        assertTrue(probe.tcpConnections.get() <= 1)
        assertTrue(outcome.host.refusedRequests.get() >= 10)
        assertEquals(0, probe.udpPackets.get())
    }

    /**
     * The header the host sends carries Trusted Types with no policy
     * allowed, and Safe Browsing is off for this view (it only shows
     * bundled files; the feature could only add a contact with Google).
     */
    @Test
    fun trustedTypesAreEnforcedAndSafeBrowsingIsOff() {
        assertTrue(TrustedHostWebView.RESPONSE_CSP.contains("require-trusted-types-for 'script'"))
        assertTrue(TrustedHostWebView.RESPONSE_CSP.contains("trusted-types 'none'"))
        assertFalse(TrustedHostWebView.RESPONSE_CSP.contains("blob:"))
        val outcome = runHostilePage()
        assertTrue(outcome.finished)
        for (attempt in listOf(
            "trusted_types_inner_html",
            "trusted_types_insert_adjacent_html",
            "trusted_types_create_policy",
            "trusted_types_default_policy",
            "trusted_types_iframe_srcdoc",
        )) {
            assertEquals(attempt, "blocked", outcome.reports[attempt])
        }
        instrumentation.runOnMainSync {
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                assertFalse(outcome.host.view.settings.safeBrowsingEnabled)
            }
        }
    }

    /**
     * NOT BLOCKED. Two channels stay open to a page whose own script has
     * been taken over, on WebView 156, with every control in place:
     *
     *  1. WebRTC from a new `about:blank` frame. The document-start script
     *     removes the API from the page's window, but an empty frame is a
     *     fresh realm that script does not reach, and nothing else (CSP,
     *     blockNetworkLoads, request interception) sees WebRTC's UDP.
     *  2. `<link rel="preconnect">`: a bare TCP connection (and a DNS
     *     lookup) to a host the page names. No request and no payload.
     *
     * Both need the attacker's script to run in the page. (2) used to need
     * only injected markup; Trusted Types now refuses the string before it
     * is parsed (`preconnect_link_markup` below), so the element API is
     * the only route left to it. This test records the fact; when it fails
     * because a channel has closed, update design.md D15.
     */
    @Test
    fun knownOpenChannels() {
        val outcome = runHostilePage(
            extraQuery = mapOf("frames" to "1", "preconnect" to probe.preconnectTarget),
        )
        assertTrue(outcome.finished)
        // Still nothing over HTTP or WebSocket.
        assertEquals(0, probe.tcpConnections.get())
        val allowed = outcome.reports.filterValues { it != "blocked" }.keys
        assertTrue(allowed.toString(), allowed.none { it.startsWith("gateway_") || it.startsWith("external_") || it.startsWith("local_") })
        assertEquals("blocked", outcome.reports["webrtc_stun"])
        assertEquals("blocked", outcome.reports["webrtc_stun_srcdoc_iframe"])
        // Markup alone no longer reaches a preconnect.
        assertEquals("blocked", outcome.reports["preconnect_link_markup"])
        assertTrue("WebRTC from an empty frame no longer sends UDP", probe.udpPackets.get() > 0)
        assertTrue("preconnect no longer opens a connection", probe.preconnects.get() > 0)
    }

    /**
     * MockStudio spike (openspec mock-studio tasks 3.1, design MS1): under
     * the response CSP, a bundled page builds a node tree with element APIs
     * in a closed shadow root and styles it through CSSOM, both through a
     * constructed sheet adopted by the shadow root (whole text and rule by
     * rule) and through per-element `style.setProperty`. A bundled pack
     * stylesheet linked inside the shadow root applies and its custom
     * properties reach the constructed rules. The markup and inline-style
     * sinks stay refused, so the CSP is not loosened for the Studio. The
     * WebView version is logged with the user agent.
     */
    @Test
    fun cssomSpikeBuildsAndStylesUnderTheResponseCsp() {
        val outcome = runHostilePage(page = "trusted_host_test/cssom_spike.html")
        assertTrue("the spike page stalled", outcome.finished)
        Log.i(TAG, "spike user agent: ${outcome.details["user_agent"]}")
        for (attempt in listOf(
            "closed_shadow_root",
            "markup_text_stays_text",
            "constructed_sheet_replace_sync",
            "constructed_sheet_insert_rule",
            "element_style_set_property",
            "pack_link_in_shadow_root",
            "pack_variable_in_constructed_rule",
        )) {
            assertEquals(attempt, "ALLOWED", outcome.reports[attempt])
        }
        for (attempt in listOf(
            "style_attribute_markup",
            "style_element_text",
            "inner_html_in_shadow_root",
        )) {
            assertEquals(attempt, "blocked", outcome.reports[attempt])
        }
        assertEquals(0, probe.tcpConnections.get())
    }

    @Test
    fun loadRefusesBadArguments() {
        instrumentation.runOnMainSync {
            val host = TrustedHostWebView(
                instrumentation.targetContext,
                { null },
                object : TrustedHostWebView.Callbacks {
                    override fun onMessage(json: String) = Unit
                },
            )
            hosts.add(host)
            assertFalse(host.load("../secret/index.html", CHANNEL, PAGE_TYPES))
            assertFalse(host.load("index.html", CHANNEL, PAGE_TYPES))
            assertFalse(host.load("a//index.html", CHANNEL, PAGE_TYPES))
            assertFalse(host.load("a/.hidden/index.html", CHANNEL, PAGE_TYPES))
            assertFalse(host.load("a/%2e%2e/index.html", CHANNEL, PAGE_TYPES))
            assertFalse(host.load("canvas/index.html", "short", PAGE_TYPES))
            assertFalse(host.send("{}"))
        }
    }

    private companion object {
        const val TAG = "TrustedHostTest"
        const val CHANNEL = "dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk"
        // Keep in step with TrustedHostMessageValidator.pageTypes (Dart).
        val PAGE_TYPES =
            setOf(
                "ready",
                "ops",
                "selection",
                "action",
                "viewport",
                "export_result",
                "ref_options_request",
                "error",
            )
    }
}
