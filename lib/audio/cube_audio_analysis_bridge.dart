import 'package:flutter/services.dart';

class CubeAudioFeatures {
  const CubeAudioFeatures({
    required this.bass,
    required this.mid,
    required this.treble,
    required this.energy,
    required this.beat,
  });

  final double bass;
  final double mid;
  final double treble;
  final double energy;
  final double beat;

  factory CubeAudioFeatures.fromMap(Map<Object?, Object?> map) {
    double value(String key) => (map[key] as num?)?.toDouble() ?? 0;
    return CubeAudioFeatures(
      bass: value('bass'),
      mid: value('mid'),
      treble: value('treble'),
      energy: value('energy'),
      beat: value('beat'),
    );
  }
}

/// Platform bridge for PCM frames supplied by The Cube's native playback
/// pipeline. This does not capture other apps' audio or open the microphone.
class CubeAudioAnalysisBridge {
  static const MethodChannel _channel =
      MethodChannel('com.thecube/audio_features');

  Future<CubeAudioFeatures> analyzePcm(
    List<double> samples, {
    int sampleRate = 44100,
  }) async {
    final result = await _channel.invokeMapMethod<Object?, Object?>(
      'analyzePcm',
      <String, Object>{
        'samples': samples,
        'sampleRate': sampleRate,
      },
    );
    return CubeAudioFeatures.fromMap(result ?? const <Object?, Object?>{});
  }

  Future<void> reset() => _channel.invokeMethod<void>('reset');
}
