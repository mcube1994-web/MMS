import 'package:flutter_test/flutter_test.dart';
import 'package:the_cube/background/scenic_gif_catalog.dart';
import 'package:the_cube/background/scenic_scene_selector.dart';

void main() {
  group('ScenicGifCatalog', () {
    test('does not advertise files that have not been bundled', () {
      const catalog = ScenicGifCatalog();
      final scene = ScenicScene(
        period: ScenicDayPeriod.night,
        weather: ScenicWeather.rain,
      );
      expect(catalog.assetFor(scene), isNull);
      expect(catalog.isEmpty, isTrue);
    });

    test('resolves only an explicitly registered scene asset', () {
      const catalog = ScenicGifCatalog(
        assets: {'rain_night': 'assets/scenic_gifs/rain_night.gif'},
      );
      final scene = ScenicScene(
        period: ScenicDayPeriod.night,
        weather: ScenicWeather.rain,
      );
      expect(catalog.assetFor(scene),
          'assets/scenic_gifs/rain_night.gif');
      expect(catalog.assetFor(const ScenicScene(
        period: ScenicDayPeriod.morning,
        weather: ScenicWeather.clear,
      )), isNull);
    });

    test('exposes only registered variants and selects a bounded daily index', () {
      const catalog = ScenicGifCatalog(
        variants: {
          'clear_morning': [
            'assets/scenic_gifs/clear_morning_a.gif',
            'assets/scenic_gifs/clear_morning_b.gif',
          ],
        },
      );
      const scene = ScenicScene(
        period: ScenicDayPeriod.morning,
        weather: ScenicWeather.clear,
      );
      expect(catalog.assetsFor(scene), hasLength(2));
      expect(catalog.assetFor(scene, variantIndex: 1),
          'assets/scenic_gifs/clear_morning_b.gif');
      expect(catalog.assetFor(scene, variantIndex: 99),
          'assets/scenic_gifs/clear_morning_b.gif');
    });
  });
}
