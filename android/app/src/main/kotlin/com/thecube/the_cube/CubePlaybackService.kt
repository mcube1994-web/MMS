package com.thecube.the_cube

import android.media.audiofx.Visualizer
import android.os.Handler
import android.os.Looper
import androidx.media3.common.AudioAttributes
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService
import kotlin.math.sqrt

/**
 * Owns playback and its notification visualizer together. The Visualizer is
 * attached to ExoPlayer's audio session, not to the Flutter Activity, so it
 * can keep feeding the media notification while MMS UI is backgrounded.
 */
class CubePlaybackService : MediaSessionService() {
    companion object { @Volatile var currentAudioSessionId: Int = 0 }

    private var mediaSession: MediaSession? = null
    private var notificationProvider: CubeMediaNotificationProvider? = null
    private var outputVisualizer: Visualizer? = null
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
        startNotificationVisualizer(player.audioSessionId)
    }

    private fun startNotificationVisualizer(sessionId: Int) {
        if (sessionId <= 0) return
        try {
            val visualizer = Visualizer(sessionId)
            visualizer.captureSize = Visualizer.getCaptureSizeRange()[1]
            visualizer.setDataCaptureListener(object : Visualizer.OnDataCaptureListener {
                override fun onWaveFormDataCapture(
                    effect: Visualizer,
                    waveform: ByteArray,
                    samplingRate: Int
                ) {
                    if (waveform.isEmpty()) return
                    var squareSum = 0.0
                    var bassSum = 0.0
                    val count = waveform.size
                    for (i in waveform.indices) {
                        val sample = ((waveform[i].toInt() and 0xFF) - 128) / 128.0
                        squareSum += sample * sample
                        if (i < count / 4) bassSum += kotlin.math.abs(sample)
                    }
                    val energy = sqrt(squareSum / count).coerceIn(0.0, 1.0)
                    val bass = (bassSum / (count / 4).coerceAtLeast(1)).coerceIn(0.0, 1.0)
                    CubeNotificationWaveContract.updateWaveform(
                        waveform,
                        mapOf("energy" to energy, "bass" to bass)
                    )
                }

                override fun onFftDataCapture(
                    effect: Visualizer,
                    fft: ByteArray,
                    samplingRate: Int
                ) {
                    if (fft.isEmpty()) return
                    CubeNotificationWaveContract.updateSpectrum(
                        fft,
                        mapOf(
                            "energy" to liveEnergy(waveform = fft),
                            "bass" to liveBass(waveform = fft)
                        )
                    )
                }
            }, (Visualizer.getMaxCaptureRate() / 4).coerceAtLeast(1), false, true)
            visualizer.enabled = true
            outputVisualizer = visualizer
        } catch (_: SecurityException) {
            // Notification still works; waveform is unavailable without audio capture permission.
            CubeNotificationWaveContract.reset()
        } catch (_: RuntimeException) {
            CubeNotificationWaveContract.reset()
        }
    }

    private fun liveEnergy(waveform: ByteArray): Double {
        var sum = 0.0
        val bins = waveform.size / 2
        for (bin in 1 until bins) {
            val re = waveform[2 * bin].toInt()
            val im = waveform[2 * bin + 1].toInt()
            sum += re * re + im * im
        }
        return (kotlin.math.sqrt(sum / bins.coerceAtLeast(1)) / 128.0).coerceIn(0.0, 1.0)
    }

    private fun liveBass(waveform: ByteArray): Double {
        val bins = waveform.size / 2
        val end = (bins / 8).coerceAtLeast(2)
        var sum = 0.0
        for (bin in 1 until end) {
            val re = waveform[2 * bin].toInt()
            val im = waveform[2 * bin + 1].toInt()
            sum += kotlin.math.sqrt((re * re + im * im).toDouble())
        }
        return (sum / (end - 1).coerceAtLeast(1) / 128.0).coerceIn(0.0, 1.0)
    }

    private fun stopNotificationVisualizer() {
        try { outputVisualizer?.enabled = false } catch (_: Exception) {}
        try { outputVisualizer?.release() } catch (_: Exception) {}
        outputVisualizer = null
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? =
        mediaSession

    override fun onDestroy() {
        stopNotificationVisualizer()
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
