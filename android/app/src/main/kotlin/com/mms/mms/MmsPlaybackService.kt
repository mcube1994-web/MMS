package com.mms.mms

import androidx.media3.common.AudioAttributes
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService
import android.os.Handler
import android.os.Looper
import android.os.SystemClock

@OptIn(UnstableApi::class)
class MmsPlaybackService : MediaSessionService() {
    companion object {
        @Volatile var currentAudioSessionId: Int = 0
        @Volatile internal var notificationProvider: MmsMediaNotificationProvider? = null
        @Volatile private var serviceInstance: MmsPlaybackService? = null
        internal fun scheduleSleepTimer(minutes: Int): Long? = serviceInstance?.scheduleSleepTimerInternal(minutes)
        internal fun cancelSleepTimer() { serviceInstance?.cancelSleepTimerInternal() }
        internal fun sleepTimerRemainingMs(): Long = serviceInstance?.sleepTimerRemainingMsInternal() ?: 0L
    }
    private var mediaSession: MediaSession? = null
    private val sleepTimerHandler = Handler(Looper.getMainLooper())
    private var sleepTimerTask: Runnable? = null
    private var sleepTimerDeadlineMs = 0L

    override fun onCreate() {
        super.onCreate()
        serviceInstance = this
        val provider = MmsMediaNotificationProvider(this)
        notificationProvider = provider
        setMediaNotificationProvider(provider)
        val player = ExoPlayer.Builder(this)
            .setAudioAttributes(AudioAttributes.DEFAULT, true)
            .setHandleAudioBecomingNoisy(true)
            .build()
        currentAudioSessionId = player.audioSessionId
        mediaSession = MediaSession.Builder(this, player).build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? =
        mediaSession

    private fun scheduleSleepTimerInternal(minutes: Int): Long? {
        if (minutes !in 10..120 || mediaSession?.player?.isPlaying != true) return null
        cancelSleepTimerInternal()
        val durationMs = minutes * 60_000L
        sleepTimerDeadlineMs = SystemClock.elapsedRealtime() + durationMs
        val task = Runnable {
            // Pause only: retain the current position and queue for later resume.
            mediaSession?.player?.pause()
            sleepTimerTask = null
            sleepTimerDeadlineMs = 0L
        }
        sleepTimerTask = task
        sleepTimerHandler.postDelayed(task, durationMs)
        return durationMs
    }

    private fun cancelSleepTimerInternal() {
        sleepTimerTask?.let { sleepTimerHandler.removeCallbacks(it) }
        sleepTimerTask = null
        sleepTimerDeadlineMs = 0L
    }

    private fun sleepTimerRemainingMsInternal(): Long =
        (sleepTimerDeadlineMs - SystemClock.elapsedRealtime()).coerceAtLeast(0L)

    override fun onDestroy() {
        mediaSession?.run {
            player.release()
            release()
        }
        mediaSession = null
        cancelSleepTimerInternal()
        currentAudioSessionId = 0
        notificationProvider = null
        serviceInstance = null
        super.onDestroy()
    }
}
