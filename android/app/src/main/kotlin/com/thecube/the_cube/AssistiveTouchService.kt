package com.thecube.the_cube

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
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

/** Opt-in, edge-triggered shortcuts. No accessibility event monitoring or global touch capture. */
class AssistiveTouchService : Service() {
    private lateinit var wm: WindowManager
    private val handler = Handler(Looper.getMainLooper())
    private var edge: View? = null
    private var bubble: View? = null
    private var panel: View? = null
    private val prefs by lazy { getSharedPreferences("mms_assistive_touch", Context.MODE_PRIVATE) }
    private val hideBubble = Runnable { removeBubble() }

    override fun onCreate() {
        super.onCreate()
        wm = getSystemService(WINDOW_SERVICE) as WindowManager
        if (Build.VERSION.SDK_INT >= 23 && !android.provider.Settings.canDrawOverlays(this)) {
            stopSelf(); return
        }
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
        if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else WindowManager.LayoutParams.TYPE_PHONE,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
        PixelFormat.TRANSLUCENT
    ).apply { this.gravity = gravity }

    private fun showBubble() {
        removeBubble()
        val view = TextView(this).apply {
            text = "●"; textSize = 22f; gravity = Gravity.CENTER; setTextColor(0xFF59627A.toInt())
            background = GradientDrawable().apply {
                setColor(0xF2FFFFFF.toInt()); cornerRadius = dp(28).toFloat()
                setStroke(dp(1), 0xFFB7B7B7.toInt())
            }
            elevation = dp(8).toFloat()
            contentDescription = "MMS app shortcuts"
            setOnClickListener { showApps() }
        }
        bubble = view
        wm.addView(view, layout(dp(54), dp(54), Gravity.END or Gravity.CENTER_VERTICAL).apply { x = dp(20) })
        handler.removeCallbacks(hideBubble)
        handler.postDelayed(hideBubble, 7000L)
    }

    private fun showApps() {
        handler.removeCallbacks(hideBubble); removeBubble(); removePanel()
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; setPadding(dp(12), dp(12), dp(12), dp(12))
            background = GradientDrawable().apply { setColor(0xF2222633.toInt()); cornerRadius = dp(18).toFloat() }
        }
        root.addView(TextView(this).apply {
            text = "Apps  ·  long-press to pin"; setTextColor(Color.WHITE); textSize = 13f
            setTypeface(null, Typeface.BOLD); setPadding(dp(6), dp(4), dp(6), dp(10))
        })
        val list = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val pinned = prefs.getStringSet("pinned", emptySet())?.toMutableSet() ?: mutableSetOf()
        val pm = packageManager
        val launchables = pm.queryIntentActivities(
            Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0
        ).distinctBy { it.activityInfo.packageName }
            .filter { it.activityInfo.packageName != packageName }
            .sortedWith(compareByDescending<android.content.pm.ResolveInfo> { pinned.contains(it.activityInfo.packageName) }
                .thenBy { it.loadLabel(pm).toString().lowercase() })
        launchables.forEach { app ->
            val pkg = app.activityInfo.packageName
            list.addView(TextView(this).apply {
                text = (if (pinned.contains(pkg)) "★  " else "　") + app.loadLabel(pm)
                textSize = 14f; setTextColor(Color.WHITE); setPadding(dp(10), dp(11), dp(10), dp(11))
                setOnClickListener {
                    pm.getLaunchIntentForPackage(pkg)?.let { it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK); startActivity(it) }
                    removePanel()
                }
                setOnLongClickListener {
                    if (!pinned.add(pkg)) pinned.remove(pkg)
                    prefs.edit().putStringSet("pinned", pinned).apply()
                    showApps(); true
                }
            })
        }
        val scroll = ScrollView(this).apply { addView(list) }
        root.addView(scroll, LinearLayout.LayoutParams(dp(250), dp(330)))
        root.addView(TextView(this).apply {
            text = "Close"; gravity = Gravity.CENTER; setTextColor(0xFFBFC6FF.toInt())
            setPadding(dp(8), dp(10), dp(8), dp(4)); setOnClickListener { removePanel() }
        })
        panel = root
        wm.addView(root, layout(dp(280), WindowManager.LayoutParams.WRAP_CONTENT,
            Gravity.END or Gravity.CENTER_VERTICAL).apply { x = dp(12) })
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