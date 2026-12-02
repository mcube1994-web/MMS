package com.mms.personal

import android.media.audiofx.Equalizer
import android.media.audiofx.Visualizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

class MainActivity : FlutterActivity() {
    private val eqChannel = "mms/audio_equalizer"
    private val visualizerControl = "mms/audio_visualizer/control"
    private val visualizerEvents = "mms/audio_visualizer/events"
    private var equalizer: Equalizer? = null
    private var visualizer: Visualizer? = null
    private var visualizerSink: EventChannel.EventSink? = null
    private val uiFrequencies = intArrayOf(31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, eqChannel).setMethodCallHandler { call, result ->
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
                        for (i in 0 until eq.numberOfBands.toInt()) {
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
                    "release" -> { equalizer?.release(); equalizer = null; result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("EQ_ERROR", e.message ?: "Audio equalizer unavailable", null)
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, visualizerEvents)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { visualizerSink = events }
                override fun onCancel(arguments: Any?) { visualizerSink = null; releaseVisualizer() }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, visualizerControl)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "attach" -> {
                        val sessionId = call.argument<Int>("audioSessionId") ?: 0
                        try {
                            releaseVisualizer()
                            val capture = Visualizer(sessionId)
                            capture.captureSize = Visualizer.getCaptureSizeRange()[1]
                            capture.setDataCaptureListener(object : Visualizer.OnDataCaptureListener {
                                override fun onWaveFormDataCapture(v: Visualizer?, waveform: ByteArray?, rate: Int) = Unit
                                override fun onFftDataCapture(v: Visualizer?, fft: ByteArray?, rate: Int) {
                                    if (fft != null) visualizerSink?.success(fft)
                                }
                            }, Visualizer.getMaxCaptureRate(), false, true)
                            capture.enabled = true
                            visualizer = capture
                            result.success(true)
                        } catch (_: Exception) {
                            releaseVisualizer()
                            result.success(false)
                        }
                    }
                    "detach" -> { releaseVisualizer(); result.success(null) }
                    else -> result.notImplemented()
                }
            }
    }

    private fun releaseVisualizer() {
        try { visualizer?.enabled = false } catch (_: Exception) { }
        try { visualizer?.release() } catch (_: Exception) { }
        visualizer = null
    }

    override fun onDestroy() {
        releaseVisualizer()
        equalizer?.release()
        equalizer = null
        super.onDestroy()
    }
}
