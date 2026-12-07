package com.gwitko.conduit

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle

/**
 * Asks which host a new terminal widget should show. Also opens when the
 * widget is reconfigured from the launcher (Android 12+).
 */
class TerminalWidgetConfigureActivity : Activity() {
    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        // Until a choice is made, backing out cancels adding the widget.
        setResult(RESULT_CANCELED, resultIntent())
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        val hosts = TerminalWidgetBridge.hosts(this)
        val labels = listOf("Follow active tab") + hosts.map { it.second }
        AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle(if (hosts.isEmpty()) "Open Conduit once to list your hosts" else "Show which host?")
            .setItems(labels.toTypedArray()) { _, which ->
                val hostId = if (which == 0) "" else hosts[which - 1].first
                TerminalWidgetBridge.bind(this, widgetId, hostId)
                setResult(RESULT_OK, resultIntent())
                finish()
            }
            .setOnCancelListener { finish() }
            .show()
    }

    private fun resultIntent() =
        Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
}
