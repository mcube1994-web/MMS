package com.mms.mms

import androidx.media3.common.AudioAttributes
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService

@OptIn(UnstableApi::class)
class MmsPlaybackService : MediaSessionService() {
    companion object {
        @Volatile var currentAudioSessionId: Int = 0
        @Volatile internal var notificationProvider: MmsMediaNotificationProvider? = null
    }
    private var mediaSession: MediaSession? = null

    override fun onCreate() {
        super.onCreate()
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

    override fun onDestroy() {
        mediaSession?.run {
            player.release()
            release()
        }
        mediaSession = null
        currentAudioSessionId = 0
        notificationProvider = null
        super.onDestroy()
    }
}
