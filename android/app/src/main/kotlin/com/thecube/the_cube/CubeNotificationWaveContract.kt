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

    fun updateSpectrum(fft: ByteArray, features: Map<String, Double>) {
        if (fft.size < 8) return
        val now = SystemClock.elapsedRealtime()
        if (now - lastUpdateMs < 120L) return
        val bins = fft.size / 2
        val next = FloatArray(BAND_COUNT)
        for (band in 0 until BAND_COUNT) {
            val low = (2.0 * Math.pow((bins - 2).toDouble(), band.toDouble() / BAND_COUNT)).toInt().coerceIn(1, bins - 1)
            val high = (2.0 * Math.pow((bins - 2).toDouble(), (band + 1).toDouble() / BAND_COUNT)).toInt().coerceIn(low + 1, bins)
            var peak = 0.0
            for (bin in low until high) {
                val real = fft[2 * bin].toInt()
                val imaginary = fft[2 * bin + 1].toInt()
                val magnitude = kotlin.math.sqrt((real * real + imaginary * imaginary).toDouble())
                if (magnitude > peak) peak = magnitude
            }
            val target = (kotlin.math.ln(1.0 + peak) / kotlin.math.ln(181.0)).toFloat().coerceIn(0f, 1f)
            val previous = waveform[band]
            // Fast attack, slower release keeps the notification spectrum fluid
            // without leaving stale peaks on screen after the music quiets down.
            next[band] = if (target > previous) {
                previous * .32f + target * .68f
            } else {
                previous * .84f + target * .16f
            }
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
