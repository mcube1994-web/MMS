package com.thecube.the_cube

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.view.View
import android.widget.RemoteViews
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.CommandButton
import androidx.media3.session.DefaultMediaNotificationProvider
import androidx.media3.session.MediaNotification
import com.google.common.collect.ImmutableList

/**
 * Adds Cube's live blurred spectrum artwork to the existing Media3 media
 * notification. Media3 still owns foreground-service and media-action handling.
 *
 * Android 13+ System UI may choose its own media-card presentation; the large
 * icon remains populated as the artwork fallback when custom RemoteViews are
 * not used by the platform.
 */
@OptIn(UnstableApi::class)
internal class CubeMediaNotificationProvider(context: Context) : MediaNotification.Provider {
    private val delegate = DefaultMediaNotificationProvider.Builder(context)
        .setChannelId("cube_media_playback")
        .build()
    private val renderer = CubeNotificationWaveRenderer()
    private val appContext = context.applicationContext
    @Volatile private var refreshAction: (() -> Unit)? = null

    fun refreshNotification() {
        refreshAction?.invoke()
    }

    override fun createNotification(
        mediaSession: androidx.media3.session.MediaSession,
        mediaButtonPreferences: ImmutableList<CommandButton>,
        actionFactory: MediaNotification.ActionFactory,
        onNotificationChangedCallback: MediaNotification.Provider.Callback
    ): MediaNotification {
        val delegateCallback = MediaNotification.Provider.Callback { updated ->
            val decorated = decorateNotification(updated, mediaSession, actionFactory)
            onNotificationChangedCallback.onNotificationChanged(decorated)
        }
        val initial = delegate.createNotification(
            mediaSession,
            mediaButtonPreferences,
            actionFactory,
            delegateCallback
        )
        val decorated = decorateNotification(initial, mediaSession, actionFactory)
        refreshAction = {
            onNotificationChangedCallback.onNotificationChanged(
                decorateNotification(decorated, mediaSession, actionFactory)
            )
        }
        return decorated
    }

    @Suppress("DEPRECATION")
    private fun decorateNotification(
        mediaNotification: MediaNotification,
        mediaSession: androidx.media3.session.MediaSession,
        actionFactory: MediaNotification.ActionFactory
    ): MediaNotification {
        val notification = mediaNotification.notification
        val player = mediaSession.player
        val artwork = renderer.render(CubeNotificationWaveContract.currentBands())

        // Android 13+ uses the MediaSession for its system media card. Supplying
        // largeIcon also gives System UI the same live visualizer artwork.
        notification.largeIcon = android.graphics.drawable.Icon.createWithBitmap(artwork)

        val views = RemoteViews(appContext.packageName, R.layout.cube_notification_media)
        views.setImageViewBitmap(R.id.cube_notification_visualizer, artwork)
        views.setTextViewText(
            R.id.cube_notification_title,
            player.mediaMetadata.title ?: "The Cube"
        )
        views.setTextViewText(
            R.id.cube_notification_artist,
            player.mediaMetadata.artist ?: "Your music, your universe"
        )

        val canGoPrevious = player.isCommandAvailable(Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM)
        val canGoNext = player.isCommandAvailable(Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM)
        val canPlayPause = player.isCommandAvailable(Player.COMMAND_PLAY_PAUSE)

        views.setViewVisibility(
            R.id.cube_notification_previous,
            if (canGoPrevious) View.VISIBLE else View.INVISIBLE
        )
        views.setViewVisibility(
            R.id.cube_notification_next,
            if (canGoNext) View.VISIBLE else View.INVISIBLE
        )
        views.setViewVisibility(
            R.id.cube_notification_play_pause,
            if (canPlayPause) View.VISIBLE else View.INVISIBLE
        )

        if (canGoPrevious) {
            views.setImageViewResource(R.id.cube_notification_previous, android.R.drawable.ic_media_previous)
            views.setOnClickPendingIntent(
                R.id.cube_notification_previous,
                actionFactory.createMediaActionPendingIntent(
                    mediaSession,
                    Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM.toLong()
                )
            )
        }
        if (canGoNext) {
            views.setImageViewResource(R.id.cube_notification_next, android.R.drawable.ic_media_next)
            views.setOnClickPendingIntent(
                R.id.cube_notification_next,
                actionFactory.createMediaActionPendingIntent(
                    mediaSession,
                    Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM.toLong()
                )
            )
        }
        if (canPlayPause) {
            views.setImageViewResource(
                R.id.cube_notification_play_pause,
                if (player.isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
            )
            views.setOnClickPendingIntent(
                R.id.cube_notification_play_pause,
                actionFactory.createMediaActionPendingIntent(
                    mediaSession,
                    Player.COMMAND_PLAY_PAUSE.toLong()
                )
            )
        }

        notification.contentView = views
        notification.bigContentView = views
        notification.headsUpContentView = views
        return mediaNotification
    }

    override fun handleCustomCommand(
        session: androidx.media3.session.MediaSession,
        action: String,
        extras: android.os.Bundle
    ): Boolean = delegate.handleCustomCommand(session, action, extras)
}

/** Small, reusable software bitmap renderer; no per-frame bitmap allocation. */
private class CubeNotificationWaveRenderer {
    private val width = 512
    private val height = 256
    private val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    private val canvas = Canvas(bitmap)
    private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val glowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.rgb(107, 151, 255)
        alpha = 170
        maskFilter = BlurMaskFilter(17f, BlurMaskFilter.Blur.NORMAL)
    }
    private val barPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        shader = LinearGradient(
            0f, 72f, 0f, 214f,
            intArrayOf(Color.rgb(111, 208, 255), Color.rgb(170, 133, 255), Color.rgb(245, 151, 221)),
            null,
            Shader.TileMode.CLAMP
        )
    }
    private val baselinePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        alpha = 55
        strokeWidth = 1.5f
    }

    fun render(bands: FloatArray): Bitmap {
        backgroundPaint.shader = LinearGradient(
            0f, 0f, width.toFloat(), height.toFloat(),
            intArrayOf(Color.rgb(8, 13, 37), Color.rgb(29, 26, 74), Color.rgb(14, 35, 67)),
            null,
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), backgroundPaint)

        val leftGlow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                115f, 125f, 190f,
                intArrayOf(0x665A7DFF, 0x005A7DFF.toInt()),
                null,
                Shader.TileMode.CLAMP
            )
        }
        val rightGlow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                405f, 120f, 180f,
                intArrayOf(0x5554D6D0, 0x0054D6D0.toInt()),
                null,
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), leftGlow)
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), rightGlow)

        val count = CubeNotificationWaveContract.BAND_COUNT
        val slot = width.toFloat() / (count + 8)
        val barWidth = slot * 0.58f
        val baseline = 190f
        canvas.drawLine(40f, baseline + 9f, width - 40f, baseline + 9f, baselinePaint)

        for (index in 0 until count) {
            val value = bands.getOrElse(index) { 0f }.coerceIn(0f, 1f)
            val eased = value * (0.78f + value * 0.22f)
            val barHeight = 7f + eased * 105f
            val x = (width - count * slot) / 2f + index * slot
            val top = baseline - barHeight
            val rect = RectF(x, top, x + barWidth, baseline)

            canvas.drawRoundRect(rect, barWidth / 2f, barWidth / 2f, glowPaint)
            canvas.drawRoundRect(rect, barWidth / 2f, barWidth / 2f, barPaint)
        }
        return bitmap
    }
}
