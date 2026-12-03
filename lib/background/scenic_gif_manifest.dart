import 'scenic_gif_catalog.dart';
import 'scenic_scene_selector.dart';

/// Auditable collection of real animated GIF backgrounds.
/// Wikimedia Commons file pages are retained as source/attribution records.
/// The renderer streams the GIF itself; painter ambience remains the offline fallback.
class ScenicGifAssetRecord {
  const ScenicGifAssetRecord({
    required this.sceneKey,
    required this.assetPath,
    required this.sourceUrl,
    required this.licenseName,
    required this.licenseUrl,
    required this.attribution,
  });

  final String sceneKey;
  /// HTTPS animated-GIF URL (or a bundled assets/scenic/*.gif path).
  final String assetPath;
  final String sourceUrl;
  final String licenseName;
  final String licenseUrl;
  final String attribution;
}

const List<ScenicGifAssetRecord> scenicGifManifest = <ScenicGifAssetRecord>[
  ScenicGifAssetRecord(sceneKey: 'clear_morning', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Sunrise-ANIMATION.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Sunrise-ANIMATION.gif', licenseName: 'CC BY-SA 4.0', licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/', attribution: 'Noukayami — Sunrise animation'),
  ScenicGifAssetRecord(sceneKey: 'clear_noon', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Sun_anim.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Sun_anim.gif', licenseName: 'Public domain (NASA World Wind)', licenseUrl: 'https://commons.wikimedia.org/wiki/Template:PD-USGov', attribution: 'NASA — Sun atmospheric animation'),
  ScenicGifAssetRecord(sceneKey: 'clear_evening', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/20200526_191824-ANIMATION.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:20200526_191824-ANIMATION.gif', licenseName: 'CC BY-SA 4.0', licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/', attribution: 'NowVKnow — Soothing sunset'),
  ScenicGifAssetRecord(sceneKey: 'cloudy_morning', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Clouds.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Clouds.gif', licenseName: 'CC BY-SA 3.0', licenseUrl: 'https://creativecommons.org/licenses/by-sa/3.0/', attribution: 'Assianir — Clouds time-lapse'),
  ScenicGifAssetRecord(sceneKey: 'cloudy_night', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Nuages.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Nuages.gif', licenseName: 'CC BY-SA 3.0 / GFDL', licenseUrl: 'https://creativecommons.org/licenses/by-sa/3.0/', attribution: 'KoS — Clouds animation'),
  ScenicGifAssetRecord(sceneKey: 'rain_morning', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Rainy_Cloud_1.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Rainy_Cloud_1.gif', licenseName: 'CC BY-SA 4.0', licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/', attribution: 'Jwale2 — Rainy cloud'),
  ScenicGifAssetRecord(sceneKey: 'heavyRain_afternoon', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Rain_2.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Rain_2.gif', licenseName: 'CC0 1.0', licenseUrl: 'https://creativecommons.org/publicdomain/zero/1.0/', attribution: 'Shisma — Rain on leaves'),
  ScenicGifAssetRecord(sceneKey: 'thunderstorm_evening', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Lightning_animation.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Lightning_animation.gif', licenseName: 'Public domain', licenseUrl: 'https://commons.wikimedia.org/wiki/File:Lightning_animation.gif', attribution: 'DocWoelle — Lightning in Duisburg'),
  ScenicGifAssetRecord(sceneKey: 'thunderstorm_night', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Lightning.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Lightning.gif', licenseName: 'CC BY-SA 3.0', licenseUrl: 'https://creativecommons.org/licenses/by-sa/3.0/', attribution: 'Alaa Najjar — Lightning sequence'),
  ScenicGifAssetRecord(sceneKey: 'snow_morning', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Winter_snow_animation.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Winter_snow_animation.gif', licenseName: 'CC0 1.0', licenseUrl: 'https://creativecommons.org/publicdomain/zero/1.0/', attribution: 'Oxana59 — Winter snow animation'),
  ScenicGifAssetRecord(sceneKey: 'cold_night', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Aurora_Australis.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Aurora_Australis.gif', licenseName: 'Public domain (NASA)', licenseUrl: 'https://commons.wikimedia.org/wiki/Template:PD-USGov', attribution: 'NASA — Aurora Australis'),
  ScenicGifAssetRecord(sceneKey: 'fog_morning', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Animated_GIF_Morning_fog_in_NYC_%2811977028403%29.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Animated_GIF_Morning_fog_in_NYC_(11977028403).gif', licenseName: 'CC BY 2.0', licenseUrl: 'https://creativecommons.org/licenses/by/2.0/', attribution: 'Adnan Islam — Morning fog in NYC'),
  ScenicGifAssetRecord(sceneKey: 'heatwave_noon', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Fire-animation.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Fire-animation.gif', licenseName: 'Public domain', licenseUrl: 'https://commons.wikimedia.org/wiki/File:Fire-animation.gif', attribution: 'Nevit — Animated fire'),
  ScenicGifAssetRecord(sceneKey: 'unknown_midnight', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Mobile_night_mode.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Mobile_night_mode.gif', licenseName: 'CC BY-SA 4.0', licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/', attribution: 'Subhashish Panigrahi — Moon and stars animation'),
  ScenicGifAssetRecord(sceneKey: 'unknown_evening', assetPath: 'https://commons.wikimedia.org/wiki/Special:FilePath/Falenawodzieanim.gif', sourceUrl: 'https://commons.wikimedia.org/wiki/File:Falenawodzieanim.gif', licenseName: 'CC BY-SA 4.0 / GFDL', licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/', attribution: 'Elapros — Water waves animation'),
];

List<String> validateScenicGifManifest(List<ScenicGifAssetRecord> records) {
  final errors = <String>[];
  final paths = <String>{};
  final validSceneKeys = <String>{
    for (final weather in ScenicWeather.values)
      for (final period in ScenicDayPeriod.values) '${weather.name}_${period.name}',
  };
  for (var i = 0; i < records.length; i++) {
    final record = records[i];
    final prefix = 'record[$i]';
    if (!validSceneKeys.contains(record.sceneKey)) errors.add('$prefix: unsupported sceneKey');
    final uri = Uri.tryParse(record.assetPath);
    final isRemoteGif = uri != null && uri.scheme == 'https' &&
        uri.host.isNotEmpty && record.assetPath.toLowerCase().contains('.gif');
    final segments = record.assetPath.split('/');
    final isSafeAsset = record.assetPath.startsWith('assets/scenic/') &&
        record.assetPath.toLowerCase().endsWith('.gif') &&
        !record.assetPath.contains(String.fromCharCode(92)) &&
        segments.every((s) => s.isNotEmpty && s != '.' && s != '..');
    if (!isRemoteGif && !isSafeAsset) errors.add('$prefix: expected HTTPS GIF URL or safe bundled GIF path');
    if (!paths.add(record.assetPath)) errors.add('$prefix: duplicate GIF source');
    if (!_isHttps(record.sourceUrl)) errors.add('$prefix: sourceUrl must be HTTPS');
    if (record.licenseName.trim().isEmpty) errors.add('$prefix: licenseName is required');
    if (!_isHttps(record.licenseUrl)) errors.add('$prefix: licenseUrl must be HTTPS');
    if (record.attribution.trim().isEmpty) errors.add('$prefix: attribution is required');
  }
  return List<String>.unmodifiable(errors);
}

bool _isHttps(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

ScenicGifCatalog scenicGifCatalogFromManifest(List<ScenicGifAssetRecord> records) {
  final errors = validateScenicGifManifest(records);
  if (errors.isNotEmpty) throw ArgumentError('Invalid scenic GIF manifest: ${errors.join('; ')}');
  return ScenicGifCatalog(
    assets: <String, String>{for (final record in records) record.sceneKey: record.assetPath},
  );
}
