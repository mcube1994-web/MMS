import 'dart:convert';

import 'package:http/http.dart' as http;

/// One normalized result from MMS's multi-provider music discovery layer.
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
    // The current discovery layer creates playable URLs only for these
    // two explicitly reviewed providers. A permalink or arbitrary HTTPS
    // URL must never become playable merely by being attached to a result.
    return switch (provider) {
      'Audius' => uri.host == 'api.audius.co' &&
          uri.path.startsWith('/v1/tracks/'),
      'Internet Archive' => uri.host == 'archive.org' &&
          uri.path.startsWith('/download/'),
      _ => false,
    };
  }
}

/// A playable queue and the selected track's position within it.
class PlayableQueueSelection {
  const PlayableQueueSelection({required this.tracks, required this.startIndex});

  final List<AggregatedTrack> tracks;
  final int startIndex;
}

/// Builds a queue only from tracks with provider-approved stream URLs.
/// Returns null when [selected] is not playable or is absent from [candidates].
PlayableQueueSelection? selectPlayableQueue(
  AggregatedTrack selected,
  Iterable<AggregatedTrack> candidates,
) {
  final playable = candidates.where((track) => track.isPlayable).toList(growable: false);
  final index = playable.indexWhere((track) =>
      track.provider == selected.provider && track.id == selected.id);
  if (index < 0) return null;
  return PlayableQueueSelection(tracks: playable, startIndex: index);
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
/// catalogs. JioSaavn mirrors are metadata discovery only: they are unofficial
/// endpoints and do not grant rights to redistribute or play protected audio.
/// Audius and Internet Archive items are playable only when the response
/// provides a valid stream/file and the item's rights metadata permits it.
class StreamingAggregatorRepository {
  StreamingAggregatorRepository({
    http.Client? client,
    this.audiusAppName = 'mms',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String audiusAppName;

  static const _saavnMirrors = <String>[
    'https://saavn.dev/api/search/songs',
    'https://saavn.sumit.co/api/search/songs',
    'https://jiosaavn-api-2-harsh-patel.vercel.app/api/search/songs',
    'https://jiosaavn-api-privatecvc2.vercel.app/search/songs',
  ];

  Future<List<ProviderSearchResult>> search(String query,
      {int limit = 20}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final safeLimit = limit.clamp(1, 50).toInt();
    final futures = <Future<ProviderSearchResult>>[
      _searchSaavn(q, safeLimit),
      _searchAudius(q, safeLimit),
      _searchArchive(q, safeLimit),
    ];
    return Future.wait(futures);
  }

  Future<ProviderSearchResult> _searchSaavn(String query, int limit) async {
    Object? lastError;
    for (final base in _saavnMirrors) {
      try {
        final uri = Uri.parse(base).replace(queryParameters: {
          'query': query,
          'limit': '$limit',
          'page': '1',
        });
        final json = await _getJson(uri);
        final rows = _findList(json, const [
          ['data', 'results'], ['results'], ['data', 'songs'], ['songs'],
        ]);
        final tracks = rows.map((row) {
          final image = _firstUrl(row['image']);
          final id = _string(row['id']) ?? _string(row['songId']) ?? '';
          return AggregatedTrack(
            id: id,
            title: _string(row['name']) ?? _string(row['title']) ?? 'Unknown track',
            artist: _string(row['primaryArtists']) ??
                _string(row['subtitle']) ?? _string(row['artist']) ?? 'Unknown artist',
            album: _string(row['album']) ?? '',
            provider: 'JioSaavn',
            artworkUrl: image,
            duration: _duration(row['duration']),
            permalink: _string(row['url']) ?? _string(row['perma_url']),
            // Deliberately no unofficial downloadUrl playback mapping.
            streamUrl: null,
          );
        }).where((t) => t.title != 'Unknown track').toList();
        return ProviderSearchResult(provider: 'JioSaavn', tracks: tracks);
      } catch (error) {
        lastError = error;
      }
    }
    return ProviderSearchResult(
      provider: 'JioSaavn',
      tracks: const [],
      error: 'All JioSaavn search mirrors failed: $lastError',
    );
  }

  /// Loads real trending tracks from Audius for the browse-first landing page.
  /// Trending is discovery metadata only: Play is enabled later only when the
  /// track is streamable and carries a supported permissive license.
  Future<ProviderSearchResult> discoverTrending({int limit = 18}) async {
    final safeLimit = limit.clamp(1, 50).toInt();
    try {
      final uri = Uri.https('api.audius.co', '/v1/tracks/trending', {
        'limit': '$safeLimit',
        'time': 'week',
        'app_name': audiusAppName,
      });
      final json = await _getJson(uri);
      final rows = _findList(json, const [['data']]);
      final tracks = rows
          .map(_audiusTrackFromRow)
          .where((track) => track.title != 'Unknown track')
          .toList(growable: false);
      return ProviderSearchResult(provider: 'Audius', tracks: tracks);
    } catch (_) {
      // Provider diagnostics stay in developer logs; never expose raw errors
      // or endpoints in the listener-facing music catalogue.
      return const ProviderSearchResult(
        provider: 'Audius',
        tracks: <AggregatedTrack>[],
        error: 'Trending catalogue unavailable',
      );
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
      final tracks = rows
          .map(_audiusTrackFromRow)
          .where((track) => track.title != 'Unknown track')
          .toList(growable: false);
      return ProviderSearchResult(provider: 'Audius', tracks: tracks);
    } catch (_) {
      return const ProviderSearchResult(
        provider: 'Audius',
        tracks: <AggregatedTrack>[],
        error: 'Search unavailable',
      );
    }
  }

  AggregatedTrack _audiusTrackFromRow(Map row) {
    final user = row['user'] is Map ? row['user'] as Map : const {};
    final id = _string(row['id']) ?? '';
    final license = _string(row['license']);
    final streamable = row['is_streamable'] == true;
    return AggregatedTrack(
      id: id,
      title: _string(row['title']) ?? 'Unknown track',
      artist: _string(user['name']) ?? 'Audius artist',
      album: '',
      provider: 'Audius',
      artworkUrl: _audiusArtwork(row['artwork']),
      duration: _duration(row['duration']),
      permalink: _string(row['permalink']),
      // A stream URL is created only for streamable tracks with a supported
      // permissive license. Unknown/all-rights-reserved items remain metadata.
      streamUrl: id.isEmpty || !streamable ||
              !_audiusLicenseAllowsPlayback(license)
          ? null
          : Uri.https('api.audius.co', '/v1/tracks/$id/stream',
              {'app_name': audiusAppName}).toString(),
      license: license,
    );
  }

  Future<ProviderSearchResult> _searchArchive(String query, int limit) async {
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
          return name.endsWith('.mp3') || name.endsWith('.ogg') ||
              name.endsWith('.flac') || name.endsWith('.m4a');
        }).toList();
        if (audio.isEmpty) continue;
        final license = _string(row['licenseurl']) ?? _string(row['rights']);
        // Do not assume an Archive item is public domain just because it is
        // searchable. Require explicit rights/license metadata before playback.
        final allowed = _archiveLicenseAllowsPlayback(license);
        final filename = _string(audio.first['name']);
        tracks.add(AggregatedTrack(
          id: id,
          title: _string(row['title']) ?? id,
          artist: _string(row['creator']) ?? 'Internet Archive',
          provider: 'Internet Archive',
          permalink: 'https://archive.org/details/$id',
          license: license,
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
      return _string(value['1000x1000']) ?? _string(value['480x480']) ??
          _string(value['150x150']);
    }
    return null;
  }

  void dispose() => _client.close();
}
