package io.devopen.subzilla

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FragmentActivity is required by local_auth (app lock).
// The launcher entry is an <activity-alias> (see AppIconSwitcher) targeting this.
class MainActivityImpl : FlutterFragmentActivity() {
    private val icons by lazy { AppIconSwitcher(this) }

    override fun onStop() {
        super.onStop()
        // Safe moment to swap the launcher alias; see AppIconSwitcher.
        try {
            icons.applyPending()
        } catch (e: Exception) {
            // Keep the current icon; the UI re-reads it on the next start.
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        try {
            icons.selfHeal()
        } catch (e: Exception) {
            // Never block startup on icon bookkeeping.
        }
        // Opens the "Alarms & reminders" screen for this app in both
        // directions; the notifications plugin only opens it to grant.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.devopen.subzilla/exact_alarms")
            .setMethodCallHandler { call, result ->
                // Before Android 12 exact alarms need no permission and there
                // is no screen to open.
                val hasScreen = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
                if (call.method == "hasSettings") return@setMethodCallHandler result.success(hasScreen)
                if (call.method != "openSettings") return@setMethodCallHandler result.notImplemented()
                if (!hasScreen) return@setMethodCallHandler result.success(false)
                try {
                    startActivity(
                        Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName"))
                    )
                    result.success(true)
                } catch (e: Exception) {
                    result.success(false)
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.devopen.subzilla/app_icon")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "get" -> result.success(icons.currentId())
                        "set" -> {
                            val id = call.arguments as? String
                            if (id == null || id !in icons.iconIds()) {
                                result.error("INVALID_ICON", "unknown icon $id", null)
                            } else {
                                icons.request(id)
                                result.success(null)
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("SET_ICON_FAILED", e.message, null)
                }
            }
    }
}
