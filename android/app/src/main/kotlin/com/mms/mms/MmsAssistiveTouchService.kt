package com.mms.mms

import android.app.Service
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.content.pm.ServiceInfo
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Opt-in Assistive Touch overlay. It observes only taps on its narrow edge handle;
 * it does not use AccessibilityService or inspect/control other apps' UI.
 */
class MmsAssistiveTouchService : Service() {
    companion object {
        const val ACTION_START = "com.mms.assistive.START"
        const val ACTION_STOP = "com.mms.assistive.STOP"
        private const val PREFS = "mms_assistive_touch"
        private const val SELECTED_PACKAGES = "selected_packages"
    }

    private lateinit var windowManager: WindowManager
    private var edgeView: View? = null
    private var bubbleView: View? = null
    private var panelView: View? = null
    private var panelVisible = false
    private val notificationId = 8417
    private val notificationChannelId = "mms_assistive_touch"

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            removeOverlays()
            stopSelf()
            return START_NOT_STICKY
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        startAsForegroundService()
        showEdgeHandle()
        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                notificationChannelId,
                "MMS Assistive Touch",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps the user-enabled app shortcut edge handle available"
                setShowBadge(false)
            }
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(channel)
        }
    }

    private fun startAsForegroundService() {
        val openApp = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, notificationChannelId)
        } else {
            Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle("MMS Assistive Touch is on")
            .setContentText("Tap the screen edge to open your selected app shortcuts.")
            .setContentIntent(openApp)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(notificationId, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(notificationId, notification)
        }
    }

    private fun overlayType(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else WindowManager.LayoutParams.TYPE_PHONE

    private fun params(width: Int, height: Int, gravity: Int, x: Int = 0, y: Int = 0) =
        WindowManager.LayoutParams(
            width, height, overlayType(),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            this.gravity = gravity
            this.x = x
            this.y = y
        }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun showEdgeHandle() {
        if (edgeView != null) return
        val handle = View(this).apply {
            background = GradientDrawable().apply {
                setColor(Color.TRANSPARENT)
                cornerRadius = dp(16).toFloat()
            }
            setOnTouchListener { _, event ->
                if (event.action == MotionEvent.ACTION_UP) showBubble()
                true
            }
        }
        edgeView = handle
        runCatching {
            windowManager.addView(handle, params(dp(18), dp(116), Gravity.START or Gravity.CENTER_VERTICAL))
        }.onFailure { edgeView = null }
    }

    private fun showBubble() {
        if (bubbleView != null) {
            togglePanel()
            return
        }
        val screenWidth = resources.displayMetrics.widthPixels
        val saved = getSharedPreferences(PREFS, MODE_PRIVATE)
        val layout = params(dp(50), dp(50), Gravity.TOP or Gravity.START,
            saved.getInt("bubble_x", (screenWidth - dp(62)).coerceAtLeast(0))
                .coerceIn(0, (screenWidth - dp(50)).coerceAtLeast(0)),
            saved.getInt("bubble_y", resources.displayMetrics.heightPixels / 2)
                .coerceIn(dp(32), (resources.displayMetrics.heightPixels - dp(70)).coerceAtLeast(dp(32))))
        val bubble = TextView(this).apply {
            text = "M"
            textSize = 17f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.rgb(42, 37, 65))
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.argb(238, 255, 255, 255))
                setStroke(dp(2), Color.WHITE)
            }
            elevation = dp(8).toFloat()
        }
        val touchSlop = ViewConfiguration.get(this).scaledTouchSlop
        var downX = 0f
        var downY = 0f
        var moved = false
        bubble.setOnTouchListener { view, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX
                    downY = event.rawY
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - downX
                    val dy = event.rawY - downY
                    if (kotlin.math.abs(dx) > touchSlop || kotlin.math.abs(dy) > touchSlop) moved = true
                    if (moved) {
                        layout.x = (layout.x + dx.toInt()).coerceIn(0,
                            (resources.displayMetrics.widthPixels - dp(50)).coerceAtLeast(0))
                        layout.y = (layout.y + dy.toInt()).coerceIn(dp(32),
                            (resources.displayMetrics.heightPixels - dp(70)).coerceAtLeast(dp(32)))
                        runCatching { windowManager.updateViewLayout(view, layout) }
                        downX = event.rawX
                        downY = event.rawY
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (moved) {
                        saved.edit().putInt("bubble_x", layout.x).putInt("bubble_y", layout.y).apply()
                    } else {
                        togglePanel()
                    }
                    true
                }
                MotionEvent.ACTION_CANCEL -> true
                else -> true
            }
        }
        bubbleView = bubble
        runCatching {
            windowManager.addView(bubble, layout)
        }.onFailure {
            bubbleView = null
        }
    }

    private fun togglePanel() {
        if (panelVisible) {
            removePanel()
            return
        }
        showPanel()
    }

    private fun showPanel() {
        val packages = getSharedPreferences(PREFS, MODE_PRIVATE)
            .getStringSet(SELECTED_PACKAGES, emptySet()).orEmpty().toList().sorted()
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(10), dp(10), dp(10), dp(10))
            background = GradientDrawable().apply {
                setColor(Color.argb(245, 22, 25, 48))
                cornerRadius = dp(20).toFloat()
                setStroke(dp(1), Color.argb(90, 255, 255, 255))
            }
            elevation = dp(12).toFloat()
        }
        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val heading = TextView(this).apply {
            text = "YOUR APPS"
            textSize = 10f
            letterSpacing = .12f
            setTextColor(Color.LTGRAY)
            setPadding(dp(8), dp(5), dp(8), dp(9))
        }
        header.addView(heading, LinearLayout.LayoutParams(0, dp(32), 1f))
        val closeButton = TextView(this).apply {
            text = "×"
            textSize = 22f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            contentDescription = "Close app shortcuts"
            setPadding(dp(8), 0, dp(8), 0)
            setOnClickListener { removePanel() }
        }
        header.addView(closeButton, LinearLayout.LayoutParams(dp(36), dp(32)))
        panel.addView(header)
        if (packages.isEmpty()) {
            panel.addView(TextView(this).apply {
                text = "Choose apps in MMS → Quick Bubble settings"
                textSize = 12f
                setTextColor(Color.WHITE)
                setPadding(dp(8), dp(8), dp(8), dp(8))
            })
        } else {
            val scroll = ScrollView(this)
            val rows = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
            packages.forEach { packageName ->
                val launch = packageManager.getLaunchIntentForPackage(packageName)
                if (launch != null) {
                    val label = runCatching {
                        packageManager.getApplicationInfo(packageName, 0).loadLabel(packageManager).toString()
                    }.getOrDefault(packageName)
                    rows.addView(TextView(this).apply {
                        text = label
                        textSize = 14f
                        setTextColor(Color.WHITE)
                        gravity = Gravity.CENTER_VERTICAL
                        setPadding(dp(10), dp(12), dp(10), dp(12))
                        setOnClickListener {
                            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            runCatching { startActivity(launch) }
                            removePanel()
                            removeBubble()
                        }
                    })
                }
            }
            scroll.addView(rows)
            panel.addView(scroll, LinearLayout.LayoutParams(dp(205), dp(260)))
        }
        panelView = panel
        panelVisible = true
        val screenWidth = resources.displayMetrics.widthPixels
        runCatching {
            windowManager.addView(panel, params(dp(225), WindowManager.LayoutParams.WRAP_CONTENT,
                Gravity.TOP or Gravity.START, (screenWidth - dp(235)).coerceAtLeast(0),
                (resources.displayMetrics.heightPixels / 2 - dp(285)).coerceAtLeast(dp(40))))
        }.onFailure {
            panelView = null
            panelVisible = false
        }
    }

    private fun removePanel() {
        panelView?.let { runCatching { windowManager.removeView(it) } }
        panelView = null
        panelVisible = false
    }

    private fun removeBubble() {
        removePanel()
        bubbleView?.let { runCatching { windowManager.removeView(it) } }
        bubbleView = null
    }

    private fun removeOverlays() {
        removeBubble()
        edgeView?.let { runCatching { windowManager.removeView(it) } }
        edgeView = null
    }

    override fun onDestroy() {
        removeOverlays()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}