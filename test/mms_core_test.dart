import 'package:flutter_test/flutter_test.dart';
import 'package:mms/audio/streaming_aggregator_repository.dart';
import 'package:mms/background/scenic_gif_manifest.dart';
import 'package:mms/background/scenic_scene_selector.dart';

void main() {
  group('ScenicSceneSelector', () {
    const selector = ScenicSceneSelector();

    test('maps all six local-time periods', () {
      expect(selector.dayPeriod(DateTime(2026, 12, 3, 2)), ScenicDayPeriod.midnight);
      expect(selector.dayPeriod(DateTime(2026, 12, 3, 7)), ScenicDayPeriod.morning);
      expect(selector.dayPeriod(DateTime(2026, 12, 3, 12)), ScenicDayPeriod.noon);
      expect(selector.dayPeriod(DateTime(2026, 12, 3, 15)), ScenicDayPeriod.afternoon);
      expect(selector.dayPeriod(DateTime(2026, 12, 3, 18)), ScenicDayPeriod.evening);
      expect(selector.dayPeriod(DateTime(2026, 12, 3, 22)), ScenicDayPeriod.night);
    });

    test('prioritizes severe weather over temperature', () {
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'light rain',
          temperatureC: 38,
          precipitationMm: 9,
        )),
        ScenicWeather.heavyRain,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'clear',
          temperatureC: 39,
        )),
        ScenicWeather.heatwave,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'misty',
          temperatureC: 3,
        )),
        ScenicWeather.fog,
      );
    });

    test('uses neutral unknown weather when no snapshot exists', () {
      expect(selector.select(DateTime(2026, 12, 3, 12), null).weather,
          ScenicWeather.unknown);
    });
  });

  group('Scenic GIF licence manifest', () {
    test('rejects unsafe paths and incomplete attribution', () {
      const record = ScenicGifAssetRecord(
        sceneKey: 'rain_evening',
        assetPath: 'assets/scenic/../unlicensed.gif',
        sourceUrl: 'http://example.com/image.gif',
        licenseName: '',
        licenseUrl: 'https://example.com/license',
        attribution: '',
      );
      final errors = validateScenicGifManifest([record]);
      expect(errors, isNotEmpty);
      expect(errors.join(' '), contains('assetPath'));
      expect(errors.join(' '), contains('sourceUrl'));
      expect(errors.join(' '), contains('licenseName'));
      expect(errors.join(' '), contains('attribution'));
    });
  });

  group('AggregatedTrack playback safety', () {
    test('does not treat a search page as a playable stream', () {
      const track = AggregatedTrack(
        id: 'x',
        title: 'Example',
        artist: 'Artist',
        provider: 'Audius',
        streamUrl: 'https://audius.co/artist/track',
      );
      expect(track.isPlayable, isFalse);
    });

    test('accepts only provider-shaped HTTPS stream endpoints', () {
      const track = AggregatedTrack(
        id: '123',
        title: 'Example',
        artist: 'Artist',
        provider: 'Audius',
        streamUrl: 'https://api.audius.co/v1/tracks/123/stream',
      );
      expect(track.isPlayable, isTrue);
    });

    test('rejects credentials embedded in stream URLs', () {
      const track = AggregatedTrack(
        id: '123',
        title: 'Example',
        artist: 'Artist',
        provider: 'Audius',
        streamUrl: 'https://user:pass@api.audius.co/v1/tracks/123/stream',
      );
      expect(track.isPlayable, isFalse);
    });
  });
}
