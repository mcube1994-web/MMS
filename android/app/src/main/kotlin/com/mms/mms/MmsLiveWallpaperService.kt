package com.mms.mms

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.os.Handler
import android.os.Looper
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import kotlin.random.Random

/**
 * Lightweight native live-wallpaper V1.
 * Uses a procedural starfield and orbiting planets so the wallpaper works
 * without network access or unlicensed bundled artwork.
 */
class MmsLiveWallpaperService : WallpaperService() {
    override fun onCreateEngine(): Engine = StarfieldEngine()

    inner class StarfieldEngine : Engine() {
        private val handler = Handler(Looper.getMainLooper())
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val random = Random(4207)
        private val stars = List(180) {
            Star(random.nextFloat(), random.nextFloat(), .35f + random.nextFloat() * 1.5f,
                .35f + random.nextFloat() * .65f, random.nextFloat() * 6.28f)
        }
        private var visible = false
        private var frame = 0L
        private var widthPx = 1
        private var heightPx = 1
        private val drawFrame = object : Runnable {
            override fun run() {
                if (!visible) return
                draw()
                handler.postDelayed(this, 50L)
            }
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            super.onSurfaceChanged(holder, format, width, height)
            widthPx = width.coerceAtLeast(1)
            heightPx = height.coerceAtLeast(1)
            draw()
        }

        override fun onVisibilityChanged(isVisible: Boolean) {
            visible = isVisible
            handler.removeCallbacks(drawFrame)
            if (visible) handler.post(drawFrame)
        }

        override fun onDestroy() {
            visible = false
            handler.removeCallbacks(drawFrame)
            super.onDestroy()
        }

        private fun draw() {
            val holder = surfaceHolder
            var canvas: Canvas? = null
            try {
                canvas = holder.lockCanvas()
                if (canvas != null) render(canvas)
            } catch (_: Exception) {
            } finally {
                if (canvas != null) holder.unlockCanvasAndPost(canvas)
            }
        }

        private fun render(canvas: Canvas) {
            val w = widthPx.toFloat()
            val h = heightPx.toFloat()
            val t = frame++ * .035f
            val scene = getSharedPreferences("mms_live_wallpaper", MODE_PRIVATE)
                .getString("scene", "cosmic") ?: "cosmic"
            val palette = when (scene) {
                "aurora" -> intArrayOf(Color.rgb(150, 255, 220), Color.rgb(18, 110, 125), Color.rgb(2, 12, 32))
                "sunset" -> intArrayOf(Color.rgb(255, 190, 120), Color.rgb(160, 55, 95), Color.rgb(25, 12, 45))
                "ocean" -> intArrayOf(Color.rgb(80, 220, 255), Color.rgb(8, 75, 135), Color.rgb(1, 8, 28))
                "ember" -> intArrayOf(Color.rgb(255, 185, 90), Color.rgb(155, 45, 24), Color.rgb(20, 5, 12))
                "mono" -> intArrayOf(Color.rgb(235, 240, 255), Color.rgb(75, 85, 110), Color.rgb(5, 7, 16))
                else -> intArrayOf(Color.rgb(125, 105, 255), Color.rgb(35, 28, 91), Color.rgb(3, 5, 22))
            }
            paint.shader = null
            canvas.drawColor(palette[2])
            paint.shader = RadialGradient(w * .30f, h * .35f, w * .85f,
                intArrayOf(palette[0], palette[1], palette[2]),
                floatArrayOf(0f, .48f, 1f), Shader.TileMode.CLAMP)
            canvas.drawRect(0f, 0f, w, h, paint)
            paint.shader = null

            for (star in stars) {
                val twinkle = (.55f + .45f * sin(t * star.speed + star.phase)).coerceIn(.08f, 1f)
                paint.color = Color.argb((twinkle * 230).toInt(), 205, 225, 255)
                paint.alpha = (twinkle * 220).toInt()
                canvas.drawCircle(star.x * w, star.y * h, star.radius, paint)
            }

            val cx = w * (.72f + .018f * sin(t * .22f))
            val cy = h * .36f
            val radius = w * .155f
            paint.shader = RadialGradient(cx - radius * .35f, cy - radius * .38f, radius * 1.5f,
                intArrayOf(palette[0], palette[1], palette[2], Color.rgb(3, 8, 24)),
                floatArrayOf(0f, .42f, .78f, 1f), Shader.TileMode.CLAMP)
            canvas.drawCircle(cx, cy, radius, paint)
            paint.shader = null

            // Soft planetary halo and orbiting moon.
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 2f
            paint.color = Color.argb(85, Color.red(palette[0]), Color.green(palette[0]), Color.blue(palette[0]))
            canvas.drawOval(cx - radius * 1.65f, cy - radius * .48f,
                cx + radius * 1.65f, cy + radius * .48f, paint)
            paint.style = Paint.Style.FILL
            val moonAngle = t * .55f
            val mx = cx + cos(moonAngle) * radius * 1.55f
            val my = cy + sin(moonAngle) * radius * .48f
            paint.color = Color.rgb(202, 219, 255)
            canvas.drawCircle(mx, my, radius * .12f, paint)

            // A distant violet planet gives the scene depth.
            val px = w * (.20f + .025f * sin(t * .12f))
            val py = h * .72f
            paint.shader = RadialGradient(px - w * .025f, py - w * .025f, w * .10f,
                intArrayOf(Color.rgb(240, 225, 255), palette[0], palette[1]),
                null, Shader.TileMode.CLAMP)
            canvas.drawCircle(px, py, w * .075f, paint)
            paint.shader = null
        }

        private data class Star(val x: Float, val y: Float, val radius: Float,
                                val speed: Float, val phase: Float)
    }
}
