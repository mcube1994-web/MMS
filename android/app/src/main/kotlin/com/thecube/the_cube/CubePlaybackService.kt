package com.thecube.the_cube

import android.os.Handler
import android.os.Looper
import androidx.media3.common.AudioAttributes
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService

class CubePlaybackService : MediaSessionService() {
    companion object { @Volatile var currentAudioSessionId: Int = 0 }

    private var mediaSession: MediaSession? = null
    private var notificationProvider: CubeMediaNotificationProvider? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onCreate() {
        super.onCreate()

        val provider = CubeMediaNotificationProvider(this)
        notificationProvider = provider
        setMediaNotificationProvider(provider)
        CubeNotificationWaveContract.onWaveChanged = {
            mainHandler.post { notificationProvider?.refreshNotification() }
        }

        val player = ExoPlayer.Builder(this)
            .setAudioAttributes(AudioAttributes.DEFAULT, true)
            .setHandleAudioBecomingNoisy(true)
            .build()
        currentAudioSessionId = player.audioSessionId
        mediaSession = MediaSession.Builder(this, player).build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? =
        mediaSession

    override fun onDestroy() {
        CubeNotificationWaveContract.onWaveChanged = null
        CubeNotificationWaveContract.reset()
        mediaSession?.run {
            player.release()
            release()
        }
        mediaSession = null
        notificationProvider = null
        currentAudioSessionId = 0
        super.onDestroy()
    }
}
