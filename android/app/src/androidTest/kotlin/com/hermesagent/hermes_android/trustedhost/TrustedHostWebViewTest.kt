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
                    "trusted_host_test/hostile.html",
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
     * What holds without the response CSP: request interception and the
     * network block keep every HTTP request inside the WebView, but the
     * `ws://` handshake reaches the probe. So the CSP header is what stops
     * WebSocket, and it is sent by the host, not left to the page. The
     * page's own view of an attempt can differ here (a refused request can
     * look like an opaque success), so only the probe counts are asserted.
     */
    @Test
    fun nothingLeavesEvenWithoutTheResponseCsp() {
        val outcome = runHostilePage(enforceCsp = false, extraQuery = mapOf("skip" to "form"))
        assertTrue(outcome.finished)
        // WebSocket is the exception: only `connect-src 'none'` stops it.
        Log.i(TAG, "without CSP: tcp=${probe.tcpConnections.get()} (WebSocket handshakes)")
        assertTrue(probe.tcpConnections.get() <= 1)
        assertTrue(outcome.host.refusedRequests.get() >= 10)
        assertEquals(0, probe.udpPackets.get())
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
     * Neither is reachable without running script in the page, except that
     * (2) needs only injected markup. This test records the fact; when it
     * fails because a channel has closed, update design.md D15.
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
        assertTrue("WebRTC from an empty frame no longer sends UDP", probe.udpPackets.get() > 0)
        assertTrue("preconnect no longer opens a connection", probe.preconnects.get() > 0)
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
        val PAGE_TYPES =
            setOf("ready", "ops", "selection", "action", "viewport", "export_result", "error")
    }
}
