package com.mms.mms

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.sin

class AudioFeatureAnalyzerTest {
    private fun tone(frequencyHz: Double, sampleRate: Int = 44100): FloatArray {
        val count = 4096
        return FloatArray(count) { index ->
            (0.8 * sin(2.0 * PI * frequencyHz * index / sampleRate)).toFloat()
        }
    }

    @Test
    fun bassTonePrimarilyRaisesBassFeature() {
        val result = AudioFeatureAnalyzer().analyze(tone(124.0), 44100)
        assertTrue(result.getValue("bass") > result.getValue("mid") * 1.5)
        assertTrue(result.getValue("bass") > result.getValue("treble") * 1.5)
    }

    @Test
    fun midTonePrimarilyRaisesMidFeature() {
        val result = AudioFeatureAnalyzer().analyze(tone(1000.0), 44100)
        assertTrue(result.getValue("mid") > result.getValue("bass") * 1.5)
        assertTrue(result.getValue("mid") > result.getValue("treble") * 1.5)
    }

    @Test
    fun trebleTonePrimarilyRaisesTrebleFeature() {
        val result = AudioFeatureAnalyzer().analyze(tone(8800.0), 44100)
        assertTrue(result.getValue("treble") > result.getValue("bass") * 1.5)
        assertTrue(result.getValue("treble") > result.getValue("mid") * 1.5)
    }

    @Test
    fun silenceAndResetSettleAllFeaturesToZero() {
        val analyzer = AudioFeatureAnalyzer()
        analyzer.analyze(tone(124.0), 44100)
        analyzer.reset()
        val silence = analyzer.analyze(FloatArray(4096), 44100)
        assertEquals(0.0, silence.getValue("bass"), 1e-9)
        assertEquals(0.0, silence.getValue("mid"), 1e-9)
        assertEquals(0.0, silence.getValue("treble"), 1e-9)
        assertEquals(0.0, silence.getValue("energy"), 1e-9)
    }

    @Test
    fun invalidInputsReturnSafeSilence() {
        val analyzer = AudioFeatureAnalyzer()
        val empty = analyzer.analyze(floatArrayOf(), 44100)
        val invalidRate = analyzer.analyze(tone(1000.0), 0)
        for (result in listOf(empty, invalidRate)) {
            assertEquals(0.0, result.getValue("bass"), 1e-9)
            assertEquals(0.0, result.getValue("mid"), 1e-9)
            assertEquals(0.0, result.getValue("treble"), 1e-9)
        }
    }
}
