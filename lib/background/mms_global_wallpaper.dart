import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scenic_city_location.dart';
import 'scenic_gif_manifest.dart';
import 'scenic_scene_selector.dart';
import 'scenic_weather_provider.dart';
import '../widgets/video_live_background.dart';

/// Bump after a user changes their saved weather location.
final ValueNotifier<int> mmsWallpaperRefresh = ValueNotifier<int>(0);

/// One app-wide, lifecycle-aware wallpaper instance behind the route stack.
class MmsGlobalWallpaper extends StatelessWidget {
  const MmsGlobalWallpaper({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: mmsWallpaperRefresh,
    builder: (context, revision, _) => VideoLiveBackground(
      gifCatalog: scenicGifCatalogFromManifest(scenicGifManifest),
      weatherLoader: () => _loadSelectedScenicWeather(),
    ),
  );
}

Future<ScenicWeatherSnapshot?> _loadSelectedScenicWeather() async {
  final locationStore = ScenicCityLocationStore();
  ScenicCityLocation? location;
  try {
    // A manually selected city always takes priority over device coordinates.
    location = await locationStore.read();
  } finally {
    locationStore.dispose();
  }

  // Never trigger a permission prompt from the wallpaper. Use device location
  // only when the user has already granted it in MMS Permission Setup.
  if (location == null) {
    try {
      final permission = await Geolocator.checkPermission();
      final allowed = permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
      if (allowed && await Geolocator.isLocationServiceEnabled()) {
        Position? position = await Geolocator.getLastKnownPosition();
        position ??= await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 8),
          ),
        );
        location = ScenicCityLocation(
          name: 'Current location',
          latitude: position.latitude,
          longitude: position.longitude,
        );
      }
    } catch (_) {
      // Permission, GPS and network failures use the cached/neutral scene.
    }
  }
  if (location == null) return null;

  final preferences = await SharedPreferences.getInstance();
  final provider = ScenicWeatherProvider(preferences: preferences);
  try {
    final entry = await provider.refresh(
      latitude: location.latitude,
      longitude: location.longitude,
    );
    return entry?.snapshot;
  } finally {
    provider.dispose();
  }
}
