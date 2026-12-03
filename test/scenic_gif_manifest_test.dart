import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_cube/background/scenic_gif_manifest.dart';
import 'package:the_cube/background/scenic_scene_selector.dart';

void main() {
  test('every production manifest asset exists in the repository', () {
    for (final record in scenicGifManifest) {
      expect(File(record.assetPath).existsSync(), isTrue,
          reason: 'Missing scenic GIF: ${record.assetPath}');
    }
  });

  test('production manifest stays empty until real licensed GIFs exist', () {
    expect(scenicGifManifest, isEmpty);
    expect(validateScenicGifManifest(scenicGifManifest), isEmpty);
    expect(scenicGifCatalogFromManifest(scenicGifManifest).isEmpty, isTrue);
  });


  test('catalogue contains only validated manifest paths by exact scene key', () {
    const records = [
      ScenicGifAssetRecord(
        sceneKey: 'clear_morning',
        assetPath: 'assets/scenic/clear_morning.gif',
        sourceUrl: 'https://example.org/clear.gif',
        licenseName: 'CC BY 4.0',
        licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
        attribution: 'Creator A',
      ),
      ScenicGifAssetRecord(
        sceneKey: 'clear_morning',
        assetPath: 'assets/scenic/clear_morning_alt.gif',
        sourceUrl: 'https://example.org/clear-alt.gif',
        licenseName: 'CC BY 4.0',
        licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
        attribution: 'Creator B',
      ),
    ];
    final catalog = scenicGifCatalogFromManifest(records);
    const scene = ScenicScene(
      period: ScenicDayPeriod.morning,
      weather: ScenicWeather.clear,
    );
    expect(catalog.assetsFor(scene), [
      'assets/scenic/clear_morning.gif',
      'assets/scenic/clear_morning_alt.gif',
    ]);
    expect(catalog.assetsFor(const ScenicScene(
      period: ScenicDayPeriod.night,
      weather: ScenicWeather.clear,
    )), isEmpty);
  });

  test('catalogue factory rejects an invalid manifest instead of exposing it', () {
    const invalid = [
      ScenicGifAssetRecord(
        sceneKey: 'clear_morning',
        assetPath: 'assets/scenic/not-a-gif.webp',
        sourceUrl: 'https://example.org/image',
        licenseName: 'CC BY 4.0',
        licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
        attribution: 'Creator',
      ),
    ];
    expect(
      () => scenicGifCatalogFromManifest(invalid),
      throwsArgumentError,
    );
  });


  test('rejects unsupported scene keys and path traversal', () {
    const invalidScene = ScenicGifAssetRecord(
      sceneKey: 'sunny_morning',
      assetPath: 'assets/scenic/safe.gif',
      sourceUrl: 'https://example.org/safe.gif',
      licenseName: 'CC BY 4.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
      attribution: 'Creator',
    );
    const traversal = ScenicGifAssetRecord(
      sceneKey: 'clear_morning',
      assetPath: 'assets/scenic/../private.gif',
      sourceUrl: 'https://example.org/private.gif',
      licenseName: 'CC BY 4.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
      attribution: 'Creator',
    );
    expect(validateScenicGifManifest(const [invalidScene]),
        contains(contains('sceneKey must match')));
    expect(validateScenicGifManifest(const [traversal]),
        contains(contains('safe GIF path')));
  });

  test('accepts a fully attributed GIF under the scenic asset directory', () {
    const record = ScenicGifAssetRecord(
      sceneKey: 'clear_morning',
      assetPath: 'assets/scenic/morning_clear_01.gif',
      sourceUrl: 'https://example.org/original.gif',
      licenseName: 'CC BY 4.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
      attribution: 'Creator Name',
    );
    expect(validateScenicGifManifest(const [record]), isEmpty);
  });

  test('rejects non-GIF or out-of-directory asset paths', () {
    const record = ScenicGifAssetRecord(
      sceneKey: 'clear_morning',
      assetPath: 'assets/cube_player_art.webp',
      sourceUrl: 'https://example.org/image',
      licenseName: 'Example licence',
      licenseUrl: 'https://example.org/license',
      attribution: 'Creator',
    );
    expect(
      validateScenicGifManifest(const [record]),
      contains(contains('assetPath must be a GIF')),
    );
  });

  test('rejects missing attribution, licence and insecure source links', () {
    const record = ScenicGifAssetRecord(
      sceneKey: 'clear_morning',
      assetPath: 'assets/scenic/scene.gif',
      sourceUrl: 'http://example.org/scene.gif',
      licenseName: '',
      licenseUrl: 'http://example.org/license',
      attribution: '',
    );
    final errors = validateScenicGifManifest(const [record]);
    expect(errors, hasLength(4));
    expect(errors.join(' '), contains('sourceUrl must be HTTPS'));
    expect(errors.join(' '), contains('licenseName is required'));
    expect(errors.join(' '), contains('licenseUrl must be HTTPS'));
    expect(errors.join(' '), contains('attribution is required'));
  });

  test('rejects duplicate asset paths', () {
    const first = ScenicGifAssetRecord(
      sceneKey: 'clear_morning',
      assetPath: 'assets/scenic/scene.gif',
      sourceUrl: 'https://example.org/scene.gif',
      licenseName: 'CC BY 4.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
      attribution: 'Creator',
    );
    const second = ScenicGifAssetRecord(
      sceneKey: 'clear_night',
      assetPath: 'assets/scenic/scene.gif',
      sourceUrl: 'https://example.org/scene.gif',
      licenseName: 'CC BY 4.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
      attribution: 'Creator',
    );
    expect(
      validateScenicGifManifest(const [first, second]),
      contains(contains('duplicate assetPath')),
    );
  });

  test('rejects unsupported scene keys and malformed licence URLs', () {
    const record = ScenicGifAssetRecord(
      sceneKey: ' ',
      assetPath: 'assets/scenic/scene.gif',
      sourceUrl: 'not a url',
      licenseName: 'CC BY 4.0',
      licenseUrl: 'https://',
      attribution: 'Creator',
    );
    final errors = validateScenicGifManifest(const [record]);
    expect(errors.join(' '), contains('sceneKey must match a supported weather_period key'));
    expect(errors.join(' '), contains('sourceUrl must be HTTPS'));
    expect(errors.join(' '), contains('licenseUrl must be HTTPS'));
  });
}
