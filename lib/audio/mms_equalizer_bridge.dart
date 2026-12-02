import 'package:flutter/services.dart';

class MmsEqualizerBridge {
  static const _channel = MethodChannel('com.mms/equalizer');
  Future<Map<Object?, Object?>> initialize(int id) async => await _channel.invokeMapMethod<Object?, Object?>('initialize', {'audioSessionId': id}) ?? const {};
  Future<void> setBands(List<int> levels) => _channel.invokeMethod<void>('setBands', {'levels': levels});
  Future<void> setEnabled(bool enabled) => _channel.invokeMethod<void>('setEnabled', {'enabled': enabled});
  Future<void> release() => _channel.invokeMethod<void>('release');
}
