import 'package:flutter_test/flutter_test.dart';
import 'package:mms/background/scenic_scene_selector.dart';

void main() {
  const selector = ScenicSceneSelector();

  group('ScenicSceneSelector day periods', () {
    test('selects local daypart boundaries', () {
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 3)), ScenicDayPeriod.midnight);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 4)), ScenicDayPeriod.morning);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 10)), ScenicDayPeriod.noon);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 14)), ScenicDayPeriod.afternoon);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 17)), ScenicDayPeriod.evening);
      expect(selector.dayPeriod(DateTime(2026, 1, 1, 20)), ScenicDayPeriod.night);
    });
  });

  group('ScenicSceneSelector weather classification', () {
    test('recognizes rain intensity and thunderstorms', () {
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(condition: 'Light rain')),
        ScenicWeather.rain,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Rain',
          precipitationMm: 8,
        )),
        ScenicWeather.heavyRain,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Cloudy',
          isThunderstorm: true,
        )),
        ScenicWeather.thunderstorm,
      );
    });

    test('recognizes heatwave, cold, fog and snow', () {
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Clear',
          feelsLikeC: 36,
        )),
        ScenicWeather.heatwave,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Clear',
          temperatureC: 4,
        )),
        ScenicWeather.cold,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Mist',
        )),
        ScenicWeather.fog,
      );
      expect(
        selector.weatherKind(const ScenicWeatherSnapshot(
          condition: 'Snow',
        )),
        ScenicWeather.snow,
      );
    });

    test('combines local daypart and weather into a scene key', () {
      final scene = selector.select(
        DateTime(2026, 1, 1, 19),
        const ScenicWeatherSnapshot(condition: 'Heavy rain'),
      );
      expect(scene.period, ScenicDayPeriod.evening);
      expect(scene.weather, ScenicWeather.heavyRain);
      expect(scene.assetKey, 'heavyRain_evening');
    });
  });
}
