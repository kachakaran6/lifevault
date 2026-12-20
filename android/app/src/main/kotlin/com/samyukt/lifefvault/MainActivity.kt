package com.samyukt.lifefvault

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val securityChannel = "com.samyukt.lifefvault/security"
    private val ecosystemChannelName = "com.samyukt.lifefvault/ecosystem"
    private var ecosystemManager: PlayEcosystemManager? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Screenshots are allowed by default; user can opt in via Settings if desired.
    }

    override fun onResume() {
        super.onResume()
        ecosystemManager?.onResume()
    }

    override fun onDestroy() {
        ecosystemManager?.onDestroy()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, securityChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecureScreen" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        runOnUiThread {
                            if (enabled) {
                                window.setFlags(
                                    WindowManager.LayoutParams.FLAG_SECURE,
                                    WindowManager.LayoutParams.FLAG_SECURE,
                                )
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                            result.success(enabled)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        val ecoChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ecosystemChannelName,
        )
        val manager = PlayEcosystemManager(this, ecoChannel)
        ecosystemManager = manager
        ecoChannel.setMethodCallHandler { call, result ->
            manager.handleMethodCall(call, result)
        }
    }
}
