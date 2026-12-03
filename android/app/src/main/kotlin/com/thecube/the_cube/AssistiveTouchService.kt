package com.thecube.the_cube

import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** MMS feature launcher: edge handle -> white bubble -> shortcuts into MMS screens. */
class AssistiveTouchService : Service() {
    private lateinit var wm: WindowManager
    private val handler = Handler(Looper.getMainLooper())
    private var edge: View? = null
    private var bubble: View? = null
    private var panel: View? = null
    private val hideBubble = Runnable { removeBubble() }
    private data class Shortcut(val id: String, val title: String, val icon: String)
    private val shortcuts = listOf(
        Shortcut("player", "Now Playing", "♫"),
        Shortcut("eq", "Equalizer", "EQ"),
        Shortcut("visualizer", "Visualizer", "〰"),
        Shortcut("sound", "Sound Environment", "◉"),
        Shortcut("library", "Music Library", "▤"),
        Shortcut("online_music", "Online Music", "☁"),
        Shortcut("explore", "Explore", "⌕"),
        Shortcut("home", "MMS Home", "⌂")
    )

    override fun onCreate() {
        super.onCreate()
        wm = getSystemService(WINDOW_SERVICE) as WindowManager
        if (Build.VERSION.SDK_INT >= 23 && !android.provider.Settings.canDrawOverlays(this)) { stopSelf(); return }
        val trigger = View(this).apply {
            setBackgroundColor(Color.TRANSPARENT)
            setOnTouchListener { _, event ->
                if (event.action == MotionEvent.ACTION_UP) showBubble()
                true
            }
        }
        edge = trigger
        wm.addView(trigger, layout(dp(16), dp(120), Gravity.END or Gravity.CENTER_VERTICAL))
    }

    private fun layout(w: Int, h: Int, gravity: Int) = WindowManager.LayoutParams(
        w, h,
        if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY else WindowManager.LayoutParams.TYPE_PHONE,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
        PixelFormat.TRANSLUCENT
    ).apply { this.gravity = gravity }

    private fun showBubble() {
        removeBubble()
        val view = TextView(this).apply {
            text = "●"; textSize = 22f; gravity = Gravity.CENTER; setTextColor(0xFF59627A.toInt())
            background = GradientDrawable().apply { setColor(0xF2FFFFFF.toInt()); cornerRadius = dp(28).toFloat(); setStroke(dp(1), 0xFFB7B7B7.toInt()) }
            elevation = dp(8).toFloat(); contentDescription = "MMS feature shortcuts"
            setOnClickListener { showShortcuts() }
        }
        bubble = view
        wm.addView(view, layout(dp(54), dp(54), Gravity.END or Gravity.CENTER_VERTICAL).apply { x = dp(20) })
        handler.removeCallbacks(hideBubble); handler.postDelayed(hideBubble, 7000L)
    }

    private fun showShortcuts() {
        handler.removeCallbacks(hideBubble); removeBubble(); removePanel()
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; setPadding(dp(12), dp(12), dp(12), dp(12))
            background = GradientDrawable().apply { setColor(0xF2222633.toInt()); cornerRadius = dp(18).toFloat() }
        }
        root.addView(TextView(this).apply { text = "MMS SHORTCUTS"; setTextColor(Color.WHITE); textSize = 12f; setPadding(dp(8), dp(5), dp(8), dp(10)) })
        val list = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        shortcuts.forEach { item ->
            val row = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
                setPadding(dp(8), dp(11), dp(8), dp(11)); isClickable = true
                background = GradientDrawable().apply { setColor(0x1FFFFFFF); cornerRadius = dp(12).toFloat() }
                setOnClickListener { openShortcut(item.id) }
            }
            row.addView(TextView(this).apply { text = item.icon; textSize = 17f; gravity = Gravity.CENTER; setTextColor(0xFFE1D7FF.toInt()) }, LinearLayout.LayoutParams(dp(38), dp(30)))
            row.addView(TextView(this).apply { text = item.title; textSize = 14f; setTextColor(Color.WHITE) })
            list.addView(row, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(5) })
        }
        root.addView(ScrollView(this).apply { addView(list) }, LinearLayout.LayoutParams(dp(244), dp(360)))
        root.addView(TextView(this).apply {
            text = "Close"; gravity = Gravity.CENTER; setTextColor(0xFFBFC6FF.toInt()); setPadding(dp(8), dp(10), dp(8), dp(4))
            setOnClickListener { removePanel() }
        })
        panel = root
        wm.addView(root, layout(dp(270), WindowManager.LayoutParams.WRAP_CONTENT, Gravity.END or Gravity.CENTER_VERTICAL).apply { x = dp(12) })
    }

    private fun openShortcut(id: String) {
        startActivity(Intent(this, MainActivity::class.java).apply {
            action = "com.mms.OPEN_SHORTCUT"; putExtra("mms_shortcut", id)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        })
        removePanel()
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
    private fun removeBubble() { bubble?.let { runCatching { wm.removeView(it) } }; bubble = null }
    private fun removePanel() { panel?.let { runCatching { wm.removeView(it) } }; panel = null }
    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null); removeBubble(); removePanel()
        edge?.let { runCatching { wm.removeView(it) } }; edge = null
        super.onDestroy()
    }
    override fun onBind(intent: Intent?): IBinder? = null
}