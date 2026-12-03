import 'scenic_scene_selector.dart';

/// Real animated GIF sources selected by weather and local daypart.
/// Remote GIFs are streamed; painter ambience remains the offline fallback.
class ScenicGifCatalog {
  const ScenicGifCatalog({
    this.assets = const <String, String>{},
    this.variants = const <String, List<String>>{},
  });

  final Map<String, String> assets;
  final Map<String, List<String>> variants;

  List<String> assetsFor(ScenicScene scene) {
    final exact = variants[scene.assetKey];
    if (exact != null && exact.isNotEmpty) return List<String>.unmodifiable(exact);
    final single = assets[scene.assetKey];
    if (single != null) return <String>[single];

    // A specific weather GIF takes priority over a generic daypart match.
    final weatherMatches = <String>[
      for (final entry in assets.entries)
        if (entry.key.startsWith('${scene.weather.name}_')) entry.value,
    ];
    if (weatherMatches.isNotEmpty) return weatherMatches;
    final daypartMatches = <String>[
      for (final entry in assets.entries)
        if (entry.key.endsWith('_${scene.period.name}')) entry.value,
    ];
    if (daypartMatches.isNotEmpty) return daypartMatches;
    return assets.isEmpty ? const <String>[] : <String>[assets.values.first];
  }

  String? assetFor(ScenicScene scene, {int variantIndex = 0}) {
    final choices = assetsFor(scene);
    if (choices.isEmpty) return null;
    return choices[variantIndex.clamp(0, choices.length - 1)];
  }

  bool get isEmpty => assets.isEmpty && variants.values.every((v) => v.isEmpty);
  static const Map<String, String> noBundledAssets = <String, String>{};
}
