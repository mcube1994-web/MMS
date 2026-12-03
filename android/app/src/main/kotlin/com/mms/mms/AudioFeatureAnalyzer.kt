package com.mms.mms

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sqrt

internal class AudioFeatureAnalyzer {
    private var previousEnergy = 0.0
    private var smoothedBass = 0.0
    private var smoothedMid = 0.0
    private var smoothedTreble = 0.0

    @Synchronized
    fun analyze(samples: FloatArray, sampleRate: Int): Map<String, Double> {
        if (samples.isEmpty() || sampleRate <= 0) {
            return mapOf("bass" to 0.0, "mid" to 0.0, "treble" to 0.0, "energy" to 0.0, "beat" to 0.0)
        }
        val bass = bandEnergy(samples, sampleRate, 40.0, 250.0)
        val mid = bandEnergy(samples, sampleRate, 250.0, 4000.0)
        val treble = bandEnergy(samples, sampleRate, 4000.0, 12000.0)
        val energy = sqrt(samples.sumOf { (it * it).toDouble() } / samples.size).coerceIn(0.0, 1.0)
        val beat = ((energy - previousEnergy) * 5.0).coerceIn(0.0, 1.0)
        previousEnergy = energy * 0.82 + previousEnergy * 0.18
        smoothedBass = smooth(smoothedBass, bass)
        smoothedMid = smooth(smoothedMid, mid)
        smoothedTreble = smooth(smoothedTreble, treble)
        return mapOf("bass" to smoothedBass, "mid" to smoothedMid, "treble" to smoothedTreble, "energy" to energy, "beat" to beat)
    }

    private fun bandEnergy(samples: FloatArray, sampleRate: Int, low: Double, high: Double): Double {
        val count = 6
        var total = 0.0
        for (index in 0 until count) {
            val frequency = low + (high - low) * index / (count - 1)
            val omega = 2.0 * PI * frequency / sampleRate
            val coeff = 2.0 * cos(omega)
            // Goertzel state belongs to one target frequency only. Reset it
            // for every bin; carrying q1/q2 across bins corrupts the spectrum.
            var q1 = 0.0
            var q2 = 0.0
            for (i in samples.indices) {
                val window = 0.5 - 0.5 * cos(2.0 * PI * i / (samples.size - 1).coerceAtLeast(1))
                val q0 = coeff * q1 - q2 + samples[i] * window
                q2 = q1
                q1 = q0
            }
            val power = (q1 * q1 + q2 * q2 - coeff * q1 * q2).coerceAtLeast(0.0)
            total += sqrt(power) / samples.size
        }
        return (total * 2.4).coerceIn(0.0, 1.0)
    }

    private fun smooth(previous: Double, next: Double): Double =
        (previous * 0.68 + next * 0.32).coerceIn(0.0, 1.0)

    @Synchronized
    fun reset() {
        previousEnergy = 0.0
        smoothedBass = 0.0
        smoothedMid = 0.0
        smoothedTreble = 0.0
    }
}

