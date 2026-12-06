package io.devopen.subzilla

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build

/**
 * Launcher icons are <activity-alias> entries in the manifest, all targeting
 * [MainActivityImpl]; exactly one is enabled. The default alias keeps the
 * historical component name `.MainActivity` so existing home-screen shortcuts
 * survive updates; the others are `.AppIcon_<id>`.
 *
 * Switching components while the app is in the foreground can finish the task
 * or break Recents on some launchers/OEMs, so a requested icon is only
 * remembered ([pending]) and applied by [applyPending] once the app stops.
 * Caveats: the launcher may take a moment to refresh, and some launchers drop
 * the home-screen shortcut when the component changes.
 */
class AppIconSwitcher(private val context: Context) {
    private val pm: PackageManager = context.packageManager

    /** Icon id requested but not yet applied. */
    var pending: String? = null
        private set

    private fun aliases(): List<ComponentName> {
        val flags = PackageManager.GET_ACTIVITIES or PackageManager.MATCH_DISABLED_COMPONENTS
        val info = if (Build.VERSION.SDK_INT >= 33) {
            pm.getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(flags.toLong()))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(context.packageName, flags)
        }
        return info.activities.orEmpty()
            .filter { it.targetActivity != null }
            .map { ComponentName(context.packageName, it.name) }
    }

    private fun idOf(c: ComponentName): String =
        if (c.className.endsWith(DEFAULT_SUFFIX)) DEFAULT_ID else c.className.substringAfter(ALIAS_PREFIX)

    fun iconIds(): List<String> = aliases().map { idOf(it) }

    private fun isEnabled(c: ComponentName): Boolean {
        val state = pm.getComponentEnabledSetting(c)
        return state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
            (state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && idOf(c) == DEFAULT_ID)
    }

    /** The icon the UI should show: a pending request wins over the applied one. */
    fun currentId(): String =
        pending ?: aliases().firstOrNull { isEnabled(it) }?.let { idOf(it) } ?: DEFAULT_ID

    fun request(id: String) {
        pending = if (id == appliedId()) null else id
    }

    private fun appliedId(): String? = aliases().firstOrNull { isEnabled(it) }?.let { idOf(it) }

    /** Call once the app is in the background (onStop). */
    fun applyPending() {
        val id = pending ?: return
        pending = null
        apply(id)
    }

    /** Repairs a state with no enabled launcher alias (e.g. after a removed icon id). */
    fun selfHeal() {
        val all = aliases()
        if (all.none { isEnabled(it) }) apply(DEFAULT_ID)
    }

    private fun apply(id: String) {
        val all = aliases()
        // Enable the new one first so there is never a moment without a launcher entry.
        all.filter { idOf(it) == id }.forEach {
            pm.setComponentEnabledSetting(it, PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
        }
        all.filter { idOf(it) != id }.forEach {
            pm.setComponentEnabledSetting(it, PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
        }
    }

    private companion object {
        const val DEFAULT_ID = "default"
        const val DEFAULT_SUFFIX = ".MainActivity"
        const val ALIAS_PREFIX = ".AppIcon_"
    }
}
