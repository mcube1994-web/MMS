import 'dart:async';

import 'package:flutter/services.dart';

class CubeLibraryBridge {
  static const MethodChannel _channel = MethodChannel('com.thecube/library');
  Future<List<CubeTrack>> scanLocalAudio() async {
    final rows = await _channel.invokeListMethod<Object?>('scanLocalAudio') ?? const [];
    return rows.whereType<Map>().map((row) => CubeTrack(
      uri: row['uri'] as String,
      title: row['title'] as String? ?? 'Unknown track',
      artist: row['artist'] as String? ?? 'Unknown artist',
      album: row['album'] as String? ?? 'Unknown album',
      duration: Duration(milliseconds: (row['durationMs'] as num?)?.toInt() ?? 0),
    )).toList();
  }
}


class CubePlaybackState {
  const CubePlaybackState({
    required this.isPlaying,
    required this.playbackState,
    required this.title,
    required this.position,
    required this.duration,
    required this.currentIndex,
    required this.queueSize,
    required this.bass,
    required this.lowMid,
    required this.mid,
    required this.highMid,
    required this.treble,
    required this.energy,
    required this.beat,
    required this.audioSessionId,
    this.spectrum = const <double>[],
  });

  final bool isPlaying;
  final int playbackState;
  final String title;
  final Duration position;
  final Duration duration;
  final int currentIndex;
  final int queueSize;
  final double bass, lowMid, mid, highMid, treble, energy, beat;
  final int audioSessionId;
  final List<double> spectrum;

  factory CubePlaybackState.fromMap(Map<Object?, Object?> map) {
    int number(String key) => (map[key] as num?)?.toInt() ?? 0;
    return CubePlaybackState(
      isPlaying: map['isPlaying'] as bool? ?? false,
      playbackState: number('playbackState'),
      title: map['title'] as String? ?? '',
      position: Duration(milliseconds: number('positionMs')),
      duration: Duration(milliseconds: number('durationMs')),
      currentIndex: number('currentIndex'),
      queueSize: number('queueSize'),
      bass: (map['bass'] as num?)?.toDouble() ?? 0,
      lowMid: (map['lowMid'] as num?)?.toDouble() ?? 0,
      mid: (map['mid'] as num?)?.toDouble() ?? 0,
      highMid: (map['highMid'] as num?)?.toDouble() ?? 0,
      treble: (map['treble'] as num?)?.toDouble() ?? 0,
      energy: (map['energy'] as num?)?.toDouble() ?? 0,
      beat: (map['beat'] as num?)?.toDouble() ?? 0,
      audioSessionId: number('audioSessionId'),
      spectrum: _readSpectrum(map['spectrum']),
    );
  }

  static List<double> _readSpectrum(Object? raw) {
    if (raw is! List) return List<double>.filled(48, 0.0, growable: false);
    return List<double>.generate(
      48,
      (index) => index < raw.length && raw[index] is num
          ? (raw[index] as num).toDouble().clamp(0.0, 1.0).toDouble()
          : 0.0,
      growable: false,
    );
  }
}

class CubeTrack {
  const CubeTrack({required this.uri, required this.title, this.artist = 'Unknown artist', this.album = 'Unknown album', this.duration = Duration.zero});

  final String uri;
  final String title;
  final String artist;
  final String album;
  final Duration duration;

  Map<String, String> toMap() => <String, String>{
        'uri': uri,
        'title': title,
        'artist': artist,
        'album': album,
      };
}

/// Flutter controls and observes the Android Media3 session.
/// Supply only media URIs the app is authorized to play.
class CubePlaybackBridge {
  static const MethodChannel _channel = MethodChannel('com.thecube/playback');
  static const EventChannel _events =
      EventChannel('com.thecube/playback_events');

  Stream<CubePlaybackState> get playbackState => _events
      .receiveBroadcastStream()
      .map((event) => CubePlaybackState.fromMap(
            Map<Object?, Object?>.from(event as Map),
          ));

  Future<void> play(
    String uri, {
    String title = 'MMS',
    String artist = 'Unknown artist',
    String album = 'Unknown album',
  }) =>
      _channel.invokeMethod<void>('play', <String, Object>{
        'uri': uri,
        'title': title,
        'artist': artist,
        'album': album,
      });

  Future<void> setQueue(List<CubeTrack> tracks, {int startIndex = 0}) =>
      _channel.invokeMethod<void>('queue', <String, Object>{
        'tracks': tracks.map((track) => track.toMap()).toList(),
        'startIndex': startIndex,
      });

  Future<void> pause() => _channel.invokeMethod<void>('pause');
  Future<void> resume() => _channel.invokeMethod<void>('resume');
  Future<void> next() => _channel.invokeMethod<void>('next');
  Future<void> previous() => _channel.invokeMethod<void>('previous');
  Future<void> seekTo(Duration position) =>
      _channel.invokeMethod<void>('seekTo', <String, int>{
        'positionMs': position.inMilliseconds,
      });

  Future<void> stop() => _channel.invokeMethod<void>('stop');
}
