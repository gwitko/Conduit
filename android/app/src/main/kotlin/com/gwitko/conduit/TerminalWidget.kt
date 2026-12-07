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
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.fonts.Font
import android.graphics.fonts.FontFamily
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.widget.RemoteViews
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.roundToInt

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

/** One run of cells sharing a style, starting at terminal column [col]. */
private class Run(val col: Int, val text: String, val fg: Int, val bg: Int, val attrs: Int)

private class Snapshot(
    val hostId: String?,
    val title: String,
    val state: String,
    val columns: Int,
    val background: Int,
    val foreground: Int,
    val nerdFont: Boolean,
    val lines: List<List<Run>>,
)

object TerminalWidgetBridge {
    const val ACTION_OPEN_SESSION = "com.gwitko.conduit.OPEN_SESSION"
    const val EXTRA_HOST_ID = "host_id"

    private const val WAITING_CHANNEL_ID = "session_waiting"
    private const val WAITING_NOTIFICATION_BASE = 3000
    private const val NERD_FONT_ASSET =
        "flutter_assets/assets/fonts/AtkynsonMonoNerdFontMono-Regular.otf"

    // Same bits as conduit_vt's CellAttr.
    private const val ATTR_BOLD = 1 shl 0
    private const val ATTR_FAINT = 1 shl 1
    private const val ATTR_ITALIC = 1 shl 2
    private const val ATTR_UNDERLINE = 1 shl 3
    private const val ATTR_INVISIBLE = 1 shl 6
    private const val ATTR_STRIKETHROUGH = 1 shl 7

    // Set by Dart on a run holding one double-width character.
    private const val ATTR_WIDE = 1 shl 16

    private const val DEFAULT_BACKGROUND = 0xFF0D0F12.toInt()
    private const val DEFAULT_FOREGROUND = 0xFFE6E6E6.toInt()

    /**
     * Latest snapshot, held in memory only so terminal output never reaches
     * disk. After the process dies the session is gone too, and the widget
     * falls back to "No open session".
     */
    @Volatile
    private var latest: Snapshot? = null

    private var nerdTypeface: Typeface? = null

    /** Stores the latest snapshot and redraws every placed widget. */
    fun update(context: Context, raw: Map<String, Any?>) {
        latest = parse(raw)
        renderAll(context, null)
    }

    fun hasWidgets(context: Context): Boolean = widgetIds(context).isNotEmpty()

    fun renderAll(context: Context, ids: IntArray?) {
        val manager = AppWidgetManager.getInstance(context)
        val targets = ids ?: widgetIds(context)
        if (targets.isEmpty()) return
        val snapshot = latest
        for (id in targets) {
            val (width, height) = widgetSizePx(context, manager, id)
            val views = RemoteViews(context.packageName, R.layout.terminal_widget)
            views.setImageViewBitmap(
                R.id.terminal_widget_image,
                draw(context, snapshot, width, height),
            )
            views.setOnClickPendingIntent(
                R.id.terminal_widget_image,
                openSessionIntent(context, snapshot?.hostId),
            )
            manager.updateAppWidget(id, views)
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

    private fun parse(raw: Map<String, Any?>): Snapshot {
        val lines = (raw["lines"] as? List<*>).orEmpty().map { line ->
            val map = line as? Map<*, *> ?: return@map emptyList<Run>()
            val texts = (map["t"] as? List<*>).orEmpty()
            val styles = map["s"] as? IntArray ?: IntArray(0)
            texts.mapIndexedNotNull { index, text ->
                val base = index * 4
                if (text !is String || base + 3 >= styles.size) return@mapIndexedNotNull null
                Run(styles[base], text, styles[base + 1], styles[base + 2], styles[base + 3])
            }
        }
        return Snapshot(
            hostId = (raw["hostId"] as? String)?.takeIf { it.isNotEmpty() },
            title = raw["title"] as? String ?: "Conduit",
            state = raw["state"] as? String ?: "none",
            columns = (raw["cols"] as? Int) ?: 80,
            background = (raw["bg"] as? Int) ?: DEFAULT_BACKGROUND,
            foreground = (raw["fg"] as? Int) ?: DEFAULT_FOREGROUND,
            nerdFont = raw["font"] == "nerd",
            lines = lines,
        )
    }

    /** The widget's size in pixels, as the launcher lays it out in portrait. */
    private fun widgetSizePx(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
    ): Pair<Int, Int> {
        val density = context.resources.displayMetrics.density
        val options = manager.getAppWidgetOptions(widgetId)
        var widthDp = 0f
        var heightDp = 0f
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            @Suppress("DEPRECATION")
            val sizes = options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            // The portrait entry is the tallest one.
            sizes?.maxByOrNull { it.height }?.let {
                widthDp = it.width
                heightDp = it.height
            }
        }
        if (widthDp <= 0f || heightDp <= 0f) {
            widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250).toFloat()
            heightDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110).toFloat()
        }
        if (widthDp <= 0f) widthDp = 250f
        if (heightDp <= 0f) heightDp = 110f
        return (widthDp * density).roundToInt() to (heightDp * density).roundToInt()
    }

    private fun draw(context: Context, snapshot: Snapshot?, width: Int, height: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(max(width, 1), max(height, 1), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val dp = context.resources.displayMetrics.density
        val background = snapshot?.background ?: DEFAULT_BACKGROUND
        val foreground = snapshot?.foreground ?: DEFAULT_FOREGROUND

        val clip = Path().apply {
            addRoundRect(
                RectF(0f, 0f, width.toFloat(), height.toFloat()),
                18 * dp,
                18 * dp,
                Path.Direction.CW,
            )
        }
        canvas.clipPath(clip)
        canvas.drawColor(background)

        val pad = 10 * dp
        val headerSize = sp(context, 13f)
        val statusSize = sp(context, 11f)
        val headerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = foreground
            textSize = headerSize
            typeface = Typeface.DEFAULT_BOLD
        }
        val headerMetrics = headerPaint.fontMetrics
        val headerBaseline = pad - headerMetrics.ascent
        val headerBottom = headerBaseline + headerMetrics.descent

        val (label, statusColor) = statusLabel(snapshot?.state ?: "none")
        var titleRight = width - pad
        if (label.isNotEmpty()) {
            val statusPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = statusColor
                textSize = statusSize
            }
            val statusWidth = statusPaint.measureText(label)
            canvas.drawText(label, width - pad - statusWidth, headerBaseline, statusPaint)
            titleRight -= statusWidth + 8 * dp
        }
        val title = TextUtilsCompat.ellipsize(
            snapshot?.title ?: "Conduit",
            headerPaint,
            titleRight - pad,
        )
        canvas.drawText(title, pad, headerBaseline, headerPaint)

        val top = headerBottom + 6 * dp
        val areaWidth = width - 2 * pad
        val areaHeight = height - top - pad

        if (snapshot == null || snapshot.state == "none") {
            val hint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = (foreground and 0x00FFFFFF) or (0x99 shl 24)
                textSize = sp(context, 12f)
                typeface = terminalTypeface(context, snapshot?.nerdFont ?: true)
            }
            canvas.drawText("No open session.", pad, top - hint.fontMetrics.ascent, hint)
            canvas.drawText(
                "Tap to open Conduit.",
                pad,
                top - hint.fontMetrics.ascent + hint.fontSpacing,
                hint,
            )
            return bitmap
        }

        // Size the font so the terminal's full width fits the widget exactly.
        val columns = max(snapshot.columns, 20)
        val cellWidth = areaWidth / columns
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = terminalTypeface(context, snapshot.nerdFont)
            textSize = 100f
        }
        paint.textSize = 100f * cellWidth / paint.measureText("M")
        val metrics = paint.fontMetrics
        val lineHeight = metrics.descent - metrics.ascent
        val rowsThatFit = max(floor(areaHeight / lineHeight).toInt(), 1)
        val visible = snapshot.lines.takeLast(rowsThatFit)

        val fill = Paint()
        visible.forEachIndexed { row, runs ->
            val y = top + row * lineHeight
            val baseline = y - metrics.ascent
            for (run in runs) {
                val x = pad + run.col * cellWidth
                val cells = run.text.codePointCount(0, run.text.length)
                val runWidth = if (run.attrs and ATTR_WIDE != 0) 2 * cellWidth else cells * cellWidth
                if (run.bg != 0) {
                    fill.color = run.bg
                    canvas.drawRect(x, y, x + runWidth, y + lineHeight, fill)
                }
                if (run.attrs and ATTR_INVISIBLE != 0 || run.text.isBlank()) continue
                paint.color = if (run.attrs and ATTR_FAINT != 0) {
                    (run.fg and 0x00FFFFFF) or (0x80 shl 24)
                } else {
                    run.fg
                }
                paint.isFakeBoldText = run.attrs and ATTR_BOLD != 0
                paint.textSkewX = if (run.attrs and ATTR_ITALIC != 0) -0.2f else 0f
                paint.isUnderlineText = run.attrs and ATTR_UNDERLINE != 0
                paint.isStrikeThruText = run.attrs and ATTR_STRIKETHROUGH != 0
                canvas.drawText(run.text, x, baseline, paint)
            }
        }
        return bitmap
    }

    private fun terminalTypeface(context: Context, nerdFont: Boolean): Typeface {
        if (!nerdFont) return Typeface.MONOSPACE
        nerdTypeface?.let { return it }
        val loaded = runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                // A font loaded from assets has no fallback of its own, so
                // glyphs it lacks (⏵, emoji, CJK) would draw as boxes.
                val font = Font.Builder(context.assets, NERD_FONT_ASSET).build()
                Typeface.CustomFallbackBuilder(FontFamily.Builder(font).build())
                    .setSystemFallback("monospace")
                    .build()
            } else {
                Typeface.createFromAsset(context.assets, NERD_FONT_ASSET)
            }
        }.getOrNull() ?: Typeface.MONOSPACE
        nerdTypeface = loaded
        return loaded
    }

    private fun sp(context: Context, value: Float): Float =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_SP,
            value,
            context.resources.displayMetrics,
        )

    private fun statusLabel(state: String): Pair<String, Int> = when (state) {
        "working" -> "● working" to 0xFF5BD06A.toInt()
        "waiting" -> "● waiting for you" to 0xFFF2B33D.toInt()
        "idle" -> "● idle" to 0xFF8A8F98.toInt()
        "connecting" -> "● connecting" to 0xFF6AA7F2.toInt()
        "disconnected" -> "● disconnected" to 0xFFE06464.toInt()
        else -> "" to 0
    }

    private fun widgetIds(context: Context): IntArray =
        AppWidgetManager.getInstance(context).getAppWidgetIds(
            ComponentName(context, TerminalWidgetProvider::class.java),
        )
}

private object TextUtilsCompat {
    fun ellipsize(text: String, paint: Paint, maxWidth: Float): String {
        if (maxWidth <= 0f) return ""
        if (paint.measureText(text) <= maxWidth) return text
        val count = paint.breakText(text, true, maxWidth - paint.measureText("…"), null)
        return text.take(max(count, 0)) + "…"
    }
}
