import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'scenic_scene_selector.dart';

class ScenicWeatherCacheEntry {
  const ScenicWeatherCacheEntry({
    required this.snapshot,
    required this.fetchedAt,
  });

  final ScenicWeatherSnapshot snapshot;
  final DateTime fetchedAt;
}

/// Open-Meteo current-weather adapter. Coordinates must be supplied by the
/// caller only after the user has granted/selected a location source.
class ScenicWeatherProvider {
  ScenicWeatherProvider({
    required SharedPreferences preferences,
    http.Client? client,
    this.cacheTtl = const Duration(hours: 2),
    DateTime Function()? clock,
  })  : _preferences = preferences,
        _client = client ?? http.Client(),
        _ownsClient = client == null,
        _clock = clock ?? DateTime.now;

  static const _cacheKey = 'cube.scenic.weather.cache.v1';
  final SharedPreferences _preferences;
  final http.Client _client;
  final bool _ownsClient;
  final Duration cacheTtl;
  final DateTime Function() _clock;

  ScenicWeatherCacheEntry? readFreshCache({double? latitude, double? longitude}) {
    final raw = _preferences.getString(_cacheKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (latitude != null || longitude != null) {
        if (latitude == null || longitude == null) return null;
        final cachedLatitude = (map['latitude'] as num?)?.toDouble();
        final cachedLongitude = (map['longitude'] as num?)?.toDouble();
        if (cachedLatitude == null || cachedLongitude == null ||
            (cachedLatitude - latitude).abs() > 0.000001 ||
            (cachedLongitude - longitude).abs() > 0.000001) {
          return null;
        }
      }
      final fetchedAt = DateTime.fromMillisecondsSinceEpoch(
        (map['fetchedAt'] as num).toInt(),
      );
      final age = _clock().difference(fetchedAt);
      if (age.isNegative || age > cacheTtl) return null;
      final temperature = (map['temperatureC'] as num?)?.toDouble();
      final feelsLike = (map['feelsLikeC'] as num?)?.toDouble();
      final precipitation = (map['precipitationMm'] as num?)?.toDouble() ?? 0;
      final code = (map['weatherCode'] as num?)?.toInt() ?? -1;
      return ScenicWeatherCacheEntry(
        snapshot: _snapshotFromCode(
          code,
          temperature,
          feelsLike,
          precipitation,
        ),
        fetchedAt: fetchedAt,
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns cached weather on network failure; never requests location itself.
  Future<ScenicWeatherCacheEntry?> refresh({
    required double latitude,
    required double longitude,
  }) async {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Invalid weather coordinates');
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,apparent_temperature,precipitation,weather_code',
      'timezone': 'auto',
    });

    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        return readFreshCache(latitude: latitude, longitude: longitude);
      }
      final root = jsonDecode(response.body) as Map<String, dynamic>;
      final current = root['current'] as Map<String, dynamic>;
      final fetchedAt = _clock();
      final entry = ScenicWeatherCacheEntry(
        snapshot: _snapshotFromCode(
          (current['weather_code'] as num).toInt(),
          (current['temperature_2m'] as num?)?.toDouble(),
          (current['apparent_temperature'] as num?)?.toDouble(),
          (current['precipitation'] as num?)?.toDouble() ?? 0,
        ),
        fetchedAt: fetchedAt,
      );
      await _preferences.setString(_cacheKey, jsonEncode({
        'fetchedAt': fetchedAt.millisecondsSinceEpoch,
        'latitude': latitude,
        'longitude': longitude,
        'weatherCode': (current['weather_code'] as num).toInt(),
        'temperatureC': current['temperature_2m'],
        'feelsLikeC': current['apparent_temperature'],
        'precipitationMm': current['precipitation'] ?? 0,
      }));
      return entry;
    } catch (_) {
      return readFreshCache(latitude: latitude, longitude: longitude);
    }
  }

  ScenicWeatherSnapshot _snapshotFromCode(
    int code,
    double? temperature,
    double? feelsLike,
    double precipitation,
  ) {
    final condition = switch (code) {
      0 => 'clear',
      1 || 2 => 'partly cloudy',
      3 => 'overcast',
      45 || 48 => 'fog',
      51 || 53 || 55 || 56 || 57 => 'drizzle',
      61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => 'rain',
      71 || 73 || 75 || 77 || 85 || 86 => 'snow',
      95 || 96 || 99 => 'thunderstorm',
      _ => 'unknown',
    };
    return ScenicWeatherSnapshot(
      condition: condition,
      temperatureC: temperature,
      feelsLikeC: feelsLike,
      precipitationMm: precipitation,
      isThunderstorm: code == 95 || code == 96 || code == 99,
      isFog: code == 45 || code == 48,
    );
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
