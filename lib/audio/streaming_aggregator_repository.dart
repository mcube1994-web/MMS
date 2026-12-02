import 'dart:convert';

import 'package:http/http.dart' as http;

/// One normalized result from Mms's multi-provider music discovery layer.
/// A result is playable only when its provider explicitly supplies an
/// authorized stream URL; metadata/search URLs are never treated as audio.
class AggregatedTrack {
  const AggregatedTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.provider,
    this.album = '',
    this.artworkUrl,
    this.streamUrl,
    this.duration,
    this.permalink,
    this.license,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String provider;
  final String? artworkUrl;
  final String? streamUrl;
  final Duration? duration;
  final String? permalink;
  final String? license;

  bool get isPlayable {
    final uri = Uri.tryParse(streamUrl ?? '');
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority ||
        uri.userInfo.isNotEmpty || uri.host.isEmpty) {
      return false;
    }
    // Only provider-specific, reviewed HTTPS stream endpoints may be queued.
    // Search pages, permalinks and arbitrary HTTPS URLs are never playable.
    return switch (provider) {
      'Audius' => uri.host == 'api.audius.co' &&
          uri.path.startsWith('/v1/tracks/') &&
          uri.path.endsWith('/stream'),
      'Internet Archive' => uri.host == 'archive.org' &&
          uri.path.startsWith('/download/') &&
          (uri.path.toLowerCase().endsWith('.mp3') ||
              uri.path.toLowerCase().endsWith('.ogg') ||
              uri.path.toLowerCase().endsWith('.flac') ||
              uri.path.toLowerCase().endsWith('.m4a')),
      _ => false,
    };
  }
}

class ProviderSearchResult {
  const ProviderSearchResult({
    required this.provider,
    required this.tracks,
    this.error,
  });

  final String provider;
  final List<AggregatedTrack> tracks;
  final String? error;
}

/// StreamingAggregatorRepository federates discovery across independent
/// catalogs. Audius and Internet Archive items are playable only when the
/// response provides a valid stream/file and the item's rights metadata permits it.
/// Tracks shorter than 120 seconds, and tracks without a known duration, are excluded.
class StreamingAggregatorRepository {
  StreamingAggregatorRepository({
    http.Client? client,
    this.audiusAppName = 'mms',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String audiusAppName;

  Future<List<ProviderSearchResult>> discover({int limit = 16}) async {
    final safeLimit = limit.clamp(1, 30).toInt();
    final results = await Future.wait([
      _discoverAudius(safeLimit),
      _searchArchive('music', safeLimit),
    ]);
    return results;
  }

  Future<ProviderSearchResult> _discoverAudius(int limit) async {
    try {
      final uri = Uri.https('discoveryprovider.audius.co', '/v1/tracks/trending', {
        'time': 'week',
        'limit': '$limit',
        'app_name': audiusAppName,
      });
      final json = await _getJson(uri);
      final rows = _findList(json, const [['data']]);
      final tracks = rows.map((row) {
        final user = row['user'] is Map ? row['user'] as Map : const {};
        final id = _string(row['id']) ?? '';
        final license = _string(row['license']);
        final allowed = id.isNotEmpty &&
            row['is_streamable'] == true &&
            _audiusLicenseAllowsPlayback(license);
        return AggregatedTrack(
          id: id,
          title: _string(row['title']) ?? 'Unknown track',
          artist: _string(user['name']) ?? 'Independent artist',
          album: '',
          provider: 'Audius',
          artworkUrl: _audiusArtwork(row['artwork']),
          duration: _duration(row['duration']),
          permalink: _string(row['permalink']),
          streamUrl: allowed
              ? Uri.https('api.audius.co', '/v1/tracks/$id/stream',
                  {'app_name': audiusAppName}).toString()
              : null,
          license: license,
        );
      }).where((track) => track.title != 'Unknown track' &&
          _meetsMinimumDuration(track.duration)).toList();
      return ProviderSearchResult(provider: 'Audius', tracks: tracks);
    } catch (error) {
      return ProviderSearchResult(
        provider: 'Audius', tracks: const [], error: '$error');
    }
  }

  /// Search the reviewed independent-artist and open-audio providers.
  /// YouTube Music APK-internal endpoints are intentionally not scraped:
  /// those private endpoints do not provide MMS with an authorized,
  /// stable full-track playback contract.
  Future<List<ProviderSearchResult>> search(
    String query, {
    bool flacOnly = false,
    int limit = 20,
  }) async {
    final term = query.trim();
    if (term.isEmpty) return const [];
    final safeLimit = limit.clamp(1, 30).toInt();
    if (flacOnly) {
      return [await _searchArchive(term, safeLimit, flacOnly: true)];
    }
    return await Future.wait([
      _searchAudius(term, safeLimit),
      _searchArchive(term, safeLimit),
    ]);
  }

  Future<ProviderSearchResult> _searchAudius(String query, int limit) async {
    try {
      final uri = Uri.https('discoveryprovider.audius.co', '/v1/tracks/search', {
        'query': query,
        'limit': '$limit',
        'app_name': audiusAppName,
      });
      final json = await _getJson(uri);
      final rows = _findList(json, const [['data']]);
      final tracks = rows.map((row) {
        final user = row['user'] is Map ? row['user'] as Map : const {};
        final id = _string(row['id']) ?? '';
        return AggregatedTrack(
          id: id,
          title: _string(row['title']) ?? 'Unknown track',
          artist: _string(user['name']) ?? 'Audius artist',
          album: '',
          provider: 'Audius',
          artworkUrl: _audiusArtwork(row['artwork']),
          duration: _duration(row['duration']),
          permalink: _string(row['permalink']),
          // Audius' streamable flag describes technical availability, not
          // reuse rights. Only attach a playback URL for explicit permissive
          // licences; unknown and all-rights-reserved tracks remain discovery
          // results and cannot be queued by the app.
          streamUrl: id.isEmpty ||
                  row['is_streamable'] != true ||
                  !_audiusLicenseAllowsPlayback(_string(row['license']))
              ? null
              : Uri.https('api.audius.co', '/v1/tracks/$id/stream',
                  {'app_name': audiusAppName}).toString(),
          license: _string(row['license']),
        );
      }).where((t) => t.title != 'Unknown track' && _meetsMinimumDuration(t.duration)).toList();
      return ProviderSearchResult(provider: 'Audius', tracks: tracks);
    } catch (error) {
      return ProviderSearchResult(
          provider: 'Audius', tracks: const [], error: '$error');
    }
  }

  Future<ProviderSearchResult> _searchArchive(String query, int limit, {bool flacOnly = false}) async {
    try {
      final uri = Uri.https('archive.org', '/advancedsearch.php', {
        'q': 'mediatype:audio AND title:("${query.replaceAll('"', '')}")',
        'fl[]': 'identifier,title,creator,licenseurl,rights',
        'rows': '$limit',
        'page': '1',
        'output': 'json',
      });
      final json = await _getJson(uri);
      final response = json is Map ? json['response'] : null;
      final rows = response is Map && response['docs'] is List
          ? (response['docs'] as List).whereType<Map>().toList()
          : <Map>[];
      final tracks = <AggregatedTrack>[];
      for (final row in rows) {
        final id = _string(row['identifier']);
        if (id == null) continue;
        final metadata = await _getJson(Uri.https('archive.org', '/metadata/$id'));
        final files = _findList(metadata, const [['files']]);
        final audio = files.where((f) {
          final name = (_string(f['name']) ?? '').toLowerCase();
          return flacOnly ? name.endsWith('.flac') :
              (name.endsWith('.mp3') || name.endsWith('.ogg') ||
               name.endsWith('.flac') || name.endsWith('.m4a'));
        }).toList();
        audio.sort((a, b) {
          final aFlac = (_string(a['name']) ?? '').toLowerCase().endsWith('.flac');
          final bFlac = (_string(b['name']) ?? '').toLowerCase().endsWith('.flac');
          return aFlac == bFlac ? 0 : (aFlac ? -1 : 1);
        });
        if (audio.isEmpty) continue;
        final license = _string(row['licenseurl']) ?? _string(row['rights']);
        // Do not assume an Archive item is public domain just because it is
        // searchable. Require explicit rights/license metadata before playback.
        final allowed = _archiveLicenseAllowsPlayback(license);
        final filename = _string(audio.first['name']);
        final duration = _duration(audio.first['length']);
        if (!_meetsMinimumDuration(duration)) continue;
        tracks.add(AggregatedTrack(
          id: id,
          title: _string(row['title']) ?? id,
          artist: _string(row['creator']) ?? 'Internet Archive',
          provider: 'Internet Archive',
          permalink: 'https://archive.org/details/$id',
          license: license,
          duration: duration,
          streamUrl: allowed && filename != null
              ? 'https://archive.org/download/$id/${Uri.encodeComponent(filename)}'
              : null,
        ));
      }
      return ProviderSearchResult(provider: 'Internet Archive', tracks: tracks);
    } catch (error) {
      return ProviderSearchResult(
          provider: 'Internet Archive', tracks: const [], error: '$error');
    }
  }

  Future<dynamic> _getJson(Uri uri) async {
    final response = await _client.get(uri,
        headers: const {'Accept': 'application/json'}).timeout(
      const Duration(seconds: 12),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return jsonDecode(response.body);
  }

  static List<Map> _findList(dynamic root, List<List<String>> paths) {
    for (final path in paths) {
      dynamic value = root;
      for (final key in path) {
        value = value is Map ? value[key] : null;
      }
      if (value is List) return value.whereType<Map>().toList();
    }
    return const [];
  }

  static String? _string(dynamic value) {
    if (value == null) return null;
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return null;
  }

  static bool _meetsMinimumDuration(Duration? duration) =>
      duration != null && duration.inSeconds >= 120;

  static Duration? _duration(dynamic value) {
    final seconds = num.tryParse(value?.toString() ?? '');
    return seconds == null ? null : Duration(seconds: seconds.round());
  }

  static String? _firstUrl(dynamic value) {
    if (value is List) {
      for (final item in value.reversed) {
        if (item is Map) {
          final url = _string(item['url']) ?? _string(item['link']);
          if (url != null && url.startsWith('https://')) return url;
        }
      }
    }
    if (value is Map) return _string(value['url']) ?? _string(value['link']);
    return _string(value);
  }

  static bool _archiveLicenseAllowsPlayback(String? rawLicense) {
    if (rawLicense == null) return false;
    final license = rawLicense.trim().toLowerCase();
    // Permit only explicit public-domain/CC0 and attribution-based licences.
    // NC and ND variants are intentionally excluded.
    if (license.contains('by-nc') || license.contains('by/ nc') ||
        license.contains('by-nd') || license.contains('by/ nd') ||
        license.contains('noncommercial') || license.contains('non-commercial') ||
        license.contains('no-derivatives')) {
      return false;
    }
    return license.contains('creativecommons.org/publicdomain/zero/') ||
        license.contains('creativecommons.org/publicdomain/mark/') ||
        RegExp(r'creativecommons\.org/licenses/by/(?:3\.0|4\.0)(?:/|$)')
            .hasMatch(license) ||
        RegExp(r'creativecommons\.org/licenses/by-sa/(?:3\.0|4\.0)(?:/|$)')
            .hasMatch(license);
  }

  static bool _audiusLicenseAllowsPlayback(String? rawLicense) {
    if (rawLicense == null) return false;
    final license = rawLicense.trim().toLowerCase().replaceAll('-', ' ');
    if (license.contains('noncommercial') ||
        license.contains('non-commercial') ||
        license.contains('no derivatives') ||
        license.contains('no-derivatives')) {
      return false;
    }
    return license.startsWith('cc0') ||
        RegExp(r'^cc by(?: 3\.0| 4\.0)(?:\b|$)').hasMatch(license);
  }

  static String? _audiusArtwork(dynamic value) {
    if (value is Map) {
      return _string(value['150x150']) ?? _string(value['480x480']) ??
          _string(value['1000x1000']);
    }
    return null;
  }

  void dispose() => _client.close();
}
, caseSensitive: false)
              .hasMatch(uri.path),
      _ => false,
    };
  }
}

class ProviderSearchResult {
  const ProviderSearchResult({
    required this.provider,
    required this.tracks,
    this.error,
  });

  final String provider;
  final List<AggregatedTrack> tracks;
  final String? error;
}

/// StreamingAggregatorRepository federates discovery across independent
/// catalogs. Audius and Internet Archive items are playable only when the
/// response provides a valid stream/file and the item's rights metadata permits it.
/// Tracks shorter than 90 seconds, and tracks without a known duration, are excluded.
class StreamingAggregatorRepository {
  StreamingAggregatorRepository({
    http.Client? client,
    this.audiusAppName = 'mms',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String audiusAppName;

  Future<List<ProviderSearchResult>> discover({int limit = 16}) async {
    final safeLimit = limit.clamp(1, 30).toInt();
    try {
      final uri = Uri.https('discoveryprovider.audius.co', '/v1/tracks/trending', {
        'time': 'week',
        'limit': '$safeLimit',
        'app_name': audiusAppName,
      });
      final json = await _getJson(uri);
      final rows = _findList(json, const [['data']]);
      final tracks = rows.map((row) {
        final user = row['user'] is Map ? row['user'] as Map : const {};
        final id = _string(row['id']) ?? '';
        final license = _string(row['license']);
        final allowed = id.isNotEmpty &&
            row['is_streamable'] == true &&
            _audiusLicenseAllowsPlayback(license);
        return AggregatedTrack(
          id: id,
          title: _string(row['title']) ?? 'Unknown track',
          artist: _string(user['name']) ?? 'Independent artist',
          album: '',
          provider: 'Audius',
          artworkUrl: _audiusArtwork(row['artwork']),
          duration: _duration(row['duration']),
          permalink: _string(row['permalink']),
          streamUrl: allowed
              ? Uri.https('api.audius.co', '/v1/tracks/$id/stream',
                  {'app_name': audiusAppName}).toString()
              : null,
          license: license,
        );
      }).where((track) => track.title != 'Unknown track' && _meetsMinimumDuration(track.duration)).toList();
      return [ProviderSearchResult(provider: 'Audius', tracks: tracks)];
    } catch (_) {
      // Discovery is optional; keep the search experience usable when it is down.
      return const [];
    }
  }

  Future<ProviderSearchResult> _searchAudius(String query, int limit) async {
    try {
      final uri = Uri.https('discoveryprovider.audius.co', '/v1/tracks/search', {
        'query': query,
        'limit': '$limit',
        'app_name': audiusAppName,
      });
      final json = await _getJson(uri);
      final rows = _findList(json, const [['data']]);
      final tracks = rows.map((row) {
        final user = row['user'] is Map ? row['user'] as Map : const {};
        final id = _string(row['id']) ?? '';
        return AggregatedTrack(
          id: id,
          title: _string(row['title']) ?? 'Unknown track',
          artist: _string(user['name']) ?? 'Audius artist',
          album: '',
          provider: 'Audius',
          artworkUrl: _audiusArtwork(row['artwork']),
          duration: _duration(row['duration']),
          permalink: _string(row['permalink']),
          // Audius' streamable flag describes technical availability, not
          // reuse rights. Only attach a playback URL for explicit permissive
          // licences; unknown and all-rights-reserved tracks remain discovery
          // results and cannot be queued by the app.
          streamUrl: id.isEmpty ||
                  row['is_streamable'] != true ||
                  !_audiusLicenseAllowsPlayback(_string(row['license']))
              ? null
              : Uri.https('api.audius.co', '/v1/tracks/$id/stream',
                  {'app_name': audiusAppName}).toString(),
          license: _string(row['license']),
        );
      }).where((t) => t.title != 'Unknown track' && _meetsMinimumDuration(t.duration)).toList();
      return ProviderSearchResult(provider: 'Audius', tracks: tracks);
    } catch (error) {
      return ProviderSearchResult(
          provider: 'Audius', tracks: const [], error: '$error');
    }
  }

  Future<ProviderSearchResult> _searchArchive(String query, int limit, {bool flacOnly = false}) async {
    try {
      final uri = Uri.https('archive.org', '/advancedsearch.php', {
        'q': 'mediatype:audio AND title:("${query.replaceAll('"', '')}")',
        'fl[]': 'identifier,title,creator,licenseurl,rights',
        'rows': '$limit',
        'page': '1',
        'output': 'json',
      });
      final json = await _getJson(uri);
      final response = json is Map ? json['response'] : null;
      final rows = response is Map && response['docs'] is List
          ? (response['docs'] as List).whereType<Map>().toList()
          : <Map>[];
      final tracks = <AggregatedTrack>[];
      for (final row in rows) {
        final id = _string(row['identifier']);
        if (id == null) continue;
        final metadata = await _getJson(Uri.https('archive.org', '/metadata/$id'));
        final files = _findList(metadata, const [['files']]);
        final audio = files.where((f) {
          final name = (_string(f['name']) ?? '').toLowerCase();
          return flacOnly ? name.endsWith('.flac') :
              (name.endsWith('.mp3') || name.endsWith('.ogg') ||
               name.endsWith('.flac') || name.endsWith('.m4a'));
        }).toList();
        audio.sort((a, b) {
          final aFlac = (_string(a['name']) ?? '').toLowerCase().endsWith('.flac');
          final bFlac = (_string(b['name']) ?? '').toLowerCase().endsWith('.flac');
          return aFlac == bFlac ? 0 : (aFlac ? -1 : 1);
        });
        if (audio.isEmpty) continue;
        final license = _string(row['licenseurl']) ?? _string(row['rights']);
        // Do not assume an Archive item is public domain just because it is
        // searchable. Require explicit rights/license metadata before playback.
        final allowed = _archiveLicenseAllowsPlayback(license);
        final filename = _string(audio.first['name']);
        final duration = _duration(audio.first['length']);
        if (!_meetsMinimumDuration(duration)) continue;
        tracks.add(AggregatedTrack(
          id: id,
          title: _string(row['title']) ?? id,
          artist: _string(row['creator']) ?? 'Internet Archive',
          provider: 'Internet Archive',
          permalink: 'https://archive.org/details/$id',
          license: license,
          duration: duration,
          streamUrl: allowed && filename != null
              ? 'https://archive.org/download/$id/${Uri.encodeComponent(filename)}'
              : null,
        ));
      }
      return ProviderSearchResult(provider: 'Internet Archive', tracks: tracks);
    } catch (error) {
      return ProviderSearchResult(
          provider: 'Internet Archive', tracks: const [], error: '$error');
    }
  }

  Future<dynamic> _getJson(Uri uri) async {
    final response = await _client.get(uri,
        headers: const {'Accept': 'application/json'}).timeout(
      const Duration(seconds: 12),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return jsonDecode(response.body);
  }

  static List<Map> _findList(dynamic root, List<List<String>> paths) {
    for (final path in paths) {
      dynamic value = root;
      for (final key in path) {
        value = value is Map ? value[key] : null;
      }
      if (value is List) return value.whereType<Map>().toList();
    }
    return const [];
  }

  static String? _string(dynamic value) {
    if (value == null) return null;
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return null;
  }

  static bool _meetsMinimumDuration(Duration? duration) =>
      duration != null && duration.inSeconds >= 90;

  static Duration? _duration(dynamic value) {
    final seconds = num.tryParse(value?.toString() ?? '');
    return seconds == null ? null : Duration(seconds: seconds.round());
  }

  static String? _firstUrl(dynamic value) {
    if (value is List) {
      for (final item in value.reversed) {
        if (item is Map) {
          final url = _string(item['url']) ?? _string(item['link']);
          if (url != null && url.startsWith('https://')) return url;
        }
      }
    }
    if (value is Map) return _string(value['url']) ?? _string(value['link']);
    return _string(value);
  }

  static bool _archiveLicenseAllowsPlayback(String? rawLicense) {
    if (rawLicense == null) return false;
    final license = rawLicense.trim().toLowerCase();
    // Permit only explicit public-domain/CC0 and attribution-based licences.
    // NC and ND variants are intentionally excluded.
    if (license.contains('by-nc') || license.contains('by/ nc') ||
        license.contains('by-nd') || license.contains('by/ nd') ||
        license.contains('noncommercial') || license.contains('non-commercial') ||
        license.contains('no-derivatives')) {
      return false;
    }
    return license.contains('creativecommons.org/publicdomain/zero/') ||
        license.contains('creativecommons.org/publicdomain/mark/') ||
        RegExp(r'creativecommons\.org/licenses/by/(?:3\.0|4\.0)(?:/|$)')
            .hasMatch(license) ||
        RegExp(r'creativecommons\.org/licenses/by-sa/(?:3\.0|4\.0)(?:/|$)')
            .hasMatch(license);
  }

  static bool _audiusLicenseAllowsPlayback(String? rawLicense) {
    if (rawLicense == null) return false;
    final license = rawLicense.trim().toLowerCase().replaceAll('-', ' ');
    if (license.contains('noncommercial') ||
        license.contains('non-commercial') ||
        license.contains('no derivatives') ||
        license.contains('no-derivatives')) {
      return false;
    }
    return license.startsWith('cc0') ||
        RegExp(r'^cc by(?: 3\.0| 4\.0)(?:\b|$)').hasMatch(license);
  }

  static String? _audiusArtwork(dynamic value) {
    if (value is Map) {
      return _string(value['150x150']) ?? _string(value['480x480']) ??
          _string(value['1000x1000']);
    }
    return null;
  }

  void dispose() => _client.close();
}
