import 'dart:async';

import 'package:flutter/services.dart';

/// Describes the physical Android output route selected by the audio system.
/// The channel count is based on capabilities reported by Android; when the
/// built-in speaker capability is unknown, MMS safely falls back to mono.
class MmsAudioOutput {
  const MmsAudioOutput({
    required this.kind,
    required this.label,
    required this.isStereo,
    required this.channels,
    this.deviceId,
  });

  final String kind;
  final String label;
  final bool isStereo;
  final int channels;
  final int? deviceId;

  factory MmsAudioOutput.fromMap(Map<Object?, Object?> map) {
    return MmsAudioOutput(
      kind: map['kind'] as String? ?? 'unknown',
      label: map['label'] as String? ?? 'Audio output',
      isStereo: map['stereo'] as bool? ?? false,
      channels: (map['channels'] as num?)?.toInt() ?? 1,
      deviceId: (map['deviceId'] as num?)?.toInt(),
    );
  }

  String get channelMode => isStereo ? 'STEREO' : 'MONO';
}

class MmsAudioOutputBridge {
  static const MethodChannel _method = MethodChannel('com.mms/audio_output');
  static const EventChannel _events =
      EventChannel('com.mms/audio_output_events');

  Future<MmsAudioOutput> getCurrentOutput() async {
    final value = await _method.invokeMapMethod<Object?, Object?>('getStatus');
    return MmsAudioOutput.fromMap(value ?? const <Object?, Object?>{});
  }

  Stream<MmsAudioOutput> get outputChanges => _events
      .receiveBroadcastStream()
      .where((event) => event is Map)
      .map((event) => MmsAudioOutput.fromMap(
            Map<Object?, Object?>.from(event as Map),
          ));
}
