package com.mms.mms

import kotlin.math.exp

/**
 * Thread-safe bridge between the live audio analyser and the lock-screen
 * media artwork renderer. Values are normalized and contain no track data.
 */
internal object MmsNotificationWaveContract {
    const val BAND_COUNT = 32
    @Volatile private var bands = FloatArray(BAND_COUNT)

    @Synchronized
    fun update(features: Map<String, Double>) {
        val bass = (features["bass"] ?: 0.0).coerceIn(0.0, 1.0)
        val mid = (features["mid"] ?: 0.0).coerceIn(0.0, 1.0)
        val treble = (features["treble"] ?: 0.0).coerceIn(0.0, 1.0)
        val energy = (features["energy"] ?: 0.0).coerceIn(0.0, 1.0)
        bands = FloatArray(BAND_COUNT) { index ->
            val x = index.toDouble() / (BAND_COUNT - 1)
            val low = bass * exp(-((x - .12) / .18) * ((x - .12) / .18))
            val body = mid * exp(-((x - .50) / .22) * ((x - .50) / .22))
            val high = treble * exp(-((x - .86) / .16) * ((x - .86) / .16))
            (maxOf(low, body, high) * (.35 + energy * .65)).toFloat().coerceIn(0f, 1f)
        }
    }

    fun currentBands(): FloatArray = bands.copyOf()
}
