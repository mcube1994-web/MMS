import 'package:flutter_test/flutter_test.dart';
import 'package:mms/audio/cube_playback_bridge.dart';

void main() {
  test('playback state reads and clamps the 48-bin FFT spectrum', () {
    final state = CubePlaybackState.fromMap(<Object?, Object?>{
      'isPlaying': true,
      'playbackState': 3,
      'title': 'Test',
      'positionMs': 0,
      'durationMs': 1000,
      'currentIndex': 0,
      'queueSize': 1,
      'bass': 0.2,
      'lowMid': 0.3,
      'mid': 0.4,
      'highMid': 0.5,
      'treble': 0.6,
      'energy': 0.4,
      'beat': 0.7,
      'audioSessionId': 1,
      'spectrum': <double>[0.2, 1.2, -0.2],
    });

    expect(state.spectrum, hasLength(48));
    expect(state.spectrum[0], 0.2);
    expect(state.spectrum[1], 1.0);
    expect(state.spectrum[2], 0.0);
    expect(state.spectrum[3], 0.0);
  });

  test('missing spectrum safely falls back to silence', () {
    final state = CubePlaybackState.fromMap(<Object?, Object?>{});
    expect(state.spectrum, hasLength(48));
    expect(state.spectrum.every((value) => value == 0), isTrue);
  });
}
