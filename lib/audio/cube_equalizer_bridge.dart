import 'package:flutter/services.dart';

class CubeEqualizerBridge {
  static const _channel = MethodChannel('com.thecube/equalizer');
  Future<Map<Object?, Object?>> initialize(int id) async => await _channel.invokeMapMethod<Object?, Object?>('initialize', {'audioSessionId': id}) ?? const {};
  Future<void> setBands(List<int> levels) => _channel.invokeMethod<void>('setBands', {'levels': levels});
  Future<void> setEnabled(bool enabled) => _channel.invokeMethod<void>('setEnabled', {'enabled': enabled});
  Future<void> release() => _channel.invokeMethod<void>('release');
}
