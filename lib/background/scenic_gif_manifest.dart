import 'scenic_gif_catalog.dart';
import 'scenic_scene_selector.dart';

/// Auditable inventory for bundled scenic GIF files.
///
/// Add an entry only after the exact GIF is committed and its licence/source
/// has been checked. This manifest intentionally starts empty: it never
/// invents asset paths or assumes that an image found online is reusable.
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
  final String assetPath;
  final String sourceUrl;
  final String licenseName;
  final String licenseUrl;
  final String attribution;
}

/// Production inventory. Keep empty until licensed GIFs are actually added.
const List<ScenicGifAssetRecord> scenicGifManifest =
    <ScenicGifAssetRecord>[];

/// Returns human-readable validation errors; an empty list means every
/// declared record meets the local manifest rules (not a legal opinion).
List<String> validateScenicGifManifest(
  List<ScenicGifAssetRecord> records,
) {
  final errors = <String>[];
  final paths = <String>{};
  final validSceneKeys = <String>{
    for (final weather in ScenicWeather.values)
      for (final period in ScenicDayPeriod.values)
        '${weather.name}_${period.name}',
  };
  for (var i = 0; i < records.length; i++) {
    final record = records[i];
    final prefix = 'record[$i]';
    if (!validSceneKeys.contains(record.sceneKey)) {
      errors.add('$prefix: sceneKey must match a supported weather_period key');
    }
    final pathSegments = record.assetPath.split('/');
    final safeRelativePath = !record.assetPath.contains(String.fromCharCode(92)) &&
        pathSegments.every((segment) =>
            segment.isNotEmpty && segment != '.' && segment != '..');
    if (!record.assetPath.startsWith('assets/scenic/') ||
        !record.assetPath.toLowerCase().endsWith('.gif') ||
        !safeRelativePath) {
      errors.add('$prefix: assetPath must be a GIF; use a safe GIF path under assets/scenic/');
    }
    if (!paths.add(record.assetPath)) {
      errors.add('$prefix: duplicate assetPath');
    }
    if (!_isHttps(record.sourceUrl)) {
      errors.add('$prefix: sourceUrl must be HTTPS');
    }
    if (record.licenseName.trim().isEmpty) {
      errors.add('$prefix: licenseName is required');
    }
    if (!_isHttps(record.licenseUrl)) {
      errors.add('$prefix: licenseUrl must be HTTPS');
    }
    if (record.attribution.trim().isEmpty) {
      errors.add('$prefix: attribution is required');
    }
  }
  return List<String>.unmodifiable(errors);
}

bool _isHttps(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Builds the only production catalogue from validated manifest records.
/// Throws rather than silently exposing an unlicensed or malformed asset.
ScenicGifCatalog scenicGifCatalogFromManifest(
  List<ScenicGifAssetRecord> records,
) {
  final errors = validateScenicGifManifest(records);
  if (errors.isNotEmpty) {
    throw ArgumentError('Invalid scenic GIF manifest: ${errors.join('; ')}');
  }

  final grouped = <String, List<String>>{};
  for (final record in records) {
    grouped.putIfAbsent(record.sceneKey, () => <String>[]).add(record.assetPath);
  }

  return ScenicGifCatalog(
    variants: <String, List<String>>{
      for (final entry in grouped.entries)
        entry.key: List<String>.unmodifiable(entry.value),
    },
  );
}
