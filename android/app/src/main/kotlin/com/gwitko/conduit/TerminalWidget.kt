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
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.widget.RemoteViews
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.roundToInt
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

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        for (id in appWidgetIds) TerminalWidgetBridge.unbind(context, id)
    }
}

/** One run of cells sharing a style, starting at terminal column [col]. */
private class Run(val col: Int, val text: String, val fg: Int, val bg: Int, val attrs: Int)

/** The screen of one open session. */
private class SessionScreen(
    val hostId: String,
    val columns: Int,
    val lines: List<List<Run>>,
)

/** Everything Dart sent in its latest update. */
private class Frame(
    val activeHostId: String?,
    val background: Int,
    val foreground: Int,
    val nerdFont: Boolean,
    val sessions: Map<String, SessionScreen>,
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

    // Only the theme colours are kept on disk, never terminal content, so the
    // empty widget still matches the app after a reboot.
    private const val PREFS = "terminal_widget_theme"

    // Which host each widget shows, and the saved hosts' ids and names for
    // the picker. An empty host id means "follow the active tab".
    private const val BINDINGS = "terminal_widget_bindings"
    private const val KEY_HOSTS = "hosts"

    /**
     * Latest frame, held in memory only so terminal output never reaches
     * disk. After the process dies the sessions are gone too, and widgets
     * fall back to their empty state.
     */
    @Volatile
    private var latest: Frame? = null

    private var nerdTypeface: Typeface? = null

    /** Stores the latest frame and redraws every placed widget. */
    fun update(context: Context, raw: Map<String, Any?>) {
        val frame = parse(raw)
        latest = frame
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putInt("bg", frame.background)
            .putInt("fg", frame.foreground)
            .putBoolean("nerd", frame.nerdFont)
            .apply()
        renderAll(context, null)
    }

    /** Remembers the saved hosts so the picker can list them. */
    fun setHosts(context: Context, hosts: List<*>) {
        val json = JSONArray()
        for (host in hosts) {
            val map = host as? Map<*, *> ?: continue
            val id = map["id"] as? String ?: continue
            json.put(JSONObject().put("id", id).put("name", map["name"] as? String ?: id))
        }
        bindings(context).edit().putString(KEY_HOSTS, json.toString()).apply()
        renderAll(context, null)
    }

    /** Saved hosts as (id, name), in the app's order. */
    fun hosts(context: Context): List<Pair<String, String>> {
        val raw = bindings(context).getString(KEY_HOSTS, null) ?: return emptyList()
        val json = runCatching { JSONArray(raw) }.getOrNull() ?: return emptyList()
        return (0 until json.length()).mapNotNull { index ->
            val item = json.optJSONObject(index) ?: return@mapNotNull null
            item.optString("id").takeIf { it.isNotEmpty() }?.let { it to item.optString("name", it) }
        }
    }

    /** Binds a widget to a host, or to the active tab when [hostId] is empty. */
    fun bind(context: Context, widgetId: Int, hostId: String) {
        bindings(context).edit().putString("w$widgetId", hostId).apply()
        renderAll(context, intArrayOf(widgetId))
    }

    fun unbind(context: Context, widgetId: Int) {
        bindings(context).edit().remove("w$widgetId").apply()
    }

    private fun boundHostId(context: Context, widgetId: Int): String? =
        bindings(context).getString("w$widgetId", null)?.takeIf { it.isNotEmpty() }

    private fun bindings(context: Context) =
        context.getSharedPreferences(BINDINGS, Context.MODE_PRIVATE)

    fun hasWidgets(context: Context): Boolean = widgetIds(context).isNotEmpty()

    fun renderAll(context: Context, ids: IntArray?) {
        val manager = AppWidgetManager.getInstance(context)
        val targets = ids ?: widgetIds(context)
        if (targets.isEmpty()) return
        val frame = latest
        val names = hosts(context).toMap()
        for (id in targets) {
            val bound = boundHostId(context, id)
            val hostId = bound ?: frame?.activeHostId
            val screen = hostId?.let { frame?.sessions?.get(it) }
            val (title, hint) = when {
                bound != null -> (names[bound] ?: "Host removed") to "Tap to connect"
                else -> "No open session" to "Tap to open Conduit"
            }
            val (width, height) = widgetSizePx(context, manager, id)
            val views = RemoteViews(context.packageName, R.layout.terminal_widget)
            views.setImageViewBitmap(
                R.id.terminal_widget_image,
                draw(context, frame, screen, title, hint, width, height),
            )
            views.setOnClickPendingIntent(
                R.id.terminal_widget_image,
                openSessionIntent(context, hostId),
            )
            manager.updateAppWidget(id, views)
        }
    }

    /**
     * [message] and [heading] come from the program itself (OSC 9 or 777),
     * for example a coding agent saying its turn is done.
     */
    fun notifyWaiting(
        context: Context,
        hostId: String,
        title: String,
        line: String,
        message: String? = null,
        heading: String? = null,
    ) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                WAITING_CHANNEL_ID,
                "Session waiting for input",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "Tells you when a busy terminal session goes quiet " +
                    "or a program in it, like a coding agent, asks for attention."
            }
            manager.createNotificationChannel(channel)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, WAITING_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(openSessionIntent(context, hostId))
            .setAutoCancel(true)
        if (message.isNullOrBlank()) {
            builder
                .setContentTitle("$title is waiting")
                .setContentText(line.ifBlank { "Output stopped. Tap to open the session." })
        } else {
            builder
                .setContentTitle(heading ?: title)
                .setContentText(message)
                .setStyle(Notification.BigTextStyle().bigText(message))
            if (heading != null) builder.setSubText(title)
        }
        val notification = builder.build()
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
            // Extras do not make PendingIntents distinct; the data does, so
            // widgets for different hosts never share one.
            data = Uri.parse("conduit-widget://open/${Uri.encode(hostId ?: "")}")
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

    private fun parse(raw: Map<String, Any?>): Frame {
        val sessions = (raw["sessions"] as? List<*>).orEmpty().mapNotNull { item ->
            val session = item as? Map<*, *> ?: return@mapNotNull null
            val hostId = session["hostId"] as? String ?: return@mapNotNull null
            SessionScreen(
                hostId = hostId,
                columns = (session["cols"] as? Number)?.toInt() ?: 80,
                lines = parseLines(session["lines"] as? List<*>),
            )
        }
        return Frame(
            activeHostId = (raw["active"] as? String)?.takeIf { it.isNotEmpty() },
            // ARGB values above 0x7FFFFFFF arrive as Long, so read any Number.
            background = (raw["bg"] as? Number)?.toInt() ?: DEFAULT_BACKGROUND,
            foreground = (raw["fg"] as? Number)?.toInt() ?: DEFAULT_FOREGROUND,
            nerdFont = raw["font"] == "nerd",
            sessions = sessions.associateBy { it.hostId },
        )
    }

    private fun parseLines(lines: List<*>?): List<List<Run>> =
        lines.orEmpty().map { line ->
            val map = line as? Map<*, *> ?: return@map emptyList<Run>()
            val texts = (map["t"] as? List<*>).orEmpty()
            val styles = map["s"] as? IntArray ?: IntArray(0)
            texts.mapIndexedNotNull { index, text ->
                val base = index * 4
                if (text !is String || base + 3 >= styles.size) return@mapIndexedNotNull null
                Run(styles[base], text, styles[base + 1], styles[base + 2], styles[base + 3])
            }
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

    private fun draw(
        context: Context,
        frame: Frame?,
        screen: SessionScreen?,
        emptyTitle: String,
        emptyHint: String,
        width: Int,
        height: Int,
    ): Bitmap {
        val bitmap = Bitmap.createBitmap(max(width, 1), max(height, 1), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val dp = context.resources.displayMetrics.density
        val savedTheme = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val background = frame?.background ?: savedTheme.getInt("bg", DEFAULT_BACKGROUND)
        val foreground = frame?.foreground ?: savedTheme.getInt("fg", DEFAULT_FOREGROUND)
        val nerdFont = frame?.nerdFont ?: savedTheme.getBoolean("nerd", true)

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
        val top = pad
        val areaWidth = width - 2 * pad
        val areaHeight = height - top - pad

        if (screen == null) {
            drawEmpty(context, canvas, width, height, foreground, emptyTitle, emptyHint)
            return bitmap
        }

        // Size the font so the terminal's full width fits the widget exactly.
        val columns = max(screen.columns, 20)
        val cellWidth = areaWidth / columns
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = terminalTypeface(context, nerdFont)
            textSize = 100f
        }
        paint.textSize = 100f * cellWidth / paint.measureText("M")
        val metrics = paint.fontMetrics
        val lineHeight = metrics.descent - metrics.ascent
        val rowsThatFit = max(floor(areaHeight / lineHeight).toInt(), 1)
        val visible = screen.lines.takeLast(rowsThatFit)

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

    /** A centred title and hint for when no session is open. */
    private fun drawEmpty(
        context: Context,
        canvas: Canvas,
        width: Int,
        height: Int,
        foreground: Int,
        title: String,
        hint: String,
    ) {
        val dp = context.resources.displayMetrics.density
        // Scale with the widget, within readable bounds.
        val unit = (minOf(width, height) / 10f).coerceIn(9 * dp, 16 * dp)
        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            textSize = unit * 1.15f
            color = foreground
        }
        val hintPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
            textSize = unit * 0.9f
            color = (foreground and 0x00FFFFFF) or (0x80 shl 24)
        }
        val gap = unit * 0.35f
        val titleHeight = titlePaint.fontMetrics.let { it.descent - it.ascent }
        val hintHeight = hintPaint.fontMetrics.let { it.descent - it.ascent }
        val cx = width / 2f
        var y = (height - (titleHeight + gap + hintHeight)) / 2f

        canvas.drawText(
            title,
            cx - titlePaint.measureText(title) / 2f,
            y - titlePaint.fontMetrics.ascent,
            titlePaint,
        )
        y += titleHeight + gap
        canvas.drawText(
            hint,
            cx - hintPaint.measureText(hint) / 2f,
            y - hintPaint.fontMetrics.ascent,
            hintPaint,
        )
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

    private fun widgetIds(context: Context): IntArray =
        AppWidgetManager.getInstance(context).getAppWidgetIds(
            ComponentName(context, TerminalWidgetProvider::class.java),
        )
}
