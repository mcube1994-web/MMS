import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_cube/background/scenic_weather_provider.dart';
import 'package:the_cube/background/scenic_scene_selector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ScenicWeatherProvider', () {
    late SharedPreferences preferences;
    final now = DateTime(2026, 11, 30, 12);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    test('maps Open-Meteo thunderstorm and persists a two-hour cache', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'api.open-meteo.com');
        expect(request.url.queryParameters['timezone'], 'auto');
        return http.Response(jsonEncode({
          'current': {
            'weather_code': 95,
            'temperature_2m': 28.0,
            'apparent_temperature': 32.0,
            'precipitation': 3.2,
          }
        }), 200);
      });
      final provider = ScenicWeatherProvider(
        preferences: preferences,
        client: client,
        clock: () => now,
      );

      final result = await provider.refresh(latitude: 27.5, longitude: 88.2);
      expect(result!.snapshot.isThunderstorm, isTrue);
      expect(result.snapshot.feelsLikeC, 32);
      expect(provider.readFreshCache()!.snapshot.condition, 'thunderstorm');
      provider.dispose();
      client.close();
    });

    test('uses a fresh cached snapshot when network fails', () async {
      final cacheClient = MockClient((_) async => http.Response(jsonEncode({
        'current': {
          'weather_code': 61,
          'temperature_2m': 20,
          'apparent_temperature': 21,
          'precipitation': 1.0,
        }
      }), 200));
      final first = ScenicWeatherProvider(
        preferences: preferences,
        client: cacheClient,
        clock: () => now,
      );
      await first.refresh(latitude: 27.5, longitude: 88.2);
      cacheClient.close();

      final failingClient = MockClient((_) async => http.Response('', 503));
      final second = ScenicWeatherProvider(
        preferences: preferences,
        client: failingClient,
        clock: () => now.add(const Duration(minutes: 30)),
      );
      final cached = await second.refresh(latitude: 27.5, longitude: 88.2);
      expect(cached!.snapshot.condition, 'rain');
      expect(cached.fetchedAt, now);
      failingClient.close();
    });


    test('does not reuse cached weather from a different selected location', () async {
      final firstClient = MockClient((_) async => http.Response(jsonEncode({
        'current': {
          'weather_code': 0,
          'temperature_2m': 25,
          'apparent_temperature': 26,
          'precipitation': 0,
        }
      }), 200));
      final first = ScenicWeatherProvider(
        preferences: preferences,
        client: firstClient,
        clock: () => now,
      );
      await first.refresh(latitude: 27.5, longitude: 88.2);

      final failingClient = MockClient((_) async => http.Response('', 503));
      final second = ScenicWeatherProvider(
        preferences: preferences,
        client: failingClient,
        clock: () => now.add(const Duration(minutes: 20)),
      );
      final wrongLocation = await second.refresh(
        latitude: 26.5,
        longitude: 87.2,
      );
      expect(wrongLocation, isNull,
          reason: 'network fallback must never leak weather from another city');
      final sameLocation = await second.refresh(
        latitude: 27.5,
        longitude: 88.2,
      );
      expect(sameLocation?.snapshot.condition, 'clear');

      first.dispose();
      second.dispose();
      firstClient.close();
      failingClient.close();
    });

    test('rejects invalid coordinates before making a request', () async {
      final provider = ScenicWeatherProvider(
        preferences: preferences,
        client: MockClient((_) async => fail('must not request')),
        clock: () => now,
      );
      expect(
        provider.refresh(latitude: 999, longitude: 0),
        throwsArgumentError,
      );
    });

    test('expires cached weather after two hours', () async {
      final client = MockClient((_) async => http.Response(jsonEncode({
        'current': {
          'weather_code': 0,
          'temperature_2m': 25,
          'apparent_temperature': 26,
          'precipitation': 0,
        }
      }), 200));
      final provider = ScenicWeatherProvider(
        preferences: preferences,
        client: client,
        clock: () => now,
      );
      await provider.refresh(latitude: 27.5, longitude: 88.2);
      final later = ScenicWeatherProvider(
        preferences: preferences,
        client: MockClient((_) async => http.Response('', 503)),
        clock: () => now.add(const Duration(hours: 3)),
      );
      expect(later.readFreshCache(), isNull);
      client.close();
      later.dispose();
      provider.dispose();
    });
    test('maps every Open-Meteo snowfall code to a snow scene', () async {
      const snowfallCodes = [71, 73, 75, 77, 85, 86];
      for (final code in snowfallCodes) {
        final client = MockClient((_) async => http.Response(jsonEncode({
          'current': {
            'weather_code': code,
            'temperature_2m': -2.0,
            'apparent_temperature': -5.0,
            'precipitation': 0.4,
          }
        }), 200));
        final provider = ScenicWeatherProvider(
          preferences: preferences,
          client: client,
          clock: () => now,
        );
        final result = await provider.refresh(latitude: 27.5, longitude: 88.2);
        expect(result?.snapshot.condition, 'snow', reason: 'WMO code $code');
        expect(
          const ScenicSceneSelector().weatherKind(result?.snapshot),
          ScenicWeather.snow,
          reason: 'WMO code $code must select the snow background family',
        );
        provider.dispose();
        client.close();
      }
    });

    test('keeps unrecognized WMO codes in the safe unknown category', () async {
      final client = MockClient((_) async => http.Response(jsonEncode({
        'current': {
          'weather_code': 999,
          'temperature_2m': 18.0,
          'apparent_temperature': 18.0,
          'precipitation': 0,
        }
      }), 200));
      final provider = ScenicWeatherProvider(
        preferences: preferences,
        client: client,
        clock: () => now,
      );
      final result = await provider.refresh(latitude: 27.5, longitude: 88.2);
      expect(result?.snapshot.condition, 'unknown');
      expect(
        const ScenicSceneSelector().weatherKind(result?.snapshot),
        ScenicWeather.unknown,
      );
      provider.dispose();
      client.close();
    });

  });
}
