import 'package:flutter_test/flutter_test.dart';
import 'package:mms/background/scenic_scene_selector.dart';

void main() {
  const selector = ScenicSceneSelector();

  group('ScenicSceneSelector day periods', () {
    test('maps all six local-time periods including midnight', () {
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 0)), ScenicDayPeriod.midnight);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 4, 59)), ScenicDayPeriod.midnight);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 7)), ScenicDayPeriod.morning);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 11)), ScenicDayPeriod.noon);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 15)), ScenicDayPeriod.afternoon);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 18)), ScenicDayPeriod.evening);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 22)), ScenicDayPeriod.night);
    });
  });

  group('ScenicSceneSelector weather', () {
    test('combines weather with local time in one scene key', () {
      final scene = selector.select(
        DateTime(2026, 1, 1, 22),
        const ScenicWeatherSnapshot(condition: 'rain'),
      );
      expect(scene.weather, ScenicWeather.rain);
      expect(scene.period, ScenicDayPeriod.night);
      expect(scene.assetKey, 'rain_night');
    });

    test('recognizes severe weather before temperature categories', () {
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Thunderstorm', temperatureC: 39,
        )),
        ScenicWeather.thunderstorm,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Heavy rain', temperatureC: 2,
        )),
        ScenicWeather.heavyRain,
      );
    });

    test('recognizes snow and sleet as a dedicated weather scene', () {
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(condition: 'snow')),
        ScenicWeather.snow,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(condition: 'sleet')),
        ScenicWeather.snow,
      );
    });

    test('uses feels-like temperature for heat and cold scenes', () {
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'clear', temperatureC: 29, feelsLikeC: 37,
        )),
        ScenicWeather.heatwave,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'cloudy', temperatureC: 9, feelsLikeC: 3,
        )),
        ScenicWeather.cold,
      );
    });

    test('falls back safely when weather is unavailable or unknown', () {
      expect(selector.weatherKind(null), ScenicWeather.unknown);
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(condition: 'not reported')),
        ScenicWeather.unknown,
      );
    });
  });
  group('ScenicDailyRotation', () {
    const rotation = ScenicDailyRotation();

    test('keeps the same scene for repeated launches on one local day', () {
      final date = DateTime(2026, 11, 30, 8);
      expect(rotation.indexFor(
        localDate: date,
        sceneCount: 8,
        previousIndex: 5,
        previousSelectionDate: DateTime(2026, 11, 30, 1),
      ), 5);
    });

    test('changes scene on a new day without repeating yesterday', () {
      final today = DateTime(2026, 11, 30);
      final candidate = rotation.indexFor(
        localDate: today,
        sceneCount: 8,
      );
      final next = rotation.indexFor(
        localDate: today.add(const Duration(days: 1)),
        sceneCount: 8,
        previousIndex: candidate,
        previousSelectionDate: today,
      );
      expect(next, isNot(candidate));
      expect(next, inInclusiveRange(0, 7));
    });

    test('handles one scene and rejects an empty catalogue', () {
      expect(rotation.indexFor(
        localDate: DateTime(2026, 11, 30),
        sceneCount: 1,
        previousIndex: 0,
        previousSelectionDate: DateTime(2026, 11, 29),
      ), 0);
      expect(() => rotation.indexFor(
        localDate: DateTime(2026, 11, 30),
        sceneCount: 0,
      ), throwsArgumentError);
    });
  });
}
