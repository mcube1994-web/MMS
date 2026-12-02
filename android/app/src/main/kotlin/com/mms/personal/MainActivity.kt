package com.mms.personal

import android.media.audiofx.Equalizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

class MainActivity : FlutterActivity() {
    private val channelName = "mms/audio_equalizer"
    private var equalizer: Equalizer? = null
    private val uiFrequencies = intArrayOf(31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "attach" -> {
                        val sessionId = call.argument<Int>("audioSessionId") ?: 0
                        equalizer?.release()
                        equalizer = Equalizer(0, sessionId).apply { enabled = false }
                        val eq = equalizer!!
                        val bands = (0 until eq.numberOfBands.toInt()).map { i ->
                            val range = eq.getBandFreqRange(i.toShort())
                            mapOf("center" to eq.getCenterFreq(i.toShort()).toInt(), "low" to range[0].toInt(), "high" to range[1].toInt())
                        }
                        val range = eq.bandLevelRange
                        result.success(mapOf("min" to range[0] / 100.0, "max" to range[1] / 100.0, "bands" to bands))
                    }
                    "setBand" -> {
                        val index = call.argument<Int>("index") ?: 0
                        val gain = call.argument<Double>("gain") ?: 0.0
                        val eq = equalizer ?: throw IllegalStateException("No active audio session")
                        val target = uiFrequencies[index.coerceIn(0, 9)] * 1000
                        var best = 0
                        var distance = Long.MAX_VALUE
                        for (i in 0 until eq.numberOfBands) {
                            val center = eq.getCenterFreq(i.toShort()).toLong()
                            val d = abs(center - target)
                            if (d < distance) { distance = d; best = i }
                        }
                        val range = eq.bandLevelRange
                        val millibels = (gain * 100).toInt().coerceIn(range[0].toInt(), range[1].toInt())
                        eq.setBandLevel(best.toShort(), millibels.toShort())
                        result.success(null)
                    }
                    "setEnabled" -> {
                        equalizer?.enabled = call.argument<Boolean>("enabled") ?: false
                        result.success(null)
                    }
                    "release" -> {
                        equalizer?.release()
                        equalizer = null
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("EQ_ERROR", e.message ?: "Audio equalizer unavailable", null)
            }
        }
    }

    override fun onDestroy() {
        equalizer?.release()
        equalizer = null
        super.onDestroy()
    }
}
