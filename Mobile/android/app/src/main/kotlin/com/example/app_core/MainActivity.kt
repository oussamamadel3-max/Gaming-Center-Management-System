package com.example.app_core

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// Exposes the flavor resource `api_base_url`. The URL is chosen at build time, not by an in-app switch.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gaming_center/flavor")
            .setMethodCallHandler { call, result ->
                if (call.method == "baseUrl") {
                    result.success(getString(R.string.api_base_url))
                } else {
                    result.notImplemented()
                }
            }
    }
}
