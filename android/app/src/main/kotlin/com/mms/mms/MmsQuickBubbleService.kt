package com.mms.mms

import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.os.Build
import android.os.IBinder
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.TextView

class MmsQuickBubbleService : Service() {
    private var windowManager: WindowManager? = null
    private var bubble: View? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        showBubble()
    }

    private fun showBubble() {
        if (bubble != null) return
        val view = TextView(this).apply {
            text = "·"
            textSize = 28f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
            alpha = 0.38f
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.argb(112, 255, 255, 255))
                setStroke(dp(1), Color.argb(145, 255, 255, 255))
            }
            text = ""
            contentDescription = "MMS quick app launcher"
            setPadding(0, 0, 0, 0)
        }
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE
        val params = WindowManager.LayoutParams(
            dp(34), dp(54), type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.END or Gravity.CENTER_VERTICAL
            x = dp(2)
            y = 0
        }
        var downX = 0f
        var downY = 0f
        var moved = false
        view.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX
                    downY = event.rawY
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    if (kotlin.math.abs(event.rawX - downX) > dp(10) ||
                        kotlin.math.abs(event.rawY - downY) > dp(10)) moved = true
                    if (moved) {
                        params.x = (resources.displayMetrics.widthPixels - event.rawX).toInt().coerceAtLeast(0)
                        params.y = (event.rawY - resources.displayMetrics.heightPixels / 2f).toInt()
                        runCatching { windowManager?.updateViewLayout(view, params) }
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) launchFavoriteApp()
                    true
                }
                else -> true
            }
        }
        runCatching {
            windowManager?.addView(view, params)
            bubble = view
        }.onFailure { stopSelf() }
    }

    private fun launchFavoriteApp() {
        val prefs = getSharedPreferences(PREFS, MODE_PRIVATE)
        val packageName = prefs.getString(KEY_PACKAGE, null) ?: return
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        if (launch == null) {
            prefs.edit().remove(KEY_PACKAGE).apply()
            return
        }
        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED)
        runCatching { startActivity(launch) }
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        getSharedPreferences(PREFS, MODE_PRIVATE).edit().putBoolean("enabled", false).apply()
        bubble?.let { view -> runCatching { windowManager?.removeView(view) } }
        bubble = null
        windowManager = null
        super.onDestroy()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_STICKY

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        const val PREFS = "mms_quick_bubble"
        const val KEY_PACKAGE = "favorite_package"
    }
}
