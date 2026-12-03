import 'package:flutter/services.dart';

class MmsVideoTrack {
  const MmsVideoTrack({
    required this.id,
    required this.uri,
    required this.title,
    required this.durationMs,
    required this.sizeBytes,
    required this.dateModified,
  });

  final String id;
  final String uri;
  final String title;
  final int durationMs;
  final int sizeBytes;
  final int dateModified;

  Duration get duration => Duration(milliseconds: durationMs);

  factory MmsVideoTrack.fromMap(Map<Object?, Object?> row) {
    int number(String key) => (row[key] as num?)?.toInt() ?? 0;
    return MmsVideoTrack(
      id: row['id'] as String? ?? '',
      uri: row['uri'] as String? ?? '',
      title: row['title'] as String? ?? 'Untitled video',
      durationMs: number('durationMs'),
      sizeBytes: number('sizeBytes'),
      dateModified: number('dateModified'),
    );
  }
}

/// Reads only videos exposed by Android MediaStore after runtime permission.
class MmsVideoLibraryBridge {
  static const MethodChannel _channel = MethodChannel('com.mms/library');

  Future<List<MmsVideoTrack>> scanLocalVideos() async {
    final rows = await _channel.invokeListMethod<Object?>('scanLocalVideos') ?? const [];
    return rows.whereType<Map>().map((row) =>
      MmsVideoTrack.fromMap(Map<Object?, Object?>.from(row))).toList();
  }
}
