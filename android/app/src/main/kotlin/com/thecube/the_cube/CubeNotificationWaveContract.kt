package com.thecube.the_cube

import android.os.SystemClock

/**
 * Shared, bounded audio waveform snapshot for the playback notification.
 * Samples come only from Android's Visualizer attached to MMS playback.
 * When no fresh signal is available, the waveform settles to silence.
 */
internal object CubeNotificationWaveContract {
    const val BAND_COUNT = 96

    @Volatile private var waveform = FloatArray(BAND_COUNT)
    @Volatile private var lastUpdateMs = 0L
    @Volatile private var energy = 0f
    @Volatile private var bass = 0f
    @Volatile var onWaveChanged: (() -> Unit)? = null

    fun updateWaveform(samples: ByteArray, features: Map<String, Double>) {
        if (samples.isEmpty()) return
        val now = SystemClock.elapsedRealtime()
        if (now - lastUpdateMs < 180L) return

        val next = FloatArray(BAND_COUNT) { index ->
            val sourceIndex = (index.toLong() * (samples.size - 1).coerceAtLeast(0) /
                (BAND_COUNT - 1)).toInt()
            (((samples[sourceIndex].toInt() and 0xFF) - 128) / 128f).coerceIn(-1f, 1f)
        }
        waveform = next
        energy = (features["energy"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        bass = (features["bass"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        lastUpdateMs = now
        onWaveChanged?.invoke()
    }

    fun currentBands(): FloatArray = waveform.copyOf()
    fun currentEnergy(): Float = energy
    fun currentBass(): Float = bass

    fun reset() {
        waveform = FloatArray(BAND_COUNT)
        energy = 0f
        bass = 0f
        lastUpdateMs = 0L
        onWaveChanged?.invoke()
    }
}
