package com.jps.timetab

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Called by lib/services/class_alarm_service.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "timetab/alarms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "set" -> {
                        val alarms = call.arguments<List<Map<String, Any?>>>().orEmpty()
                        ClassAlarms.replace(
                            this,
                            alarms.map {
                                ClassAlarm(
                                    id = (it["id"] as Number).toInt(),
                                    time = (it["time"] as Number).toLong(),
                                    weekly = it["weekly"] as Boolean,
                                    title = it["title"] as String,
                                    body = it["body"] as String,
                                )
                            },
                        )
                        result.success(null)
                    }
                    "canFillScreen" -> result.success(ClassAlarms.canFillScreen(this))
                    else -> result.notImplemented()
                }
            }
    }
}
