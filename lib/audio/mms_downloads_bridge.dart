import 'package:flutter/services.dart';

class MmsOfflineDownload {
  const MmsOfflineDownload({
    required this.id,
    required this.title,
    required this.artist,
    required this.provider,
    required this.license,
    required this.status,
    required this.uri,
    required this.bytesTotal,
    required this.bytesDownloaded,
  });

  final int id;
  final String title, artist, provider, license, status, uri;
  final int bytesTotal, bytesDownloaded;

  double get progress => bytesTotal > 0
      ? (bytesDownloaded / bytesTotal).clamp(0.0, 1.0).toDouble()
      : 0.0;

  bool get isReady => status == 'completed' && uri.startsWith('file://');

  factory MmsOfflineDownload.fromMap(Map<Object?, Object?> row) {
    int number(String key) => (row[key] as num?)?.toInt() ?? 0;
    String string(String key) => row[key]?.toString() ?? '';
    return MmsOfflineDownload(
      id: number('id'),
      title: string('title'),
      artist: string('artist'),
      provider: string('provider'),
      license: string('license'),
      status: string('status'),
      uri: string('uri'),
      bytesTotal: number('bytesTotal'),
      bytesDownloaded: number('bytesDownloaded'),
    );
  }
}

class MmsDownloadsBridge {
  static const MethodChannel _channel = MethodChannel('com.mms/downloads');

  Future<int> download({
    required String uri,
    required String title,
    required String artist,
    required String provider,
    required String license,
  }) async => (await _channel.invokeMethod<num>('download', {
        'uri': uri,
        'title': title,
        'artist': artist,
        'provider': provider,
        'license': license,
      }))?.toInt() ?? 0;

  Future<List<MmsOfflineDownload>> list() async {
    final rows = await _channel.invokeListMethod<Object?>('list') ?? const [];
    return rows.whereType<Map>()
        .map((row) => MmsOfflineDownload.fromMap(Map<Object?, Object?>.from(row)))
        .toList();
  }

  Future<void> remove(int id) =>
      _channel.invokeMethod<void>('remove', {'id': id});
}
