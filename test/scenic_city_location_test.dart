import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_cube/background/scenic_city_location.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('searches and persists the explicitly selected city', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'geocoding-api.open-meteo.com');
      expect(request.url.queryParameters['name'], 'Kathmandu');
      return http.Response(jsonEncode({
        'results': [{
          'name': 'Kathmandu',
          'admin1': 'Bagmati',
          'country': 'Nepal',
          'latitude': 27.7172,
          'longitude': 85.3240,
        }]
      }), 200);
    });
    final store = ScenicCityLocationStore(client: client);
    final selected = await store.searchAndSave(' Kathmandu ');
    expect(selected?.name, 'Kathmandu, Bagmati, Nepal');
    final restored = await store.read();
    expect(restored?.latitude, 27.7172);
    expect(restored?.longitude, 85.3240);
    client.close();
  });

  test('returns null when no city matches', () async {
    final client = MockClient((_) async => http.Response('{"results":[]}', 200));
    final store = ScenicCityLocationStore(client: client);
    expect(await store.searchAndSave('No Such City'), isNull);
    expect(await store.read(), isNull);
    client.close();
  });

  test('rejects too-short search terms', () {
    final store = ScenicCityLocationStore(
      client: MockClient((_) async => fail('request must not run')),
    );
    expect(store.searchAndSave(' '), throwsArgumentError);
  });

  test('clear removes the selected city', () async {
    final client = MockClient((_) async => http.Response(jsonEncode({
      'results': [{
        'name': 'Kathmandu',
        'latitude': 27.7172,
        'longitude': 85.3240,
      }]
    }), 200));
    final store = ScenicCityLocationStore(client: client);
    await store.searchAndSave('Kathmandu');
    await store.clear();
    expect(await store.read(), isNull);
    client.close();
  });
  test('migrates the previous three-key city record to one saved record', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('cube.scenic.location.name.v1', 'Kathmandu, Nepal');
    await preferences.setDouble('cube.scenic.location.latitude.v1', 27.7172);
    await preferences.setDouble('cube.scenic.location.longitude.v1', 85.3240);

    final store = ScenicCityLocationStore(
      client: MockClient((_) async => fail('migration must not make a request')),
    );
    final restored = await store.read();
    expect(restored?.name, 'Kathmandu, Nepal');
    expect(restored?.latitude, 27.7172);
    expect(preferences.getString('cube.scenic.location.record.v2'), isNotNull);
    expect(preferences.getString('cube.scenic.location.name.v1'), isNull);
    expect(preferences.getDouble('cube.scenic.location.latitude.v1'), isNull);
    expect(preferences.getDouble('cube.scenic.location.longitude.v1'), isNull);
  });

  test('clearing removes both the new record and any legacy keys', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('cube.scenic.location.record.v2',
        '{"name":"Kathmandu","latitude":27.7,"longitude":85.3}');
    await preferences.setString('cube.scenic.location.name.v1', 'Old city');
    final store = ScenicCityLocationStore(
      client: MockClient((_) async => fail('clear must not make a request')),
    );
    await store.clear();
    expect(preferences.getString('cube.scenic.location.record.v2'), isNull);
    expect(preferences.getString('cube.scenic.location.name.v1'), isNull);
    expect(await store.read(), isNull);
  });

}
