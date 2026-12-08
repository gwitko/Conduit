package com.gwitko.conduit

import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build

/**
 * Home screen shortcuts that open one saved machine (#163). They send the
 * same intent as the terminal widget, so Dart reattaches to a live session
 * or connects.
 */
object HostShortcuts {
    private const val ID_PREFIX = "host-"

    fun isSupported(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return false
        return manager.isRequestPinShortcutSupported
    }

    /** Asks the launcher to pin a shortcut; false when it can't. */
    fun pin(context: Context, hostId: String, name: String): Boolean {
        if (hostId.isEmpty() || !isSupported(context)) return false
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return false
        return runCatching {
            manager.requestPinShortcut(build(context, hostId, name), null)
        }.getOrDefault(false)
    }

    /** Renames pinned shortcuts and disables those of deleted machines. */
    fun sync(context: Context, hosts: List<*>) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        val names = hosts.mapNotNull { it as? Map<*, *> }
            .mapNotNull { map -> (map["id"] as? String)?.let { it to (map["name"] as? String ?: it) } }
            .toMap()
        val pinned = manager.pinnedShortcuts.filter { it.id.startsWith(ID_PREFIX) }
        val updated = mutableListOf<ShortcutInfo>()
        val gone = mutableListOf<String>()
        for (shortcut in pinned) {
            val hostId = shortcut.id.removePrefix(ID_PREFIX)
            val name = names[hostId]
            if (name == null) {
                gone.add(shortcut.id)
            } else if (name != shortcut.shortLabel?.toString() || !shortcut.isEnabled) {
                updated.add(build(context, hostId, name))
            }
        }
        runCatching {
            if (updated.isNotEmpty()) {
                manager.enableShortcuts(updated.map { it.id })
                manager.updateShortcuts(updated)
            }
            if (gone.isNotEmpty()) manager.disableShortcuts(gone, "Machine deleted")
        }
    }

    private fun build(context: Context, hostId: String, name: String): ShortcutInfo {
        val label = name.ifBlank { "Conduit" }
        val intent = Intent(context, MainActivity::class.java).apply {
            action = TerminalWidgetBridge.ACTION_OPEN_SESSION
            data = Uri.parse("conduit-shortcut://open/${Uri.encode(hostId)}")
            putExtra(TerminalWidgetBridge.EXTRA_HOST_ID, hostId)
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return ShortcutInfo.Builder(context, ID_PREFIX + hostId)
            .setShortLabel(label.take(24))
            .setLongLabel(label)
            .setIcon(Icon.createWithResource(context, R.mipmap.ic_launcher))
            .setIntent(intent)
            .build()
    }
}
