package com.brijesh.stitchflow

import android.content.Context
import android.os.Build
import android.os.Bundle
import android.print.PrintAttributes
import android.print.PrintManager
import android.view.Display
import android.view.WindowManager
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val WINDOW_SECURITY_CHANNEL = "com.brijesh.stitchflow/window_security"
        private const val REPORT_PRINT_CHANNEL = "com.brijesh.stitchflow/report_print"
    }

    // Hold reference until print manager finishes creating the print document adapter
    private var activePrintWebView: WebView? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestHighestSupportedRefreshRate()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        requestHighestSupportedRefreshRate()
    }

    // Some OEM ROMs (Samsung, Xiaomi, OnePlus) drop the app back to 60Hz after
    // it returns from the background, so ask again whenever it resumes.
    override fun onResume() {
        super.onResume()
        requestHighestSupportedRefreshRate()
    }

    /**
     * Safely requests the highest supported display refresh-rate mode matching
     * the active display resolution on Android API 23+ without hardcoding any
     * specific refresh rate or altering screen resolution.
     */
    private fun requestHighestSupportedRefreshRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        try {
            val activeDisplay: Display? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                display
            } else {
                @Suppress("DEPRECATION")
                windowManager.defaultDisplay
            }
            if (activeDisplay == null) return

            val currentMode = activeDisplay.mode ?: return
            val supportedModes = activeDisplay.supportedModes
            if (supportedModes.isNullOrEmpty()) return

            // Match the current physical resolution and select the highest
            // OEM-supported refresh rate for smooth scrolling on high-Hz panels.
            val bestMode = supportedModes
                .filter {
                    it.physicalWidth == currentMode.physicalWidth &&
                        it.physicalHeight == currentMode.physicalHeight
                }
                .maxByOrNull { it.refreshRate }
                ?: return

            val params = window.attributes
            // preferredRefreshRate is a second hint: some OEM ROMs ignore the
            // mode id alone but honour the rate.
            if (params.preferredDisplayModeId != bestMode.modeId ||
                params.preferredRefreshRate != bestMode.refreshRate
            ) {
                params.preferredDisplayModeId = bestMode.modeId
                params.preferredRefreshRate = bestMode.refreshRate
                window.attributes = params
            }
        } catch (_: Throwable) {
            // Fall back silently to platform default display mode on any OEM quirk.
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WINDOW_SECURITY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setFlagSecure" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    runOnUiThread {
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(true)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            REPORT_PRINT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "printHtml" -> {
                    val jobName = call.argument<String>("jobName") ?: "StitchFlow Report"
                    val html = call.argument<String>("html")
                    if (html.isNullOrBlank()) {
                        result.error("INVALID_HTML", "Report HTML content is empty.", null)
                        return@setMethodCallHandler
                    }
                    runOnUiThread {
                        launchWebViewPrint(jobName, html, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun launchWebViewPrint(
        jobName: String,
        html: String,
        result: MethodChannel.Result,
    ) {
        try {
            activePrintWebView?.destroy()
            activePrintWebView = null

            val webView = WebView(this)
            webView.settings.apply {
                javaScriptEnabled = false
                allowFileAccess = true
                allowContentAccess = false
                defaultTextEncodingName = "UTF-8"
            }

            var callbackDelivered = false
            webView.webViewClient = object : WebViewClient() {
                override fun onPageFinished(view: WebView?, url: String?) {
                    if (callbackDelivered) return
                    callbackDelivered = true
                    try {
                        val printManager =
                            getSystemService(Context.PRINT_SERVICE) as? PrintManager
                        if (printManager == null) {
                            result.error("PRINT_UNAVAILABLE", "Android PrintManager unavailable.", null)
                            return
                        }
                        val adapter = webView.createPrintDocumentAdapter(jobName)
                        val attributes = PrintAttributes.Builder()
                            .setMediaSize(PrintAttributes.MediaSize.ISO_A4)
                            .setMinMargins(PrintAttributes.Margins.NO_MARGINS)
                            .build()
                        printManager.print(jobName, adapter, attributes)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("PRINT_FAILED", e.localizedMessage ?: "Failed to print.", null)
                    }
                }

                override fun onReceivedError(
                    view: WebView?,
                    request: WebResourceRequest?,
                    error: WebResourceError?,
                ) {
                    if (!callbackDelivered && (request?.isForMainFrame == true)) {
                        callbackDelivered = true
                        result.error(
                            "WEBVIEW_ERROR",
                            error?.description?.toString() ?: "WebView render failed.",
                            null,
                        )
                    }
                }
            }

            activePrintWebView = webView
            webView.loadDataWithBaseURL(
                "file:///android_asset/",
                html,
                "text/html",
                "UTF-8",
                null,
            )
        } catch (e: Exception) {
            result.error("PRINT_INIT_FAILED", e.localizedMessage ?: "Unable to initialize print.", null)
        }
    }

    override fun onDestroy() {
        activePrintWebView?.destroy()
        activePrintWebView = null
        super.onDestroy()
    }
}
