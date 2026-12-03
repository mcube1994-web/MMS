package com.mms.mms

import android.content.Context
import android.media.AudioManager
import android.media.audiofx.Equalizer
import android.media.audiofx.BassBoost
import android.media.audiofx.Virtualizer
import android.media.audiofx.LoudnessEnhancer
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.cos
import kotlin.math.sin

@OptIn(UnstableApi::class)
class MmsPlaybackService : MediaSessionService() {
    companion object {
        @Volatile var currentAudioSessionId: Int = 0
        @Volatile internal var notificationProvider: MmsMediaNotificationProvider? = null
        @Volatile private var serviceInstance: MmsPlaybackService? = null

        internal fun scheduleSleepTimer(minutes: Int): Long? =
            serviceInstance?.scheduleSleepTimerInternal(minutes)
        internal fun cancelSleepTimer() { serviceInstance?.cancelSleepTimerInternal() }
        internal fun sleepTimerRemainingMs(): Long =
            serviceInstance?.sleepTimerRemainingMsInternal() ?: 0L
        internal fun setMasterVolume(volume: Float) {
            serviceInstance?.setMasterVolumeInternal(volume)
        }
        internal fun setCrossfadeDurationMs(durationMs: Long) {
            serviceInstance?.setCrossfadeDurationInternal(durationMs)
        }
        internal fun crossfadeDurationMs(): Long =
            serviceInstance?.crossfadeDurationMs ?: 0L

        internal fun initializeEqualizer(sessionId: Int): Map<String, Any>? =
            serviceInstance?.initializeEqualizerInternal(sessionId)
        internal fun setEqualizerBands(levels: List<Int>): Boolean {
            val service = serviceInstance ?: return false
            service.setEqualizerBandsInternal(levels)
            return true
        }
        internal fun setEqualizerEnabled(enabled: Boolean): Boolean {
            val service = serviceInstance ?: return false
            service.setEqualizerEnabledInternal(enabled)
            return true
        }
        internal fun releaseEqualizer() { serviceInstance?.releaseEqualizerInternal() }
        internal fun initializeEnvironment(sessionId: Int): Map<String, Any>? =
            serviceInstance?.initializeEnvironmentInternal(sessionId)
        internal fun applyEnvironmentProfile(
            bass: Int, space: Int, gainMb: Int, intensity: Int
        ): Map<String, Any>? = serviceInstance?.applyEnvironmentProfileInternal(
            bass, space, gainMb, intensity
        )
        internal fun releaseEnvironment() { serviceInstance?.releaseEnvironmentInternal() }
    }

    private var mediaSession: MediaSession? = null
    private var activePlayer: ExoPlayer? = null
    private var standbyPlayer: ExoPlayer? = null
    private var equalizerEffect: Equalizer? = null
    private var environmentBass: BassBoost? = null
    private var environmentVirtualizer: Virtualizer? = null
    private var environmentLoudness: LoudnessEnhancer? = null
    private val handler = Handler(Looper.getMainLooper())
    private var sleepTimerTask: Runnable? = null
    private var sleepTimerDeadlineMs = 0L
    private var crossfadeDurationMs = 0L
    private var crossfadeSessionCompatible = false
    private var masterVolume = 1f
    private var preloading = false
    private var preloadingIndex = C.INDEX_UNSET
    private var crossfading = false
    private var fadeStartMs = 0L
    private var fadeLengthMs = 0L
    private var fadeProgress = 0f
    private var failedPreloadIndex = C.INDEX_UNSET
    private var tickerStarted = false
    private var pausedAtItemEnd = false
    private val checkpointPreferences by lazy { getSharedPreferences("mms_playback_checkpoint", MODE_PRIVATE) }
    private var checkpointStarted = false
    private val checkpointTask = object : Runnable {
        override fun run() {
            persistPlaybackCheckpoint()
            if (checkpointStarted) handler.postDelayed(this, 5_000L)
        }
    }

    private val ticker = object : Runnable {
        override fun run() {
            try {
                updateCrossfade()
            } catch (error: Exception) {
                val active = activePlayer
                val standby = standbyPlayer
                if (active != null && standby != null) {
                    recoverCrossfadeFailure(active, standby, "ticker", error)
                } else {
                    stopTicker()
                    Log.e("MmsPlaybackService", "Playback transition ticker failed", error)
                }
            }
            if (tickerStarted) handler.postDelayed(this, 200L)
        }
    }

    private val fadeTicker = object : Runnable {
        override fun run() {
            if (!crossfading) return
            val oldPlayer = activePlayer
            val newPlayer = standbyPlayer
            if (oldPlayer == null || newPlayer == null) {
                cancelCrossfadeInternal()
                return
            }
            try {
                val elapsed = (SystemClock.elapsedRealtime() - fadeStartMs).coerceAtLeast(0L)
                fadeProgress = (elapsed.toFloat() / fadeLengthMs.coerceAtLeast(1L)).coerceIn(0f, 1f)
                applyCrossfadeVolumes(oldPlayer, newPlayer, fadeProgress)
                if (fadeProgress >= 1f) {
                    finishCrossfade(oldPlayer, newPlayer)
                } else {
                    handler.postDelayed(this, 40L)
                }
            } catch (error: Exception) {
                recoverCrossfadeFailure(oldPlayer, newPlayer, "fade", error)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        serviceInstance = this
        // Crossfade is temporarily disabled until background queue progression is verified on-device.
        crossfadeDurationMs = 0L
        val provider = MmsMediaNotificationProvider(this)
        notificationProvider = provider
        setMediaNotificationProvider(provider)

        val primary = createPlayer(handleAudioFocus = true)
        val secondary = createPlayer(handleAudioFocus = false)
        val sharedSessionId = runCatching {
            (getSystemService(Context.AUDIO_SERVICE) as AudioManager).generateAudioSessionId()
        }.getOrDefault(0)
        if (sharedSessionId > 0) {
            runCatching {
                primary.setAudioSessionId(sharedSessionId)
                secondary.setAudioSessionId(sharedSessionId)
            }.onFailure {
                runCatching { secondary.setAudioSessionId(primary.audioSessionId) }
            }
        } else {
            runCatching { secondary.setAudioSessionId(primary.audioSessionId) }
        }
        primary.volume = masterVolume
        secondary.volume = 0f
        activePlayer = primary
        standbyPlayer = secondary
        currentAudioSessionId = primary.audioSessionId
        crossfadeSessionCompatible = primary.audioSessionId > 0 &&
            primary.audioSessionId == secondary.audioSessionId
        attachPlayerListeners(primary)
        attachPlayerListeners(secondary)
        mediaSession = MediaSession.Builder(this, primary).build()
        restorePlaybackCheckpoint(primary)
        restoreSleepTimerInternal()
        checkpointStarted = true
        handler.postDelayed(checkpointTask, 5_000L)
    }

    private fun requireActiveAudioSession(sessionId: Int) {
        if (sessionId <= 0 || activePlayer?.audioSessionId != sessionId) {
            throw IllegalStateException("The requested audio session is not the active MMS playback session")
        }
    }

    private fun initializeEqualizerInternal(sessionId: Int): Map<String, Any> {
        requireActiveAudioSession(sessionId)
        releaseEqualizerInternal()
        val effect = Equalizer(0, sessionId).apply { enabled = true }
        equalizerEffect = effect
        val range = effect.bandLevelRange
        return mapOf(
            "bands" to effect.numberOfBands.toInt(),
            "minLevel" to range[0].toInt(),
            "maxLevel" to range[1].toInt(),
            "centerFrequencies" to (0 until effect.numberOfBands).map {
                effect.getCenterFreq(it.toShort()).toInt()
            }
        )
    }

    private fun setEqualizerBandsInternal(levels: List<Int>) {
        val effect = equalizerEffect ?: throw IllegalStateException("Equalizer is not initialized")
        if (levels.size != 10) throw IllegalArgumentException("Exactly 10 EQ values are required")
        val range = effect.bandLevelRange
        val uiFrequenciesHz = intArrayOf(31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)
        for (band in 0 until effect.numberOfBands) {
            val hardwareFrequencyHz = effect.getCenterFreq(band.toShort()).toDouble() / 1000.0
            val nearestUiIndex = uiFrequenciesHz.indices.minByOrNull { index ->
                kotlin.math.abs(kotlin.math.ln(hardwareFrequencyHz) - kotlin.math.ln(uiFrequenciesHz[index].toDouble()))
            } ?: 0
            val level = levels[nearestUiIndex].coerceIn(range[0].toInt(), range[1].toInt())
            effect.setBandLevel(band.toShort(), level.toShort())
        }
    }

    private fun setEqualizerEnabledInternal(enabled: Boolean) {
        val effect = equalizerEffect ?: throw IllegalStateException("Equalizer is not initialized")
        effect.enabled = enabled
    }

    private fun releaseEqualizerInternal() {
        runCatching { equalizerEffect?.release() }
        equalizerEffect = null
    }

    private fun initializeEnvironmentInternal(sessionId: Int): Map<String, Any> {
        requireActiveAudioSession(sessionId)
        releaseEnvironmentInternal()
        environmentBass = runCatching { BassBoost(0, sessionId) }.getOrNull()
        environmentVirtualizer = runCatching { Virtualizer(0, sessionId) }.getOrNull()
        environmentLoudness = runCatching { LoudnessEnhancer(sessionId) }.getOrNull()
        return environmentEffectStatus()
    }

    private fun applyEnvironmentProfileInternal(
        bass: Int, space: Int, gainMb: Int, intensity: Int
    ): Map<String, Any> {
        val scale = intensity.coerceIn(0, 100) / 100.0
        environmentBass?.takeIf { it.hasControl() }?.let {
            it.setStrength((bass * scale).toInt().coerceIn(0, 1000).toShort())
            it.enabled = bass > 0 && intensity > 0
        }
        environmentVirtualizer?.takeIf { it.hasControl() }?.let {
            it.setStrength((space * scale).toInt().coerceIn(0, 1000).toShort())
            it.enabled = space > 0 && intensity > 0
        }
        environmentLoudness?.takeIf { it.hasControl() }?.let {
            it.setTargetGain((gainMb * scale).coerceIn(0.0, 1200.0).toInt())
            it.enabled = gainMb > 0 && intensity > 0
        }
        return environmentEffectStatus()
    }

    private fun environmentEffectStatus(): Map<String, Any> = mapOf(
        "bassBoost" to (environmentBass?.hasControl() == true),
        "virtualizer" to (environmentVirtualizer?.hasControl() == true),
        "loudnessEnhancer" to (environmentLoudness?.hasControl() == true)
    )

    private fun releaseEnvironmentInternal() {
        runCatching { environmentBass?.release() }
        runCatching { environmentVirtualizer?.release() }
        runCatching { environmentLoudness?.release() }
        environmentBass = null
        environmentVirtualizer = null
        environmentLoudness = null
    }

    private fun createPlayer(handleAudioFocus: Boolean): ExoPlayer =
        ExoPlayer.Builder(this)
            .setWakeMode(C.WAKE_MODE_LOCAL)
            .setAudioAttributes(AudioAttributes.DEFAULT, handleAudioFocus)
            .setHandleAudioBecomingNoisy(true)
            .build()

    private fun attachPlayerListeners(player: ExoPlayer) {
        player.addListener(object : Player.Listener {
            override fun onTimelineChanged(timeline: androidx.media3.common.Timeline, reason: Int) {
                if (player === activePlayer) {
                    persistPlaybackCheckpoint()
                    if (reason == Player.TIMELINE_CHANGE_REASON_PLAYLIST_CHANGED) {
                        failedPreloadIndex = C.INDEX_UNSET
                        cancelCrossfadeInternal()
                    }
                    if (player.isPlaying && crossfadeDurationMs > 0L) startTicker()
                }
            }

            override fun onPositionDiscontinuity(
                oldPosition: Player.PositionInfo,
                newPosition: Player.PositionInfo,
                reason: Int
            ) {
                if (player === activePlayer) persistPlaybackCheckpoint()
                if (player === activePlayer &&
                    reason != Player.DISCONTINUITY_REASON_AUTO_TRANSITION) {
                    cancelCrossfadeInternal()
                }
            }

            override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) {
                if (player !== activePlayer) return
                if (playWhenReady) {
                    pausedAtItemEnd = false
                } else if (reason == Player.PLAY_WHEN_READY_CHANGE_REASON_END_OF_MEDIA_ITEM) {
                    pausedAtItemEnd = true
                } else {
                    pausedAtItemEnd = false
                    if (crossfading || preloading) cancelCrossfadeInternal()
                }
            }

            override fun onIsPlayingChanged(isPlaying: Boolean) {
                if (player !== activePlayer) return
                persistPlaybackCheckpoint()
                if (isPlaying && crossfadeDurationMs > 0L) {
                    pausedAtItemEnd = false
                    startTicker()
                    return
                }
                if (isPlaying) return
                val reachedItemEnd = player.pauseAtEndOfMediaItems &&
                    player.duration > 0L && player.currentPosition >= player.duration
                if (reachedItemEnd && preloading) {
                    pausedAtItemEnd = true
                } else if (crossfading || (preloading && !player.playWhenReady)) {
                    cancelCrossfadeInternal()
                } else if (!preloading && !crossfading) {
                    stopTicker()
                }
            }

            override fun onShuffleModeEnabledChanged(shuffleModeEnabled: Boolean) {
                if (player === activePlayer) {
                    failedPreloadIndex = C.INDEX_UNSET
                    cancelCrossfadeInternal()
                    if (player.isPlaying && crossfadeDurationMs > 0L) startTicker()
                }
            }

            override fun onRepeatModeChanged(repeatMode: Int) {
                if (player === activePlayer) {
                    failedPreloadIndex = C.INDEX_UNSET
                    cancelCrossfadeInternal()
                    if (repeatMode == Player.REPEAT_MODE_ONE) { activePlayer?.pauseAtEndOfMediaItems = false; stopTicker() }
                    else if (player.isPlaying && crossfadeDurationMs > 0L) startTicker()
                }
            }

            override fun onPlayerError(error: androidx.media3.common.PlaybackException) {
                Log.e("MmsPlaybackService", "Player error: index=${player.currentMediaItemIndex}, queue=${player.mediaItemCount}, state=${player.playbackState}, code=${error.errorCodeName}", error)
                if (player === standbyPlayer && preloading) {
                    failedPreloadIndex = preloadingIndex
                    cancelCrossfadeInternal()
                    activePlayer?.pauseAtEndOfMediaItems = false
                    stopTicker()
                } else if (player === activePlayer) {
                    // Do not strand continuous playback on a broken stream.
                    handler.post {
                        val current = activePlayer ?: return@post
                        if (current.mediaItemCount > 0 &&
                            current.nextMediaItemIndex != C.INDEX_UNSET &&
                            current.nextMediaItemIndex != current.currentMediaItemIndex) {
                            current.seekToNextMediaItem()
                            current.prepare()
                            current.play()
                        } else {
                            current.pause()
                            persistPlaybackCheckpoint()
                        }
                    }
                }
            }

            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                if (player === activePlayer) {
                    persistPlaybackCheckpoint()
                    failedPreloadIndex = C.INDEX_UNSET
                    if (reason == Player.MEDIA_ITEM_TRANSITION_REASON_AUTO) cancelCrossfadeInternal()
                    if (player.isPlaying && crossfadeDurationMs > 0L) startTicker()
                }
            }
        })
    }

    override fun onTaskRemoved(rootIntent: android.content.Intent?) {
        val player = activePlayer
        Log.i("MmsPlaybackService", "MMS task removed from Recents: stopping playback; playing=${player?.isPlaying}, ready=${player?.playWhenReady}, state=${player?.playbackState}")
        // User explicitly dismissed MMS from Recents: stop audio instead of
        // keeping the MediaSessionService alive in the background.
        runCatching {
            player?.stop()
            player?.clearMediaItems()
        }.onFailure {
            Log.w("MmsPlaybackService", "Could not fully clear playback after task removal", it)
        }
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? =
        mediaSession

    private fun isSpokenWordItem(item: MediaItem?): Boolean {
        val album = item?.mediaMetadata?.albumTitle?.toString()
            ?.trim()
            ?.lowercase()
            .orEmpty()
        return album == "mms ebook" || album.startsWith("mms ebook ·") ||
            album.startsWith("mind space")
    }

    private fun updateCrossfade() {
        val active = activePlayer ?: return
        val standby = standbyPlayer ?: return
        // Session-based Android audio effects are attached to one session. Do not
        // crossfade to a second session if the device rejected the shared-session setup.
        if (!crossfadeSessionCompatible) {
            stopTicker()
            return
        }
        if (isSpokenWordItem(active.currentMediaItem)) {
            if (preloading || crossfading) cancelCrossfadeInternal()
            stopTicker()
            return
        }
        if (crossfadeDurationMs <= 0L || active.repeatMode == Player.REPEAT_MODE_ONE ||
            active.duration <= 0L || active.mediaItemCount < 2) {
            active.pauseAtEndOfMediaItems = false;
            stopTicker()
            return
        }
        if (!active.isPlaying) {
            if (preloading && !crossfading && pausedAtItemEnd &&
                standby.playbackState == Player.STATE_READY) {
                beginCrossfade(active, standby)
            } else if (!preloading && !crossfading) {
                stopTicker()
            }
            return
        }

        val nextIndex = active.nextMediaItemIndex
        if (nextIndex == C.INDEX_UNSET || nextIndex == active.currentMediaItemIndex) {
            stopTicker()
            return
        }
        if (isSpokenWordItem(active.getMediaItemAt(nextIndex))) {
            if (preloading || crossfading) cancelCrossfadeInternal()
            stopTicker()
            return
        }
        if (nextIndex == failedPreloadIndex) {
            stopTicker()
            return
        }
        val remaining = (active.duration - active.currentPosition).coerceAtLeast(0L)

        if (!preloading && remaining <= crossfadeDurationMs + 12_000L) {
            prepareStandby(active, standby, nextIndex)
        }
        if (preloading && nextIndex == preloadingIndex &&
            remaining <= crossfadeDurationMs && standby.playbackState == Player.STATE_READY) {
            beginCrossfade(active, standby)
        }
    }

    private fun prepareStandby(active: ExoPlayer, standby: ExoPlayer, nextIndex: Int) {
        val queue = (0 until active.mediaItemCount).map { active.getMediaItemAt(it) }
        if (nextIndex !in queue.indices) return
        runCatching {
            standby.stop()
            standby.clearMediaItems()
            standby.setMediaItems(queue, nextIndex, 0L)
            standby.repeatMode = active.repeatMode
            standby.shuffleModeEnabled = active.shuffleModeEnabled
            standby.setAudioAttributes(AudioAttributes.DEFAULT, false)
            standby.volume = 0f
            standby.prepare()
            // Never let optional crossfade preload pause the authoritative queue player.
            // Normal Media3 playlist transitions must remain available if standby buffers/fails.
            pausedAtItemEnd = false
            preloading = true
            preloadingIndex = nextIndex
        }.onFailure {
            failedPreloadIndex = nextIndex
            active.pauseAtEndOfMediaItems = false
            preloading = false
            preloadingIndex = C.INDEX_UNSET
            stopTicker()
        }
    }

    private fun beginCrossfade(active: ExoPlayer, standby: ExoPlayer) {
        if (crossfading || !preloading || standby.playbackState != Player.STATE_READY) return
        try {
            if (!active.isPlaying && pausedAtItemEnd) {
                standby.volume = masterVolume
                standby.play()
                finishCrossfade(active, standby)
                return
            }
            crossfading = true
            fadeStartMs = SystemClock.elapsedRealtime()
            val remaining = (active.duration - active.currentPosition).coerceAtLeast(0L)
            fadeLengthMs = minOf(crossfadeDurationMs, remaining.takeIf { it > 0L } ?: crossfadeDurationMs)
                .coerceAtLeast(500L)
            fadeProgress = 0f
            standby.play()
            handler.removeCallbacks(fadeTicker)
            handler.post(fadeTicker)
        } catch (error: Exception) {
            recoverCrossfadeFailure(active, standby, "begin", error)
        }
    }

    private fun applyCrossfadeVolumes(oldPlayer: ExoPlayer, newPlayer: ExoPlayer, progress: Float) {
        val angle = progress.coerceIn(0f, 1f) * (Math.PI.toFloat() / 2f)
        oldPlayer.volume = masterVolume * cos(angle)
        newPlayer.volume = masterVolume * sin(angle)
    }

    private fun finishCrossfade(oldPlayer: ExoPlayer, newPlayer: ExoPlayer) {
        handler.removeCallbacks(fadeTicker)
        try {
            oldPlayer.pause()
            oldPlayer.volume = 0f
            oldPlayer.pauseAtEndOfMediaItems = false
            newPlayer.volume = masterVolume
            newPlayer.pauseAtEndOfMediaItems = false
            oldPlayer.setAudioAttributes(AudioAttributes.DEFAULT, false)
            newPlayer.setAudioAttributes(AudioAttributes.DEFAULT, true)

            // Switch the MediaSession before publishing the new active player.
            // If MediaSession rejects the swap, recover using the still-owned old player.
            mediaSession?.setPlayer(newPlayer)
            activePlayer = newPlayer
            standbyPlayer = oldPlayer
            currentAudioSessionId = newPlayer.audioSessionId

            runCatching {
                oldPlayer.stop()
                oldPlayer.clearMediaItems()
                oldPlayer.volume = 0f
            }
            preloading = false
            preloadingIndex = C.INDEX_UNSET
            crossfading = false
            pausedAtItemEnd = false
            fadeProgress = 0f
            if (activePlayer?.isPlaying != true) stopTicker()
        } catch (error: Exception) {
            recoverCrossfadeFailure(oldPlayer, newPlayer, "finish", error)
        }
    }

    /// Restores the existing queue player and disables this one crossfade attempt.
    /// A failed dual-player handoff must never escape the main-thread ticker and
    /// take down the playback service/app; Media3 then continues with normal
    /// single-player item transitions.
    private fun recoverCrossfadeFailure(
        oldPlayer: ExoPlayer,
        newPlayer: ExoPlayer,
        stage: String,
        error: Exception
    ) {
        Log.e("MmsPlaybackService", "Crossfade $stage failed; falling back to normal queue playback", error)
        handler.removeCallbacks(fadeTicker)
        activePlayer = oldPlayer
        standbyPlayer = newPlayer
        currentAudioSessionId = oldPlayer.audioSessionId
        runCatching { mediaSession?.setPlayer(oldPlayer) }
        runCatching {
            newPlayer.pause()
            newPlayer.volume = 0f
            newPlayer.pauseAtEndOfMediaItems = false
            newPlayer.stop()
            newPlayer.clearMediaItems()
            newPlayer.setAudioAttributes(AudioAttributes.DEFAULT, false)
        }
        runCatching {
            oldPlayer.setAudioAttributes(AudioAttributes.DEFAULT, true)
            oldPlayer.pauseAtEndOfMediaItems = false
            oldPlayer.volume = masterVolume
            if (oldPlayer.playbackState != Player.STATE_ENDED && !oldPlayer.isPlaying) {
                oldPlayer.play()
            }
        }
        failedPreloadIndex = preloadingIndex
        preloading = false
        preloadingIndex = C.INDEX_UNSET
        crossfading = false
        pausedAtItemEnd = false
        fadeProgress = 0f
        stopTicker()
        persistPlaybackCheckpoint()
    }

    private fun cancelCrossfadeInternal() {
        handler.removeCallbacks(fadeTicker)
        val active = activePlayer
        val standby = standbyPlayer
        active?.pauseAtEndOfMediaItems = false
        active?.volume = masterVolume
        if (standby != null) {
            runCatching {
                standby.pause()
                standby.stop()
                standby.clearMediaItems()
                standby.volume = 0f
                standby.setAudioAttributes(AudioAttributes.DEFAULT, false)
            }
        }
        preloading = false
        preloadingIndex = C.INDEX_UNSET
        crossfading = false
        pausedAtItemEnd = false
        fadeProgress = 0f
        if (active?.isPlaying != true) stopTicker()
    }

    private fun setMasterVolumeInternal(volume: Float) {
        masterVolume = volume.coerceIn(0f, 1f)
        val active = activePlayer ?: return
        val standby = standbyPlayer ?: return
        if (crossfading) applyCrossfadeVolumes(active, standby, fadeProgress)
        else active.volume = masterVolume
    }

    private fun setCrossfadeDurationInternal(durationMs: Long) {
        crossfadeDurationMs = durationMs.coerceIn(0L, 12_000L)
        getSharedPreferences("mms_playback", MODE_PRIVATE).edit()
            .putLong("crossfade_duration_ms", crossfadeDurationMs).apply()
        failedPreloadIndex = C.INDEX_UNSET
        cancelCrossfadeInternal()
        if (crossfadeDurationMs > 0L && activePlayer?.isPlaying == true) startTicker()
        else stopTicker()
    }

    private fun startTicker() {
        if (isSpokenWordItem(activePlayer?.currentMediaItem)) {
            stopTicker()
            return
        }
        if (tickerStarted) return
        tickerStarted = true
        handler.post(ticker)
    }

    private fun stopTicker() {
        if (!tickerStarted) return
        tickerStarted = false
        handler.removeCallbacks(ticker)
    }

    private fun persistPlaybackCheckpoint() {
        val player = activePlayer ?: return
        if (player.mediaItemCount <= 0 || player.currentMediaItemIndex !in 0 until player.mediaItemCount) {
            checkpointPreferences.edit().remove("queue").apply()
            return
        }
        try {
            val queue = JSONArray()
            for (index in 0 until player.mediaItemCount) {
                val item = player.getMediaItemAt(index)
                val uri = item.localConfiguration?.uri?.toString() ?: continue
                val metadata = item.mediaMetadata
                val row = JSONObject()
                    .put("uri", uri)
                    .put("title", metadata.title?.toString() ?: "")
                    .put("artist", metadata.artist?.toString() ?: "")
                    .put("album", metadata.albumTitle?.toString() ?: "")
                    .put("resumeKey", metadata.extras?.getString("mmsResumeKey") ?: "")
                metadata.artworkUri?.toString()?.let { row.put("artworkUri", it) }
                queue.put(row)
            }
            val snapshot = JSONObject()
                .put("queue", queue)
                .put("index", player.currentMediaItemIndex)
                .put("positionMs", player.currentPosition.coerceAtLeast(0L))
                .put("playWhenReady", player.playWhenReady)
                .put("speed", player.playbackParameters.speed.toDouble())
                .put("resumeKey", player.currentMediaItem?.mediaMetadata?.extras?.getString("mmsResumeKey") ?: "")
            checkpointPreferences.edit().putString("queue", snapshot.toString()).apply()
        } catch (_: Exception) {
            // A checkpoint must never interrupt active playback.
        }
    }

    private fun restorePlaybackCheckpoint(player: ExoPlayer) {
        val raw = checkpointPreferences.getString("queue", null) ?: return
        try {
            val snapshot = JSONObject(raw)
            val rows = snapshot.optJSONArray("queue") ?: return
            if (rows.length() == 0 || rows.length() > 500) return
            val items = ArrayList<MediaItem>(rows.length())
            for (index in 0 until rows.length()) {
                val row = rows.optJSONObject(index) ?: return
                val uri = row.optString("uri")
                if (uri.isBlank()) return
                val metadata = androidx.media3.common.MediaMetadata.Builder()
                    .setTitle(row.optString("title"))
                    .setArtist(row.optString("artist"))
                    .setAlbumTitle(row.optString("album"))
                val artwork = row.optString("artworkUri")
                if (artwork.isNotBlank()) metadata.setArtworkUri(android.net.Uri.parse(artwork))
                val resumeKey = row.optString("resumeKey")
                if (resumeKey.isNotBlank()) {
                    metadata.setExtras(android.os.Bundle().apply {
                        putString("mmsResumeKey", resumeKey)
                    })
                }
                items.add(MediaItem.Builder()
                    .setUri(android.net.Uri.parse(uri))
                    .setMediaMetadata(metadata.build())
                    .build())
            }
            val index = snapshot.optInt("index", 0).coerceIn(0, items.lastIndex)
            val positionMs = snapshot.optLong("positionMs", 0L).coerceAtLeast(0L)
            player.setMediaItems(items, index, positionMs)
            val speed = snapshot.optDouble("speed", 1.0).toFloat().coerceIn(0.5f, 2.0f)
            player.setPlaybackSpeed(speed)
            player.prepare()
            if (snapshot.optBoolean("playWhenReady", false)) player.play() else player.pause()
        } catch (_: Exception) {
            checkpointPreferences.edit().remove("queue").apply()
        }
    }

    private fun installSleepTimerTask(durationMs: Long) {
        sleepTimerDeadlineMs = SystemClock.elapsedRealtime() + durationMs
        val task = Runnable {
            cancelCrossfadeInternal()
            activePlayer?.pause()
            standbyPlayer?.pause()
            sleepTimerTask = null
            sleepTimerDeadlineMs = 0L
            checkpointPreferences.edit().remove("sleep_timer_deadline_epoch_ms").apply()
        }
        sleepTimerTask = task
        handler.postDelayed(task, durationMs)
    }

    private fun restoreSleepTimerInternal() {
        val deadlineEpochMs = checkpointPreferences.getLong("sleep_timer_deadline_epoch_ms", 0L)
        if (deadlineEpochMs <= 0L) return
        val remainingMs = deadlineEpochMs - System.currentTimeMillis()
        val active = activePlayer
        if (active == null || active.mediaItemCount == 0) {
            checkpointPreferences.edit().remove("sleep_timer_deadline_epoch_ms").apply()
            return
        }
        if (remainingMs <= 0L) {
            cancelCrossfadeInternal()
            active.pause()
            standbyPlayer?.pause()
            checkpointPreferences.edit().remove("sleep_timer_deadline_epoch_ms").apply()
            return
        }
        installSleepTimerTask(remainingMs)
    }

    private fun scheduleSleepTimerInternal(minutes: Int): Long? {
        val active = activePlayer
        if (minutes !in 15..120 || active == null || active.mediaItemCount == 0 ||
            active.playbackState == Player.STATE_IDLE || active.playbackState == Player.STATE_ENDED) return null
        cancelSleepTimerInternal()
        val durationMs = minutes * 60_000L
        checkpointPreferences.edit()
            .putLong("sleep_timer_deadline_epoch_ms", System.currentTimeMillis() + durationMs)
            .apply()
        installSleepTimerTask(durationMs)
        return durationMs
    }

    private fun cancelSleepTimerInternal() {
        sleepTimerTask?.let { handler.removeCallbacks(it) }
        sleepTimerTask = null
        sleepTimerDeadlineMs = 0L
        checkpointPreferences.edit().remove("sleep_timer_deadline_epoch_ms").apply()
    }

    private fun sleepTimerRemainingMsInternal(): Long =
        (sleepTimerDeadlineMs - SystemClock.elapsedRealtime()).coerceAtLeast(0L)

    override fun onDestroy() {
        persistPlaybackCheckpoint()
        checkpointStarted = false
        handler.removeCallbacks(checkpointTask)
        stopTicker()
        handler.removeCallbacks(fadeTicker)
        releaseEqualizerInternal()
        releaseEnvironmentInternal()
        mediaSession?.release()
        mediaSession = null
        val active = activePlayer
        val standby = standbyPlayer
        activePlayer = null
        standbyPlayer = null
        runCatching { active?.release() }
        if (standby !== active) runCatching { standby?.release() }
        // Keep the wall-clock deadline in private storage so a recreated
        // MediaSessionService can restore the remaining listening timer.
        sleepTimerTask?.let { handler.removeCallbacks(it) }
        sleepTimerTask = null
        sleepTimerDeadlineMs = 0L
        currentAudioSessionId = 0
        notificationProvider = null
        serviceInstance = null
        super.onDestroy()
    }
}
