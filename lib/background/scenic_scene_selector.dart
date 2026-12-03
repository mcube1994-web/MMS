enum ScenicDayPeriod { morning, noon, afternoon, evening, night, midnight }

enum ScenicWeather { clear, cloudy, rain, heavyRain, thunderstorm, snow, heatwave, cold, fog, unknown }

class ScenicWeatherSnapshot {
  const ScenicWeatherSnapshot({
    required this.condition,
    this.temperatureC,
    this.feelsLikeC,
    this.precipitationMm = 0,
    this.isThunderstorm = false,
    this.isFog = false,
  });

  final String condition;
  final double? temperatureC;
  final double? feelsLikeC;
  final double precipitationMm;
  final bool isThunderstorm;
  final bool isFog;
}

class ScenicScene {
  const ScenicScene({required this.period, required this.weather});

  final ScenicDayPeriod period;
  final ScenicWeather weather;

  String get assetKey => '${weather.name}_${period.name}';
}

class ScenicSceneSelector {
  const ScenicSceneSelector({
    this.heatwaveThresholdC = 35,
    this.coldThresholdC = 5,
  });

  final double heatwaveThresholdC;
  final double coldThresholdC;

  ScenicScene select(DateTime localTime, ScenicWeatherSnapshot? snapshot) {
    return ScenicScene(
      period: dayPeriod(localTime),
      weather: weatherKind(snapshot),
    );
  }

  ScenicDayPeriod dayPeriod(DateTime localTime) {
    final hour = localTime.hour;
    if (hour >= 0 && hour < 5) return ScenicDayPeriod.midnight;
    if (hour >= 5 && hour < 10) return ScenicDayPeriod.morning;
    if (hour >= 10 && hour < 13) return ScenicDayPeriod.noon;
    if (hour >= 13 && hour < 17) return ScenicDayPeriod.afternoon;
    if (hour >= 17 && hour < 20) return ScenicDayPeriod.evening;
    if (hour >= 20) return ScenicDayPeriod.night;
    return ScenicDayPeriod.midnight;
  }

  ScenicWeather weatherKind(ScenicWeatherSnapshot? snapshot) {
    if (snapshot == null) return ScenicWeather.unknown;

    final condition = snapshot.condition.trim().toLowerCase();
    final temperature = snapshot.feelsLikeC ?? snapshot.temperatureC;

    if (snapshot.isThunderstorm ||
        condition.contains('thunder') ||
        condition.contains('lightning')) {
      return ScenicWeather.thunderstorm;
    }
    if (snapshot.isFog ||
        condition.contains('fog') ||
        condition.contains('mist') ||
        condition.contains('haze')) {
      return ScenicWeather.fog;
    }
    if (condition.contains('heavy rain') ||
        condition.contains('torrential') ||
        snapshot.precipitationMm >= 7.5) {
      return ScenicWeather.heavyRain;
    }
    if (condition.contains('rain') ||
        condition.contains('drizzle') ||
        condition.contains('shower')) {
      return ScenicWeather.rain;
    }
    if (condition.contains('snow') || condition.contains('sleet')) {
      return ScenicWeather.snow;
    }
    if (temperature != null && temperature >= heatwaveThresholdC) {
      return ScenicWeather.heatwave;
    }
    if (temperature != null && temperature <= coldThresholdC) {
      return ScenicWeather.cold;
    }
    if (condition.contains('cloud') || condition.contains('overcast')) {
      return ScenicWeather.cloudy;
    }
    if (condition.contains('clear') || condition.contains('sunny')) {
      return ScenicWeather.clear;
    }
    return ScenicWeather.unknown;
  }
}

/// Stable, restart-safe daily scene rotation. The caller persists the returned
/// index and date alongside the selected GIF asset key.
class ScenicDailyRotation {
  const ScenicDailyRotation();

  int indexFor({
    required DateTime localDate,
    required int sceneCount,
    int? previousIndex,
    DateTime? previousSelectionDate,
  }) {
    if (sceneCount <= 0) {
      throw ArgumentError.value(sceneCount, 'sceneCount', 'Must be positive');
    }

    final today = DateTime(localDate.year, localDate.month, localDate.day);
    final previousDay = previousSelectionDate == null
        ? null
        : DateTime(
            previousSelectionDate.year,
            previousSelectionDate.month,
            previousSelectionDate.day,
          );

    // Re-opening the app on the same day must not reshuffle the background.
    if (previousDay == today &&
        previousIndex != null &&
        previousIndex >= 0 &&
        previousIndex < sceneCount) {
      return previousIndex;
    }

    final dayNumber = DateTime.utc(today.year, today.month, today.day)
        .difference(DateTime.utc(2020, 1, 1))
        .inDays;
    var candidate = dayNumber % sceneCount;
    if (sceneCount > 1 &&
        previousIndex != null &&
        previousIndex >= 0 &&
        previousIndex < sceneCount &&
        candidate == previousIndex) {
      candidate = (candidate + 1) % sceneCount;
    }
    return candidate;
  }
}
