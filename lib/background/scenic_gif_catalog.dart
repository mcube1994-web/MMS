import 'scenic_scene_selector.dart';

/// Explicit allow-list of bundled, licensed animated GIF assets.
/// Keep the maps empty until real GIF files and license records are committed.
class ScenicGifCatalog {
  const ScenicGifCatalog({
    this.assets = const <String, String>{},
    this.variants = const <String, List<String>>{},
  });

  /// Backwards-compatible single asset per scene key.
  final Map<String, String> assets;

  /// Optional daily-rotation choices for a scene key.
  final Map<String, List<String>> variants;

  List<String> assetsFor(ScenicScene scene) {
    final choices = variants[scene.assetKey];
    if (choices != null && choices.isNotEmpty) {
      return List<String>.unmodifiable(choices);
    }
    final single = assets[scene.assetKey];
    return single == null ? const <String>[] : <String>[single];
  }

  String? assetFor(ScenicScene scene, {int variantIndex = 0}) {
    final choices = assetsFor(scene);
    if (choices.isEmpty) return null;
    return choices[variantIndex.clamp(0, choices.length - 1)];
  }

  bool get isEmpty => assets.isEmpty && variants.values.every((v) => v.isEmpty);

  static const Map<String, String> noBundledAssets = <String, String>{};
}
