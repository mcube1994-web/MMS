package com.mms.mms

/**
 * Thread-safe live waveform contract for the compact playback notification.
 * The samples come directly from Android Visualizer's active output waveform.
 */
internal object MmsNotificationWaveContract {
    const val SAMPLE_COUNT = 128
    @Volatile private var waveform = FloatArray(SAMPLE_COUNT)
    @Volatile private var bassLevel = 0f

    @Synchronized
    fun update(features: Map<String, Double>) {
        bassLevel = (features["bass"] ?: 0.0).toFloat().coerceIn(0f, 1f)
    }

    @Synchronized
    fun updateWaveform(samples: ByteArray) {
        if (samples.isEmpty()) {
            waveform = FloatArray(SAMPLE_COUNT)
            return
        }
        waveform = FloatArray(SAMPLE_COUNT) { index ->
            val sourceIndex = (index.toLong() * samples.size / SAMPLE_COUNT).toInt()
                .coerceIn(0, samples.lastIndex)
            ((samples[sourceIndex].toInt() and 0xFF) - 128) / 128f
        }
    }

    fun currentWaveform(): FloatArray = waveform.copyOf()
    fun currentBass(): Float = bassLevel
}
