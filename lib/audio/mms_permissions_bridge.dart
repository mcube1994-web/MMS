import 'package:flutter/services.dart';

class MmsPermissionResult {
  const MmsPermissionResult({required this.granted, required this.permanentlyDenied});
  final bool granted;
  final bool permanentlyDenied;
}

class MmsPermissionsBridge {
  static const MethodChannel _channel = MethodChannel('com.mms/permissions');

  Future<MmsPermissionResult> _request(String method) async {
    final result = await _channel.invokeMapMethod<Object?, Object?>(method);
    return MmsPermissionResult(
      granted: result?['granted'] as bool? ?? false,
      permanentlyDenied: result?['permanentlyDenied'] as bool? ?? false,
    );
  }

  Future<MmsPermissionResult> requestMediaAccess() => _request('requestMedia');
  Future<MmsPermissionResult> requestVideoAccess() => _request('requestVideo');
  Future<MmsPermissionResult> requestMicrophone() => _request('requestMicrophone');
  Future<MmsPermissionResult> requestNotifications() => _request('requestNotifications');
}
