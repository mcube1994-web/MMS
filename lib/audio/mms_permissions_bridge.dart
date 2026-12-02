import 'package:flutter/services.dart';

class MmsPermissionsBridge {
  static const MethodChannel _channel = MethodChannel('com.mms/permissions');

  Future<bool> requestMediaAccess() async =>
      await _channel.invokeMethod<bool>('requestMedia') ?? false;

  Future<bool> requestMicrophone() async =>
      await _channel.invokeMethod<bool>('requestMicrophone') ?? false;

  Future<bool> requestNotifications() async =>
      await _channel.invokeMethod<bool>('requestNotifications') ?? false;
}
