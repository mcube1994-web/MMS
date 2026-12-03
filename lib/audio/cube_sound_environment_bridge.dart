import 'package:flutter/services.dart';

class CubeSoundEnvironmentBridge {
  static const _channel = MethodChannel('com.thecube/environment');

  Future<Map<Object?, Object?>> initialize(int audioSessionId) async =>
      await _channel.invokeMapMethod<Object?, Object?>(
        'initialize',
        {'audioSessionId': audioSessionId},
      ) ?? const {};

  Future<Map<Object?, Object?>> applyProfile({
    required int bass,
    required int space,
    required int gainMb,
    required int intensity,
  }) async =>
      await _channel.invokeMapMethod<Object?, Object?>(
        'applyProfile',
        {'bass': bass, 'space': space, 'gainMb': gainMb, 'intensity': intensity},
      ) ?? const {};

  Future<void> release() => _channel.invokeMethod<void>('release');
}
