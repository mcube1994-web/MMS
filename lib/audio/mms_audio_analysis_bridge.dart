import 'package:flutter/services.dart';

class MmsAudioFeatures {
  const MmsAudioFeatures({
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

  factory MmsAudioFeatures.fromMap(Map<Object?, Object?> map) {
    double value(String key) => (map[key] as num?)?.toDouble() ?? 0;
    return MmsAudioFeatures(
      bass: value('bass'),
      mid: value('mid'),
      treble: value('treble'),
      energy: value('energy'),
      beat: value('beat'),
    );
  }
}

/// Platform bridge for PCM frames supplied by MMS's native playback
/// pipeline. This does not capture other apps' audio or open the microphone.
class MmsAudioAnalysisBridge {
  static const MethodChannel _channel =
      MethodChannel('com.mms/audio_features');

  Future<MmsAudioFeatures> analyzePcm(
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
    return MmsAudioFeatures.fromMap(result ?? const <Object?, Object?>{});
  }

  Future<void> reset() => _channel.invokeMethod<void>('reset');
}
