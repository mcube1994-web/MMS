import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mms/audio/streaming_aggregator_repository.dart';

void main() {
  group('AggregatedTrack playback eligibility', () {
    test('allows only explicit HTTPS stream URLs', () {
      const playable = AggregatedTrack(
        id: 'a1',
        title: 'Licensed track',
        artist: 'Artist',
        provider: 'Audius',
        streamUrl: 'https://api.audius.co/v1/tracks/a1/stream',
      );
      expect(playable.isPlayable, isTrue);
    });

    test('does not treat metadata-only catalog results as playable', () {
      const metadataOnly = AggregatedTrack(
        id: 'j1',
        title: 'Catalog result',
        artist: 'Artist',
        provider: 'JioSaavn',
        permalink: 'https://www.jiosaavn.com/song/example',
      );
      expect(metadataOnly.isPlayable, isFalse);
    });

    test('rejects arbitrary HTTPS hosts and provider mismatches', () {
      const external = AggregatedTrack(
        id: 'x2',
        title: 'External URL',
        artist: 'Artist',
        provider: 'Audius',
        streamUrl: 'https://example.com/audio.mp3',
      );
      const mismatch = AggregatedTrack(
        id: 'x3',
        title: 'Wrong provider host',
        artist: 'Artist',
        provider: 'Internet Archive',
        streamUrl: 'https://api.audius.co/v1/tracks/x3/stream',
      );
      expect(external.isPlayable, isFalse);
      expect(mismatch.isPlayable, isFalse);
    });

    test('rejects credential-bearing URLs', () {
      const unsafe = AggregatedTrack(
        id: 'x4',
        title: 'Credential URL',
        artist: 'Artist',
        provider: 'Audius',
        streamUrl: 'https://user:pass@api.audius.co/v1/tracks/x4/stream',
      );
      expect(unsafe.isPlayable, isFalse);
    });

    test('rejects non-HTTPS stream URLs', () {
      const insecure = AggregatedTrack(
        id: 'x1',
        title: 'Insecure stream',
        artist: 'Artist',
        provider: 'Test',
        streamUrl: 'http://example.com/audio.mp3',
      );
      expect(insecure.isPlayable, isFalse);
    });
  });


  group('Internet Archive playback rights', () {
    Future<AggregatedTrack> archiveTrack(String license) async {
      final client = MockClient((request) async {
        if (request.url.host == 'archive.org' &&
            request.url.path == '/advancedsearch.php') {
          return http.Response(jsonEncode({
            'response': {'docs': [{
              'identifier': 'archive-sample',
              'title': 'Archive Sample',
              'creator': 'Artist',
              'licenseurl': license,
            }]}
          }), 200);
        }
        if (request.url.host == 'archive.org' &&
            request.url.path == '/metadata/archive-sample') {
          return http.Response(jsonEncode({
            'files': [{'name': 'sample.mp3'}]
          }), 200);
        }
        throw StateError('Unexpected request: ${request.url}');
      });
      final repository = StreamingAggregatorRepository(client: client);
      try {
        final results = await repository.search('sample');
        return results.singleWhere((p) => p.provider == 'Internet Archive')
            .tracks.single;
      } finally {
        repository.dispose();
      }
    }

    test('permits explicit CC BY and CC BY-SA licence URLs', () async {
      expect((await archiveTrack(
        'https://creativecommons.org/licenses/by/4.0/')).isPlayable, isTrue);
      expect((await archiveTrack(
        'https://creativecommons.org/licenses/by-sa/4.0/')).isPlayable, isTrue);
    });

    test('permits public domain and CC0 licence URLs', () async {
      expect((await archiveTrack(
        'https://creativecommons.org/publicdomain/zero/1.0/')).isPlayable, isTrue);
      expect((await archiveTrack(
        'https://creativecommons.org/publicdomain/mark/1.0/')).isPlayable, isTrue);
    });

    test('rejects NC, ND, and generic Creative Commons URLs', () async {
      expect((await archiveTrack(
        'https://creativecommons.org/licenses/by-nc/4.0/')).isPlayable, isFalse);
      expect((await archiveTrack(
        'https://creativecommons.org/licenses/by-nd/4.0/')).isPlayable, isFalse);
      expect((await archiveTrack(
        'https://creativecommons.org/licenses/')).isPlayable, isFalse);
    });
  });

  group('Audius trending discovery', () {
    test('loads live trending tracks and only enables licensed streams', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'api.audius.co');
        expect(request.url.path, '/v1/tracks/trending');
        expect(request.url.queryParameters['app_name'], 'mms');
        expect(request.url.queryParameters['time'], 'week');
        return http.Response(jsonEncode({
          'data': [
            {
              'id': 'trend-licensed',
              'title': 'Licensed Trending Track',
              'user': {'name': 'Independent Artist'},
              'is_streamable': true,
              'license': 'CC BY 4.0',
              'artwork': {'1000x1000': 'https://art.example/cover.jpg'},
              'duration': 192,
            },
            {
              'id': 'trend-restricted',
              'title': 'Restricted Trending Track',
              'user': {'name': 'Another Artist'},
              'is_streamable': true,
              'license': 'All rights reserved',
            },
          ],
        }), 200);
      });
      final repository = StreamingAggregatorRepository(client: client);
      try {
        final result = await repository.discoverTrending();
        expect(result.tracks, hasLength(2));
        expect(result.tracks.first.isPlayable, isTrue);
        expect(result.tracks.first.artworkUrl, 'https://art.example/cover.jpg');
        expect(result.tracks.last.isPlayable, isFalse);
        expect(result.tracks.last.streamUrl, isNull);
      } finally {
        repository.dispose();
      }
    });

    test('returns an empty honest result when trending service is unavailable', () async {
      final client = MockClient((_) async => http.Response('Unavailable', 503));
      final repository = StreamingAggregatorRepository(client: client);
      try {
        final result = await repository.discoverTrending();
        expect(result.tracks, isEmpty);
        expect(result.error, 'Trending catalogue unavailable');
      } finally {
        repository.dispose();
      }
    });
  });

  group('Audius playback rights', () {
    Future<AggregatedTrack> searchWithLicense(String? license) async {
      final client = MockClient((request) async {
        expect(request.url.host, 'discoveryprovider.audius.co');
        return http.Response(jsonEncode({
          'data': [{
            'id': 'track-123',
            'title': 'Sample',
            'user': {'name': 'Artist'},
            'is_streamable': true,
            if (license != null) 'license': license,
          }]
        }), 200);
      });
      final repository = StreamingAggregatorRepository(client: client);
      try {
        final result = await repository.search('sample');
        return result.singleWhere((provider) => provider.provider == 'Audius')
            .tracks.single;
      } finally {
        repository.dispose();
      }
    }

    test('creates stream URL for CC0 tracks', () async {
      final track = await searchWithLicense('CC0 1.0');
      expect(track.isPlayable, isTrue);
      expect(track.streamUrl, contains('/tracks/track-123/stream'));
    });

    test('creates stream URL for CC BY 4.0 tracks', () async {
      final track = await searchWithLicense('CC BY 4.0');
      expect(track.isPlayable, isTrue);
    });

    test('does not enable playback for missing or all-rights-reserved licences', () async {
      expect((await searchWithLicense(null)).isPlayable, isFalse);
      expect((await searchWithLicense('All rights reserved')).isPlayable, isFalse);
    });

    test('does not enable playback for non-commercial or no-derivatives licences', () async {
      expect((await searchWithLicense('CC BY-NC 4.0')).isPlayable, isFalse);
      expect((await searchWithLicense('CC BY-ND 4.0')).isPlayable, isFalse);
    });

    test('does not enable playback when Audius marks a track non-streamable', () async {
      final client = MockClient((_) async => http.Response(jsonEncode({
        'data': [{
          'id': 'track-456',
          'title': 'Not streamable',
          'user': {'name': 'Artist'},
          'is_streamable': false,
          'license': 'CC0 1.0',
        }]
      }), 200));
      final repository = StreamingAggregatorRepository(client: client);
      try {
        final result = await repository.search('sample');
        final track = result.singleWhere((p) => p.provider == 'Audius').tracks.single;
        expect(track.isPlayable, isFalse);
      } finally {
        repository.dispose();
      }
    });
  });
  group('Playable queue selection', () {
    const searchTrack = AggregatedTrack(
      id: 'search-1', title: 'Search result', artist: 'Artist',
      provider: 'Audius',
      streamUrl: 'https://api.audius.co/v1/tracks/search-1/stream',
    );
    const trendingTrack = AggregatedTrack(
      id: 'trend-1', title: 'Trending result', artist: 'Artist',
      provider: 'Audius',
      streamUrl: 'https://api.audius.co/v1/tracks/trend-1/stream',
    );
    const restrictedTrack = AggregatedTrack(
      id: 'locked-1', title: 'Restricted result', artist: 'Artist',
      provider: 'Audius',
    );

    test('selects a trending item from the independent discovery queue', () {
      final selection = selectPlayableQueue(trendingTrack, const [
        trendingTrack, searchTrack, restrictedTrack,
      ]);
      expect(selection, isNotNull);
      expect(selection!.tracks.map((track) => track.id), ['trend-1', 'search-1']);
      expect(selection.startIndex, 0);
    });

    test('keeps restricted tracks out of the queue', () {
      final selection = selectPlayableQueue(searchTrack, const [
        restrictedTrack, searchTrack,
      ]);
      expect(selection, isNotNull);
      expect(selection!.tracks.map((track) => track.id), ['search-1']);
      expect(selection.startIndex, 0);
    });

    test('returns null when selected track is not in the playable candidates', () {
      expect(selectPlayableQueue(restrictedTrack, const [
        searchTrack, restrictedTrack,
      ]), isNull);
    });
  });

}
