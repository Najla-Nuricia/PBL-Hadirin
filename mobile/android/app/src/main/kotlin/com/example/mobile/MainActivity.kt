package com.example.mobile

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hadirin/alarm").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "canScheduleExactAlarms" -> result.success(AlarmRuntime.canScheduleExactAlarms(this))
                    "openExactAlarmSettings" -> { AlarmRuntime.openExactAlarmSettings(this); result.success(null) }
                    "schedule" -> { AlarmRuntime.schedule(this, call.argument<Int>("id")!!, call.argument<Number>("at")!!.toLong(), call.argument<String>("body")!!); result.success(null) }
                    "cancel" -> { AlarmRuntime.cancel(this, call.argument<Int>("id")!!); result.success(null) }
                    "fire" -> { AlarmRuntime.fire(this, call.argument<String>("body")!!); result.success(null) }
                    "stop" -> { stopService(Intent(this, AlarmSoundService::class.java)); result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.error("alarm_error", e.message, null) }
        }
    }
}
