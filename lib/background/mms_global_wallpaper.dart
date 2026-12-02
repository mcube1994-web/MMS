import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scenic_city_location.dart';
import 'scenic_gif_manifest.dart';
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
      key: ValueKey<int>(revision),
      gifCatalog: scenicGifCatalogFromManifest(scenicGifManifest),
      weatherLoader: _loadSelectedScenicWeather,
    ),
  );
}

Future<ScenicWeatherSnapshot?> _loadSelectedScenicWeather() async {
  final locationStore = ScenicCityLocationStore();
  final ScenicCityLocation? location;
  try {
    location = await locationStore.read();
  } finally {
    locationStore.dispose();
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
