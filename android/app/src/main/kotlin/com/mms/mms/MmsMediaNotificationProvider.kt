package com.mms.mms

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import android.graphics.Path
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
 * Adds Mms's compact live waveform artwork to the existing Media3 media
 * notification. Media3 still owns foreground-service and media-action handling.
 *
 * Android 13+ System UI may choose its own media-card presentation; the large
 * icon remains populated as the artwork fallback when custom RemoteViews are
 * not used by the platform.
 */
@OptIn(UnstableApi::class)
internal class MmsMediaNotificationProvider(context: Context) : MediaNotification.Provider {
    private val delegate = DefaultMediaNotificationProvider.Builder(context)
        .setChannelId("mms_media_playback")
        .build()
    private val renderer = MmsNotificationWaveRenderer()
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
        val artwork = renderer.render(MmsNotificationWaveContract.currentWaveform(), MmsNotificationWaveContract.currentBass())

        // Android 13+ uses the MediaSession for its system media card. Supplying
        // largeIcon also gives System UI the same live visualizer artwork.
        notification.largeIcon = android.graphics.drawable.Icon.createWithBitmap(artwork)

        val views = RemoteViews(appContext.packageName, R.layout.mms_notification_media)
        views.setImageViewBitmap(R.id.mms_notification_visualizer, artwork)
        views.setTextViewText(
            R.id.mms_notification_title,
            player.mediaMetadata.title ?: "MMS"
        )
        views.setTextViewText(
            R.id.mms_notification_artist,
            player.mediaMetadata.artist ?: "Your music, your universe"
        )

        val canGoPrevious = player.isCommandAvailable(Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM)
        val canGoNext = player.isCommandAvailable(Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM)
        val canPlayPause = player.isCommandAvailable(Player.COMMAND_PLAY_PAUSE)

        views.setViewVisibility(
            R.id.mms_notification_previous,
            if (canGoPrevious) View.VISIBLE else View.INVISIBLE
        )
        views.setViewVisibility(
            R.id.mms_notification_next,
            if (canGoNext) View.VISIBLE else View.INVISIBLE
        )
        views.setViewVisibility(
            R.id.mms_notification_play_pause,
            if (canPlayPause) View.VISIBLE else View.INVISIBLE
        )

        if (canGoPrevious) {
            views.setImageViewResource(R.id.mms_notification_previous, android.R.drawable.ic_media_previous)
            views.setOnClickPendingIntent(
                R.id.mms_notification_previous,
                actionFactory.createMediaActionPendingIntent(
                    mediaSession,
                    Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM.toLong()
                )
            )
        }
        if (canGoNext) {
            views.setImageViewResource(R.id.mms_notification_next, android.R.drawable.ic_media_next)
            views.setOnClickPendingIntent(
                R.id.mms_notification_next,
                actionFactory.createMediaActionPendingIntent(
                    mediaSession,
                    Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM.toLong()
                )
            )
        }
        if (canPlayPause) {
            views.setImageViewResource(
                R.id.mms_notification_play_pause,
                if (player.isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
            )
            views.setOnClickPendingIntent(
                R.id.mms_notification_play_pause,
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

/** Small reusable waveform bitmap renderer; no per-refresh bitmap allocation. */
private class MmsNotificationWaveRenderer {
    private val width = 512
    private val height = 256
    private val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    private val canvas = Canvas(bitmap)
    private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val wavePath = Path()
    private val glowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
        color = Color.rgb(100, 174, 255)
        alpha = 95
        maskFilter = BlurMaskFilter(12f, BlurMaskFilter.Blur.NORMAL)
    }
    private val wavePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val baselinePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        alpha = 34
        strokeWidth = 1f
    }

    fun render(samples: FloatArray, bass: Float): Bitmap {
        val safeBass = bass.coerceIn(0f, 1f)
        backgroundPaint.shader = LinearGradient(
            0f, 0f, width.toFloat(), height.toFloat(),
            intArrayOf(Color.rgb(8, 13, 37), Color.rgb(25, 24, 64), Color.rgb(10, 31, 59)),
            null,
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), backgroundPaint)

        val centerY = height * .53f
        val amplitude = 34f + safeBass * 55f
        val stroke = 2.2f + safeBass * 2.2f
        val count = samples.size.coerceAtLeast(2)
        wavePath.reset()
        for (index in 0 until count) {
            val sample = samples.getOrElse(index) { 0f }.coerceIn(-1f, 1f)
            val x = 28f + index.toFloat() / (count - 1) * (width - 56f)
            val y = centerY - sample * amplitude
            if (index == 0) wavePath.moveTo(x, y) else wavePath.lineTo(x, y)
        }
        canvas.drawLine(28f, centerY, width - 28f, centerY, baselinePaint)
        glowPaint.strokeWidth = stroke * 4f
        glowPaint.alpha = (45 + safeBass * 95).toInt()
        canvas.drawPath(wavePath, glowPaint)
        wavePaint.strokeWidth = stroke
        wavePaint.shader = LinearGradient(
            0f, centerY - amplitude, width.toFloat(), centerY + amplitude,
            intArrayOf(Color.rgb(105, 210, 255), Color.rgb(174, 145, 255), Color.rgb(238, 198, 119)),
            null,
            Shader.TileMode.CLAMP
        )
        canvas.drawPath(wavePath, wavePaint)
        return bitmap
    }
}
