package com.gwitko.conduit

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

/**
 * Home-screen widget that mirrors the screen of the Conduit session that was
 * active when the app went to the background. Dart pushes snapshots through
 * [TerminalWidgetBridge]; tapping the widget opens that session.
 */
class TerminalWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        TerminalWidgetBridge.renderAll(context, appWidgetIds)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        TerminalWidgetBridge.renderAll(context, intArrayOf(appWidgetId))
    }
}

object TerminalWidgetBridge {
    const val ACTION_OPEN_SESSION = "com.gwitko.conduit.OPEN_SESSION"
    const val EXTRA_HOST_ID = "host_id"

    /**
     * Latest snapshot, held in memory only so terminal output never reaches
     * disk. After the process dies the session is gone too, and the widget
     * falls back to "No open session".
     */
    @Volatile
    private var latest: JSONObject? = null

    private const val WAITING_CHANNEL_ID = "session_waiting"
    private const val WAITING_NOTIFICATION_BASE = 3000

    private const val HEADER_DP = 30f
    private const val PADDING_DP = 20f
    private const val TEXT_SP = 10f
    private const val LINE_HEIGHT_FACTOR = 1.18f
    private const val CHAR_WIDTH_FACTOR = 0.6f

    /** Stores the latest snapshot and redraws every placed widget. */
    fun update(context: Context, snapshot: Map<String, Any?>) {
        val json = JSONObject().apply {
            put("hostId", snapshot["hostId"] ?: JSONObject.NULL)
            put("title", snapshot["title"] ?: "Conduit")
            put("state", snapshot["state"] ?: "none")
            put("lines", JSONArray((snapshot["lines"] as? List<*>) ?: emptyList<Any>()))
        }
        latest = json
        renderAll(context, null)
    }

    fun hasWidgets(context: Context): Boolean = widgetIds(context).isNotEmpty()

    fun renderAll(context: Context, ids: IntArray?) {
        val manager = AppWidgetManager.getInstance(context)
        val targets = ids ?: widgetIds(context)
        if (targets.isEmpty()) return
        val snapshot = latest
        for (id in targets) {
            manager.updateAppWidget(id, buildViews(context, manager, id, snapshot))
        }
    }

    fun notifyWaiting(context: Context, hostId: String, title: String, line: String) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                WAITING_CHANNEL_ID,
                "Session waiting for input",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "Tells you when a busy terminal session goes quiet."
            }
            manager.createNotificationChannel(channel)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, WAITING_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("$title is waiting")
            .setContentText(line.ifBlank { "Output stopped. Tap to open the session." })
            .setContentIntent(openSessionIntent(context, hostId))
            .setAutoCancel(true)
            .build()
        manager.notify(waitingNotificationId(hostId), notification)
    }

    fun cancelWaiting(context: Context, hostId: String) {
        context.getSystemService(NotificationManager::class.java)
            ?.cancel(waitingNotificationId(hostId))
    }

    private fun waitingNotificationId(hostId: String) =
        WAITING_NOTIFICATION_BASE + (hostId.hashCode() and 0xFFFF)

    private fun openSessionIntent(context: Context, hostId: String?): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_OPEN_SESSION
            if (hostId != null) putExtra(EXTRA_HOST_ID, hostId)
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return PendingIntent.getActivity(
            context,
            hostId?.hashCode() ?: 0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun buildViews(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
        snapshot: JSONObject?,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.terminal_widget)
        val hostId = snapshot?.optString("hostId")?.takeIf {
            !snapshot.isNull("hostId") && it.isNotEmpty()
        }
        val state = snapshot?.optString("state") ?: "none"

        views.setTextViewText(
            R.id.terminal_widget_title,
            snapshot?.optString("title")?.ifBlank { null } ?: "Conduit",
        )
        val (label, color) = statusLabel(state)
        views.setTextViewText(R.id.terminal_widget_status, label)
        views.setTextColor(R.id.terminal_widget_status, color)
        views.setViewVisibility(
            R.id.terminal_widget_status,
            if (label.isEmpty()) View.GONE else View.VISIBLE,
        )

        val (rows, columns) = textGrid(context, manager, widgetId)
        val lines = snapshot?.optJSONArray("lines")
        val body = if (lines == null || lines.length() == 0) {
            if (state == "none") "No open session.\nTap to open Conduit." else ""
        } else {
            val from = (lines.length() - rows).coerceAtLeast(0)
            (from until lines.length()).joinToString("\n") { index ->
                val line = lines.optString(index)
                if (line.length > columns) line.substring(0, columns) else line
            }
        }
        views.setTextViewText(R.id.terminal_widget_output, body)
        views.setOnClickPendingIntent(
            R.id.terminal_widget_root,
            openSessionIntent(context, hostId),
        )
        return views
    }

    private fun statusLabel(state: String): Pair<String, Int> = when (state) {
        "working" -> "● working" to 0xFF5BD06A.toInt()
        "waiting" -> "● waiting for you" to 0xFFF2B33D.toInt()
        "idle" -> "● idle" to 0xFF8A8F98.toInt()
        "connecting" -> "● connecting" to 0xFF6AA7F2.toInt()
        "disconnected" -> "● disconnected" to 0xFFE06464.toInt()
        else -> "" to 0
    }

    /** Rows and columns of monospace text that fit the widget's current size. */
    private fun textGrid(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
    ): Pair<Int, Int> {
        val options = manager.getAppWidgetOptions(widgetId)
        // In portrait the widget gets its min width and max height.
        val widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
            .takeIf { it > 0 } ?: 250
        val heightDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)
            .takeIf { it > 0 } ?: 110
        val fontScale = context.resources.configuration.fontScale
        val lineDp = TEXT_SP * fontScale * LINE_HEIGHT_FACTOR
        val charDp = TEXT_SP * fontScale * CHAR_WIDTH_FACTOR
        val rows = ((heightDp - HEADER_DP - PADDING_DP) / lineDp).toInt().coerceAtLeast(1)
        val columns = ((widthDp - PADDING_DP) / charDp).toInt().coerceAtLeast(10)
        return rows to columns
    }

    private fun widgetIds(context: Context): IntArray =
        AppWidgetManager.getInstance(context).getAppWidgetIds(
            ComponentName(context, TerminalWidgetProvider::class.java),
        )
}
