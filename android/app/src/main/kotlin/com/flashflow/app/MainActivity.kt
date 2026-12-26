package com.flashflow.app

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val DND_CHANNEL = "com.flashflow.app/dnd"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DND_CHANNEL)
            .setMethodCallHandler { call, result ->
                val notificationManager =
                    getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

                when (call.method) {
                    "hasPolicyAccess" -> {
                        result.success(notificationManager.isNotificationPolicyAccessGranted)
                    }
                    "openPolicyAccessSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    }
                    "getCurrentInterruptionFilter" -> {
                        if (notificationManager.isNotificationPolicyAccessGranted) {
                            result.success(notificationManager.currentInterruptionFilter)
                        } else {
                            result.success(null)
                        }
                    }
                    "setPriorityDnd" -> {
                        if (notificationManager.isNotificationPolicyAccessGranted) {
                            notificationManager.setInterruptionFilter(
                                NotificationManager.INTERRUPTION_FILTER_PRIORITY
                            )
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "restoreInterruptionFilter" -> {
                        val filter = call.argument<Int>("filter")
                        if (filter != null && notificationManager.isNotificationPolicyAccessGranted) {
                            notificationManager.setInterruptionFilter(filter)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
