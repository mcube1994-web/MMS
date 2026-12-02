import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ScenicCityLocation {
  const ScenicCityLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final double latitude;
  final double longitude;
}

class ScenicCityLocationStore {
  ScenicCityLocationStore({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  static const _recordKey = 'mms.scenic.location.record.v2';
  // Read/migrate the earlier three-key format without losing an existing choice.
  static const _nameKey = 'mms.scenic.location.name.v1';
  static const _latitudeKey = 'mms.scenic.location.latitude.v1';
  static const _longitudeKey = 'mms.scenic.location.longitude.v1';

  Future<ScenicCityLocation?> read() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_recordKey);
    if (raw != null) {
      try {
        final record = jsonDecode(raw) as Map<String, dynamic>;
        final location = _locationFromValues(
          record['name'],
          record['latitude'],
          record['longitude'],
        );
        if (location != null) return location;
      } catch (_) {
        // A damaged new-format record may still have a valid legacy record.
      }
    }
    final legacy = _locationFromValues(
      preferences.getString(_nameKey),
      preferences.getDouble(_latitudeKey),
      preferences.getDouble(_longitudeKey),
    );
    if (legacy != null) {
      await preferences.setString(_recordKey, jsonEncode({
        'name': legacy.name,
        'latitude': legacy.latitude,
        'longitude': legacy.longitude,
      }));
      await _removeLegacyKeys(preferences);
    }
    return legacy;
  }

  Future<ScenicCityLocation?> searchAndSave(String query) async {
    final normalized = query.trim();
    if (normalized.length < 2) {
      throw ArgumentError('Enter at least two characters for a city name.');
    }
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': normalized,
      'count': '1',
      'language': 'en',
      'format': 'json',
    });
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw StateError('City search is temporarily unavailable.');
    }
    final root = jsonDecode(response.body) as Map<String, dynamic>;
    final results = root['results'] as List<dynamic>?;
    if (results == null || results.isEmpty) return null;
    final result = results.first as Map<String, dynamic>;
    final name = (result['name'] as String?)?.trim();
    final latitude = (result['latitude'] as num?)?.toDouble();
    final longitude = (result['longitude'] as num?)?.toDouble();
    if (name == null || name.isEmpty ||
        latitude == null || longitude == null ||
        !latitude.isFinite || !longitude.isFinite ||
        latitude < -90 || latitude > 90 ||
        longitude < -180 || longitude > 180) {
      throw const FormatException('The city service returned invalid coordinates.');
    }
    final admin = (result['admin1'] as String?)?.trim();
    final country = (result['country'] as String?)?.trim();
    final label = [name, admin, country]
        .where((part) => part != null && part.isNotEmpty)
        .join(', ');
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_recordKey, jsonEncode({
      'name': label,
      'latitude': latitude,
      'longitude': longitude,
    }));
    if (!saved) {
      throw StateError('Could not save the selected city.');
    }
    await _removeLegacyKeys(preferences);
    return ScenicCityLocation(
      name: label,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<ScenicCityLocation> saveCoordinates({
    required String name,
    required double latitude,
    required double longitude,
  }) async {
    final normalizedName = name.trim().isEmpty ? 'Current location' : name.trim();
    if (!latitude.isFinite || !longitude.isFinite ||
        latitude < -90 || latitude > 90 ||
        longitude < -180 || longitude > 180) {
      throw ArgumentError('The location coordinates are invalid.');
    }
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_recordKey, jsonEncode({
      'name': normalizedName,
      'latitude': latitude,
      'longitude': longitude,
    }));
    if (!saved) throw StateError('Could not save the selected location.');
    await _removeLegacyKeys(preferences);
    return ScenicCityLocation(
      name: normalizedName,
      latitude: latitude,
      longitude: longitude,
    );
  }

  ScenicCityLocation? _locationFromValues(
    Object? rawName,
    Object? rawLatitude,
    Object? rawLongitude,
  ) {
    final name = rawName is String ? rawName.trim() : '';
    final latitude = rawLatitude is num ? rawLatitude.toDouble() : null;
    final longitude = rawLongitude is num ? rawLongitude.toDouble() : null;
    if (name.isEmpty ||
        latitude == null || longitude == null ||
        !latitude.isFinite || !longitude.isFinite ||
        latitude < -90 || latitude > 90 ||
        longitude < -180 || longitude > 180) {
      return null;
    }
    return ScenicCityLocation(
      name: name,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<void> _removeLegacyKeys(SharedPreferences preferences) async {
    await preferences.remove(_nameKey);
    await preferences.remove(_latitudeKey);
    await preferences.remove(_longitudeKey);
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_recordKey);
    await _removeLegacyKeys(preferences);
  }
}
