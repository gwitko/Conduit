package com.gwitko.conduit

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.IBinder
import android.provider.Settings
import android.speech.RecognizerIntent
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private lateinit var fidoUsbCtapTransport: FidoUsbCtapTransport
    private var sshLinkChannel: MethodChannel? = null
    private var dartTakesSshLinks = false
    private val pendingSshLinks = mutableListOf<String>()
    private var terminalWidgetChannel: MethodChannel? = null
    private var dartTakesWidgetOpens = false
    private val pendingWidgetOpens = mutableListOf<String>()
    private var pendingVoiceResult: MethodChannel.Result? = null
    private val voiceInputLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult(),
    ) { activityResult ->
        val text = activityResult.data
            ?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
            ?.firstOrNull()
        pendingVoiceResult?.success(text)
        pendingVoiceResult = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        fidoUsbCtapTransport = FidoUsbCtapTransport(this)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BACKGROUND_KEEPALIVE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val sessionCount = call.argument<Int>("sessionCount") ?: 0
                    BackgroundConnectionService.start(this, sessionCount)
                    result.success(null)
                }
                "stop" -> {
                    BackgroundConnectionService.stop(this)
                    result.success(null)
                }
                "requestNotificationPermission" -> {
                    requestNotificationPermissionIfNeeded()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FIDO_USB_CHANNEL,
        ).setMethodCallHandler { call, result ->
            fidoUsbCtapTransport.handle(call, result)
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LOCAL_SHELL_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "environment" -> result.success(
                    mapOf(
                        "nativeLibraryDir" to applicationInfo.nativeLibraryDir,
                        "filesDir" to filesDir.absolutePath,
                        "sharedStorageFeatureEnabled" to BuildConfig.FULL_STORAGE_ACCESS,
                        "sharedStorageDir" to sharedStorageDir(),
                        "sharedStorageAccessGranted" to hasSharedStorageAccess(),
                        "supportedAbis" to Build.SUPPORTED_ABIS.toList(),
                    ),
                )
                "requestSharedStorageAccess" -> {
                    requestSharedStorageAccess()
                    result.success(hasSharedStorageAccess())
                }
                else -> result.notImplemented()
            }
        }
        val sshChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SSH_LINK_CHANNEL,
        )
        sshChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "takePendingLinks" -> {
                    dartTakesSshLinks = true
                    result.success(pendingSshLinks.toList())
                    pendingSshLinks.clear()
                }
                else -> result.notImplemented()
            }
        }
        sshLinkChannel = sshChannel
        val widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TERMINAL_WIDGET_CHANNEL,
        )
        widgetChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    @Suppress("UNCHECKED_CAST")
                    val snapshot = call.arguments as? Map<String, Any?> ?: emptyMap()
                    TerminalWidgetBridge.update(applicationContext, snapshot)
                    result.success(null)
                }
                "setHosts" -> {
                    val hosts = call.arguments as? List<*> ?: emptyList<Any>()
                    TerminalWidgetBridge.setHosts(applicationContext, hosts)
                    HostShortcuts.sync(applicationContext, hosts)
                    result.success(null)
                }
                "canPinShortcut" -> result.success(
                    HostShortcuts.isSupported(applicationContext),
                )
                "pinShortcut" -> result.success(
                    HostShortcuts.pin(
                        applicationContext,
                        call.argument<String>("hostId") ?: "",
                        call.argument<String>("name") ?: "",
                    ),
                )
                "hasWidgets" -> result.success(
                    TerminalWidgetBridge.hasWidgets(applicationContext),
                )
                "notifyWaiting" -> {
                    TerminalWidgetBridge.notifyWaiting(
                        applicationContext,
                        call.argument<String>("hostId") ?: "",
                        call.argument<String>("title") ?: "Session",
                        call.argument<String>("line") ?: "",
                        call.argument<String>("message"),
                        call.argument<String>("heading"),
                    )
                    result.success(null)
                }
                "cancelWaiting" -> {
                    TerminalWidgetBridge.cancelWaiting(
                        applicationContext,
                        call.argument<String>("hostId") ?: "",
                    )
                    result.success(null)
                }
                "takePendingOpens" -> {
                    dartTakesWidgetOpens = true
                    result.success(pendingWidgetOpens.toList())
                    pendingWidgetOpens.clear()
                }
                else -> result.notImplemented()
            }
        }
        terminalWidgetChannel = widgetChannel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            APP_INFO_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // Store builds must not link to outside payments, tips included.
                "supportLinks" -> result.success(BuildConfig.FLAVOR == "full")
                "deviceInfo" -> result.success(
                    "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT}), " +
                        "${Build.MANUFACTURER} ${Build.MODEL}, " +
                        "${BuildConfig.FLAVOR} build",
                )
                "openUrl" -> {
                    val url = call.arguments as? String
                    if (url == null || !url.startsWith("https://")) {
                        result.success(false)
                    } else {
                        val opened = runCatching {
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                        }.isSuccess
                        result.success(opened)
                    }
                }
                // Voice input (#112) goes to whichever speech recognizer the
                // user installed (an offline one such as FUTO Voice Input
                // included), so Conduit itself never records audio.
                "voiceInputAvailable" -> result.success(
                    packageManager.queryIntentActivities(speechIntent(), 0).isNotEmpty(),
                )
                "voiceInput" -> {
                    pendingVoiceResult?.success(null)
                    pendingVoiceResult = result
                    val launched = runCatching {
                        voiceInputLauncher.launch(speechIntent())
                    }.isSuccess
                    if (!launched) {
                        pendingVoiceResult = null
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        captureSshLink(intent)
        captureWidgetOpen(intent)
    }

    private fun speechIntent() = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        .putExtra(
            RecognizerIntent.EXTRA_LANGUAGE_MODEL,
            RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
        )
        .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureSshLink(intent)
        captureWidgetOpen(intent)
    }

    /**
     * Hands a tap on the terminal widget or a "waiting" notification to Dart,
     * or queues it until Dart asks. An empty host id just opens the app.
     */
    private fun captureWidgetOpen(intent: Intent?) {
        if (intent == null || intent.action != TerminalWidgetBridge.ACTION_OPEN_SESSION) return
        val hostId = intent.getStringExtra(TerminalWidgetBridge.EXTRA_HOST_ID) ?: ""
        intent.action = null
        intent.removeExtra(TerminalWidgetBridge.EXTRA_HOST_ID)
        if (hostId.isEmpty()) return
        val channel = terminalWidgetChannel
        if (channel != null && dartTakesWidgetOpens) {
            channel.invokeMethod("open", hostId)
        } else {
            synchronized(pendingWidgetOpens) { pendingWidgetOpens.add(hostId) }
        }
    }

    /**
     * Hands an `ssh://` link to Dart, or queues it until Dart asks for it.
     *
     * The data is cleared afterwards so a configuration change or a re-delivered
     * intent cannot replay the link.
     */
    private fun captureSshLink(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_VIEW) return
        val data = intent.data ?: return
        if (!"ssh".equals(data.scheme, ignoreCase = true)) return
        intent.data = null
        val link = data.toString()
        val channel = sshLinkChannel
        if (channel != null && dartTakesSshLinks) {
            channel.invokeMethod("link", link)
        } else {
            synchronized(pendingSshLinks) { pendingSshLinks.add(link) }
        }
    }

    private fun hasSharedStorageAccess(): Boolean {
        if (!BuildConfig.FULL_STORAGE_ACCESS) return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Environment.isExternalStorageManager()
        } else {
            checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) ==
                PackageManager.PERMISSION_GRANTED
        }
    }

    private fun requestSharedStorageAccess() {
        if (!BuildConfig.FULL_STORAGE_ACCESS) return
        if (hasSharedStorageAccess()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val intent = Intent(
                Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                Uri.parse("package:$packageName"),
            )
            startActivity(intent)
        } else {
            requestPermissions(
                arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE),
                SHARED_STORAGE_PERMISSION_REQUEST_CODE,
            )
        }
    }

    private fun sharedStorageDir(): String {
        if (!BuildConfig.FULL_STORAGE_ACCESS) return ""
        return Environment.getExternalStorageDirectory().absolutePath
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        val granted = checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        if (granted) return
        requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST_CODE,
        )
    }

    companion object {
        const val BACKGROUND_KEEPALIVE_CHANNEL = "conduit/background_keepalive"
        const val FIDO_USB_CHANNEL = "conduit/fido_usb"
        const val LOCAL_SHELL_CHANNEL = "conduit/local_shell"
        const val SSH_LINK_CHANNEL = "conduit/ssh_link"
        const val TERMINAL_WIDGET_CHANNEL = "conduit/terminal_widget"
        const val APP_INFO_CHANNEL = "conduit/app_info"
        private const val NOTIFICATION_PERMISSION_REQUEST_CODE = 2001
        private const val SHARED_STORAGE_PERMISSION_REQUEST_CODE = 2002
    }
}

class BackgroundConnectionService : Service() {
    override fun onCreate() {
        super.onCreate()
        ensureNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val sessionCount = intent?.getIntExtra(SESSION_COUNT_EXTRA, 0) ?: 0
        running = true
        lastSessionCount = sessionCount
        val notification = buildNotification(this, sessionCount)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val manager = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Active sessions",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Keeps active sessions running while Conduit is in the background."
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }

    companion object {
        private const val CHANNEL_ID = "ssh_sessions"
        private const val NOTIFICATION_ID = 1001
        private const val SESSION_COUNT_EXTRA = "session_count"

        @Volatile private var running = false
        @Volatile private var lastSessionCount = 0

        private fun buildNotification(context: Context, sessionCount: Int): Notification {
            val launchIntent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            // Android 14+ lets the user swipe a foreground service's
            // notification away; post it again while sessions are open (#110).
            val respawnIntent = PendingIntent.getBroadcast(
                context,
                0,
                Intent(context, KeepaliveNotificationReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            val sessionLabel = if (sessionCount == 1) "session" else "sessions"

            return builder
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Conduit")
                .setContentText("$sessionCount active $sessionLabel")
                .setContentIntent(pendingIntent)
                .setDeleteIntent(respawnIntent)
                .setOngoing(true)
                .build()
        }

        /** Posts the notification again after a swipe, if sessions are open. */
        fun repost(context: Context) {
            if (!running) return
            context.getSystemService(NotificationManager::class.java)
                ?.notify(NOTIFICATION_ID, buildNotification(context, lastSessionCount))
        }

        fun start(context: Context, sessionCount: Int) {
            val intent = Intent(context, BackgroundConnectionService::class.java).apply {
                putExtra(SESSION_COUNT_EXTRA, sessionCount)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, BackgroundConnectionService::class.java))
        }
    }
}

/** Brings back the active-sessions notification when it is swiped away. */
class KeepaliveNotificationReceiver : android.content.BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        BackgroundConnectionService.repost(context)
    }
}
