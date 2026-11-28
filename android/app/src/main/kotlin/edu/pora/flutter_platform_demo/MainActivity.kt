package edu.pora.flutter_platform_demo

import android.content.Context
import android.os.BatteryManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "pora.platform/battery",
        ).setMethodCallHandler { call, result ->
            if (call.method != "getBatteryLevel") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val batteryManager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
            val level = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
            if (level >= 0) {
                result.success(level)
            } else {
                result.error("battery_unavailable", "Battery level is unavailable", null)
            }
        }
    }
}
