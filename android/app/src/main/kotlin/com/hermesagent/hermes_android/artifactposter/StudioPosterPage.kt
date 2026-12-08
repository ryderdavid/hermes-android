package com.hermesagent.hermes_android.artifactposter

import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import com.hermesagent.hermes_android.trustedhost.TrustedHostWebView
import java.io.ByteArrayInputStream
import java.io.InputStream

/**
 * A bundled Studio page for one poster capture on the phone (openspec
 * `mock-studio` MS8a): the MockStudio poster page, served from the trusted
 * host's asset origin out of its own directory with the trusted host's CSP,
 * plus a few generated files beside it (the poster's `poster-data.js`).
 * Only [ALLOWED_PAGES] can be loaded. Every other request gets an empty 403.
 */
internal class StudioPosterPage private constructor(
    private val page: String,
    private val files: Map<String, String>,
    private val open: (String) -> InputStream?,
) {
    private val directory = page.substringBeforeLast('/') + "/"

    val url: String = "${TrustedHostWebView.ORIGIN}/$page"

    /** The response for [request]: a generated file, a bundled one, or an empty 403. */
    fun respond(request: WebResourceRequest): WebResourceResponse {
        val path = pathOf(request) ?: return refusal()
        val generated = files[path.removePrefix(directory)]
        val stream = if (generated != null) {
            ByteArrayInputStream(generated.toByteArray(Charsets.UTF_8))
        } else {
            try {
                open(path)
            } catch (_: Exception) {
                null
            }
        } ?: return refusal()
        val mime = MIME_TYPES[path.substringAfterLast('.', "").lowercase()]
            ?: return refusal()
        val headers = mapOf(
            "Content-Security-Policy" to TrustedHostWebView.RESPONSE_CSP,
            "Cache-Control" to "no-store",
            "X-Content-Type-Options" to "nosniff",
            "Referrer-Policy" to "no-referrer",
        )
        return WebResourceResponse(mime, "utf-8", 200, "OK", headers, stream)
    }

    private fun pathOf(request: WebResourceRequest): String? {
        val url = request.url
        if (!request.method.equals("GET", ignoreCase = true)) return null
        if (url.scheme != "https" || url.host != TrustedHostWebView.ASSET_HOST) return null
        if (url.port != -1 || url.userInfo != null) return null
        val path = url.path?.removePrefix("/") ?: return null
        if (!TrustedHostWebView.isPlainPath(path) || !path.startsWith(directory)) return null
        return path
    }

    companion object {
        /** The only pages a Studio poster may be drawn from. */
        val ALLOWED_PAGES = setOf("assets/mock_studio/poster.html")

        private val FILE_NAME = Regex("[A-Za-z0-9_-][A-Za-z0-9._-]{0,63}")

        private val MIME_TYPES = mapOf(
            "html" to "text/html",
            "js" to "text/javascript",
            "css" to "text/css",
            "json" to "application/json",
        )

        /** The page, or `null` when [page] is not allowed or a file name is not plain. */
        fun of(
            page: String,
            files: Map<String, String>,
            open: (String) -> InputStream?,
        ): StudioPosterPage? {
            if (page !in ALLOWED_PAGES) return null
            if (!files.keys.all { FILE_NAME.matches(it) }) return null
            return StudioPosterPage(page, files, open)
        }

        private fun refusal() = WebResourceResponse(
            "text/plain",
            "utf-8",
            403,
            "Forbidden",
            mapOf("Cache-Control" to "no-store"),
            ByteArrayInputStream(ByteArray(0)),
        )
    }
}
