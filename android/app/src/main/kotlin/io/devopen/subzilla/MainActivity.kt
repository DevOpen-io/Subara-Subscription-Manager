package io.devopen.subzilla

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FragmentActivity is required by local_auth (app lock).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
                when (call.method) {
                    "get" -> result.success(currentIconId())
                    "set" -> {
                        val id = call.arguments as? String
                        if (id == null || id !in iconIds()) {
                            result.error("INVALID_ICON", "unknown icon $id", null)
                        } else {
                            setIcon(id)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // Launcher icons are <activity-alias> entries named .AppIcon_<id> in the
    // manifest; exactly one is enabled. The launcher may take a moment to
    // refresh and some launchers drop the home-screen shortcut on a switch.
    private fun aliases(): List<ComponentName> {
        val info = packageManager.getPackageInfo(packageName, PackageManager.GET_ACTIVITIES or PackageManager.MATCH_DISABLED_COMPONENTS)
        return info.activities.orEmpty()
            .filter { it.targetActivity != null && it.name.contains(ALIAS_PREFIX) }
            .map { ComponentName(packageName, it.name) }
    }

    private fun idOf(c: ComponentName) = c.className.substringAfter(ALIAS_PREFIX)

    private fun iconIds() = aliases().map { idOf(it) }

    private fun currentIconId(): String {
        val all = aliases()
        for (c in all) {
            val state = packageManager.getComponentEnabledSetting(c)
            val on = state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
                (state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && idOf(c) == "default")
            if (on) return idOf(c)
        }
        return "default"
    }

    private fun setIcon(id: String) {
        val all = aliases()
        // Enable the new one first so there is never a moment without a launcher entry.
        all.filter { idOf(it) == id }.forEach {
            packageManager.setComponentEnabledSetting(it, PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
        }
        all.filter { idOf(it) != id }.forEach {
            packageManager.setComponentEnabledSetting(it, PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
        }
    }

    private companion object {
        const val ALIAS_PREFIX = ".AppIcon_"
    }
}
