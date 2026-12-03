import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

class MmsLibraryBridge {
  static const MethodChannel _channel = MethodChannel('com.mms/library');
  Future<Uint8List?> loadArtwork(String uri) =>
      _channel.invokeMethod<Uint8List>('getArtworkBytes', {'uri': uri});

  Future<List<MmsTrack>> scanLocalAudio() async {
    final rows = await _channel.invokeListMethod<Object?>('scanLocalAudio') ?? const [];
    return rows.whereType<Map>().map((row) => MmsTrack(
      uri: row['uri'] as String,
      title: row['title'] as String? ?? 'Unknown track',
      artist: row['artist'] as String? ?? 'Unknown artist',
      album: row['album'] as String? ?? 'Unknown album',
      artworkUri: row['artworkUri'] as String?,
      duration: Duration(milliseconds: (row['durationMs'] as num?)?.toInt() ?? 0),
    )).toList();
  }
}


class MmsPlaybackState {
  const MmsPlaybackState({
    required this.isPlaying,
    required this.playbackState,
    required this.title,
    required this.artist,
    this.artworkUri,
    this.resumeKey = '',
    required this.position,
    required this.duration,
    required this.currentIndex,
    required this.queueSize,
    required this.bass,
    required this.mid,
    required this.treble,
    required this.energy,
    required this.audioSessionId,
    required this.shuffleEnabled,
    required this.repeatMode,
  });

  final bool isPlaying;
  final int playbackState;
  final String title;
  final String artist;
  final String? artworkUri;
  final String resumeKey;
  final Duration position;
  final Duration duration;
  final int currentIndex;
  final int queueSize;
  final double bass, mid, treble, energy;
  final int audioSessionId;
  final bool shuffleEnabled;
  /// Media3 repeat mode: 0 off, 1 one, 2 all.
  final int repeatMode;

  factory MmsPlaybackState.fromMap(Map<Object?, Object?> map) {
    int number(String key) => (map[key] as num?)?.toInt() ?? 0;
    return MmsPlaybackState(
      isPlaying: map['isPlaying'] as bool? ?? false,
      playbackState: number('playbackState'),
      title: map['title'] as String? ?? '',
      artist: map['artist'] as String? ?? '',
      artworkUri: map['artworkUri'] as String?,
      resumeKey: map['resumeKey'] as String? ?? '',
      position: Duration(milliseconds: number('positionMs')),
      duration: Duration(milliseconds: number('durationMs')),
      currentIndex: number('currentIndex'),
      queueSize: number('queueSize'),
      bass: (map['bass'] as num?)?.toDouble() ?? 0,
      mid: (map['mid'] as num?)?.toDouble() ?? 0,
      treble: (map['treble'] as num?)?.toDouble() ?? 0,
      energy: (map['energy'] as num?)?.toDouble() ?? 0,
      audioSessionId: number('audioSessionId'),
      shuffleEnabled: map['shuffleEnabled'] as bool? ?? false,
      repeatMode: number('repeatMode'),
    );
  }
}

class MmsTrack {
  const MmsTrack({required this.uri, required this.title, this.artist = 'Unknown artist', this.album = 'Unknown album', this.duration = Duration.zero, this.artworkUri, this.resumeKey});

  final String uri;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final String? artworkUri;
  final String? resumeKey;

  Map<String, String> toMap() => <String, String>{
        'uri': uri,
        'title': title,
        'artist': artist,
        'album': album,
        if (artworkUri != null && artworkUri!.isNotEmpty) 'artworkUri': artworkUri!,
        if (resumeKey != null && resumeKey!.isNotEmpty) 'resumeKey': resumeKey!,
      };
}

/// Flutter controls and observes the Android Media3 session.
/// Supply only media URIs the app is authorized to play.
class MmsPlaybackBridge {
  static const MethodChannel _channel = MethodChannel('com.mms/playback');
  static const EventChannel _events =
      EventChannel('com.mms/playback_events');

  Stream<MmsPlaybackState> get playbackState => _events
      .receiveBroadcastStream()
      .map((event) => MmsPlaybackState.fromMap(
            Map<Object?, Object?>.from(event as Map),
          ));

  Future<void> play(
    String uri, {
    String title = 'MMS',
    String artist = 'Unknown artist',
    String album = 'Unknown album',
    String? artworkUri,
  }) =>
      _channel.invokeMethod<void>('play', <String, Object>{
        'uri': uri,
        'title': title,
        'artist': artist,
        'album': album,
        if (artworkUri != null && artworkUri.isNotEmpty) 'artworkUri': artworkUri,
      });

  Future<void> setQueue(
    List<MmsTrack> tracks, {
    int startIndex = 0,
    Duration startPosition = Duration.zero,
  }) {
    if (startPosition.isNegative) {
      throw ArgumentError.value(startPosition, 'startPosition', 'Queue start position cannot be negative.');
    }
    return _channel.invokeMethod<void>('queue', <String, Object>{
      'tracks': tracks.map((track) => track.toMap()).toList(),
      'startIndex': startIndex,
      'startPositionMs': startPosition.inMilliseconds,
    });
  }

  Future<void> pause() => _channel.invokeMethod<void>('pause');
  Future<void> resume() => _channel.invokeMethod<void>('resume');
  Future<void> next() => _channel.invokeMethod<void>('next');
  Future<void> previous() => _channel.invokeMethod<void>('previous');
  Future<void> seekTo(Duration position) =>
      _channel.invokeMethod<void>('seekTo', <String, int>{
        'positionMs': position.inMilliseconds,
      });

  Future<void> stop() => _channel.invokeMethod<void>('stop');
  Future<void> setShuffleEnabled(bool enabled) =>
      _channel.invokeMethod<void>('setShuffleEnabled', {'enabled': enabled});
  Future<void> setRepeatMode(int mode) =>
      _channel.invokeMethod<void>('setRepeatMode', {'mode': mode});
  Future<void> setVolume(double volume) =>
      _channel.invokeMethod<void>('setVolume', <String, double>{
        'volume': volume.clamp(0.0, 1.0).toDouble(),
      });
  Future<void> setCrossfadeDuration(Duration duration) =>
      _channel.invokeMethod<void>('setCrossfadeDuration', <String, int>{
        'durationMs': duration.inMilliseconds.clamp(0, 12000).toInt(),
      });
  Future<Duration> getCrossfadeDuration() async {
    final milliseconds = await _channel.invokeMethod<num>('getCrossfadeDuration');
    return Duration(milliseconds: milliseconds?.toInt() ?? 5000);
  }
  Future<Duration> setSleepTimer(Duration duration) async {
    if (duration < const Duration(minutes: 15) ||
        duration > const Duration(minutes: 120)) {
      throw ArgumentError.value(
        duration,
        'duration',
        'Sleep timer must be between 15 and 120 minutes.',
      );
    }
    final minutes = duration.inMinutes;
    final remaining = await _channel.invokeMethod<num>(
      'setSleepTimer', <String, int>{'minutes': minutes},
    );
    return Duration(milliseconds: remaining?.toInt() ?? minutes * 60000);
  }

  Future<void> cancelSleepTimer() =>
      _channel.invokeMethod<void>('cancelSleepTimer');

  Future<Duration?> getSleepTimerRemaining() async {
    final remaining = await _channel.invokeMethod<num>('getSleepTimerRemaining');
    final milliseconds = remaining?.toInt() ?? 0;
    return milliseconds > 0 ? Duration(milliseconds: milliseconds) : null;
  }

  Future<void> setSpeed(double speed) =>
      _channel.invokeMethod<void>('setSpeed', <String, double>{
        'speed': speed.clamp(0.5, 2.0).toDouble(),
      });
}
