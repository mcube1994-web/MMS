import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../background/scenic_scene_selector.dart';
import '../background/scenic_gif_catalog.dart';
import '../background/scenic_scene_store.dart';

/// Offline-safe time-of-day ambience. Weather-selected licensed GIF assets
/// can be layered into this widget when the asset catalogue is ready.
class VideoLiveBackground extends StatefulWidget {
  const VideoLiveBackground({
    super.key,
    this.gifCatalog = const ScenicGifCatalog(),
    this.weatherLoader,
  });

  final ScenicGifCatalog gifCatalog;

  /// Optional caller-supplied weather source. The widget never requests
  /// location permission or obtains coordinates itself.
  final Future<ScenicWeatherSnapshot?> Function()? weatherLoader;

  @override
  State<VideoLiveBackground> createState() => _VideoLiveBackgroundState();
}

class _VideoLiveBackgroundState extends State<VideoLiveBackground>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _selector = const ScenicSceneSelector();
  Timer? _clock;
  Timer? _weatherClock;
  late final AnimationController _ambientClock;
  ScenicDayPeriod _period = ScenicDayPeriod.morning;
  ScenicWeather _weather = ScenicWeather.unknown;
  bool _weatherLoading = false;
  bool _weatherRefreshQueued = false;
  bool _dailyLoading = false;
  bool _dailyRefreshQueued = false;
  bool _foreground = true;
  int _dailyVariantIndex = 0;
  int _gifPrecacheGeneration = 0;
  String? _precachedGifPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ambientClock = AnimationController(vsync: this, duration: const Duration(seconds: 34))..repeat();
    _refreshPeriod();
    _refreshDailyVariant();
    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheCurrentGif());
    _clock = Timer.periodic(const Duration(minutes: 5), (_) => _refreshPeriod());
    _refreshWeather();
    if (widget.weatherLoader != null) {
      _weatherClock = Timer.periodic(
        const Duration(hours: 2),
        (_) => _refreshWeather(),
      );
    }
  }

  @override
  void didUpdateWidget(covariant VideoLiveBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gifCatalog != widget.gifCatalog) {
      _precachedGifPath = null;
      _refreshDailyVariant();
      _precacheCurrentGif();
    }
    if (oldWidget.weatherLoader != widget.weatherLoader) {
      _weatherClock?.cancel();
      _weatherClock = null;
      if (_weatherLoading) {
        _weatherRefreshQueued = true;
      } else {
        _refreshWeather();
      }
      if (widget.weatherLoader != null && _foreground) {
        _weatherClock = Timer.periodic(
          const Duration(hours: 2),
          (_) => _refreshWeather(),
        );
      }
    }
  }

  Future<void> _refreshWeather() async {
    final loader = widget.weatherLoader;
    if (loader == null || !_foreground) return;
    if (_weatherLoading) {
      _weatherRefreshQueued = true;
      return;
    }
    _weatherLoading = true;
    try {
      final snapshot = await loader();
      // Ignore a response from a loader that was replaced while it was in flight.
      if (!mounted || !identical(loader, widget.weatherLoader) || snapshot == null) {
        return;
      }
      if (!_foreground) {
        // A response completing after backgrounding is stale by the time the
        // app is visible again; schedule one fresh read on resume instead.
        _weatherRefreshQueued = true;
        return;
      }
      final nextWeather = _selector.weatherKind(snapshot);
      if (nextWeather != _weather) {
        setState(() => _weather = nextWeather);
        await _refreshDailyVariant();
        _precacheCurrentGif();
      }
    } catch (_) {
      // Keep the last known weather and the painter fallback on failure.
    } finally {
      _weatherLoading = false;
      final refreshAgain = _weatherRefreshQueued;
      // Always consume the queued flag, even when backgrounded, disposed, or
      // when the replacement loader has been removed.
      _weatherRefreshQueued = false;
      if (mounted && _foreground && refreshAgain &&
          widget.weatherLoader != null) {
        unawaited(_refreshWeather());
      }
    }
  }

  void _refreshPeriod() {
    final now = DateTime.now();
    final nextPeriod = _selector.dayPeriod(now);
    if (mounted && nextPeriod != _period) {
      setState(() => _period = nextPeriod);
      _refreshDailyVariant();
      _precacheCurrentGif();
    }
  }


  Future<void> _refreshDailyVariant() async {
    if (!_foreground) return;
    // Coalesce overlapping weather/daypart changes instead of dropping the
    // latest scene while a SharedPreferences read is still in flight.
    if (_dailyLoading) {
      _dailyRefreshQueued = true;
      return;
    }
    final scene = ScenicScene(period: _period, weather: _weather);
    final catalog = widget.gifCatalog;
    final choices = catalog.assetsFor(scene);
    if (choices.isEmpty) {
      if (mounted && _dailyVariantIndex != 0) {
        setState(() => _dailyVariantIndex = 0);
      }
      return;
    }
    _dailyLoading = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      final selection = await ScenicSceneStore(preferences).selectForToday(
        localDate: DateTime.now(),
        sceneCount: choices.length,
      );
      final currentScene = ScenicScene(period: _period, weather: _weather);
      // Do not publish a selection calculated for a scene that became stale
      // while preferences were loading. The queued refresh will handle it.
      if (mounted && currentScene == scene &&
          catalog == widget.gifCatalog &&
          selection.index != _dailyVariantIndex) {
        setState(() => _dailyVariantIndex = selection.index);
        _precacheCurrentGif();
      }
    } catch (_) {
      // Keep the first registered variant if persistence is unavailable.
    } finally {
      _dailyLoading = false;
      final refreshAgain = _dailyRefreshQueued;
      // Resume always performs its own refresh, so never retain a stale queue
      // while backgrounded or after disposal.
      _dailyRefreshQueued = false;
      if (mounted && _foreground && refreshAgain) {
        unawaited(_refreshDailyVariant());
      }
    }
  }


  /// Decode the selected GIF before it becomes visible. Generation tokens
  /// prevent a slow decode for an old scene from winning after a scene change.
  void _precacheCurrentGif() {
    if (!mounted || !_foreground) return;
    final path = widget.gifCatalog.assetFor(
      ScenicScene(period: _period, weather: _weather),
      variantIndex: _dailyVariantIndex,
    );
    if (path == null || path == _precachedGifPath) return;
    final generation = ++_gifPrecacheGeneration;
    unawaited(() async {
      try {
        await precacheImage(AssetImage(path), context);
        if (!mounted || !_foreground ||
            generation != _gifPrecacheGeneration) return;
        _precachedGifPath = path;
        setState(() {});
      } catch (_) {
        // Image.asset's errorBuilder remains the final fallback.
      }
    }());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (_foreground == active) return;
    _foreground = active;
    if (active) {
      _ambientClock.repeat();
      _refreshPeriod();
      _refreshWeather();
      _refreshDailyVariant();
      _precacheCurrentGif();
      _clock ??= Timer.periodic(const Duration(minutes: 5), (_) => _refreshPeriod());
      if (widget.weatherLoader != null) {
        _weatherClock ??= Timer.periodic(
          const Duration(hours: 2),
          (_) => _refreshWeather(),
        );
      }
    } else {
      _ambientClock.stop();
      _gifPrecacheGeneration++;
      _clock?.cancel();
      _clock = null;
      _weatherClock?.cancel();
      _weatherClock = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gifPrecacheGeneration++;
    _ambientClock.dispose();
    _clock?.cancel();
    _weatherClock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gifPath = widget.gifCatalog.assetFor(
      ScenicScene(period: _period, weather: _weather),
      variantIndex: _dailyVariantIndex,
    );
    return RepaintBoundary(
      child: Stack(fit: StackFit.expand, children: [
        AnimatedBuilder(
          animation: _ambientClock,
          builder: (_, __) => CustomPaint(
            painter: _DaypartPainter(_period, _weather, _ambientClock.value),
          ),
        ),
        if (gifPath != null && gifPath == _precachedGifPath)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 900),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: Image.asset(
              gifPath,
              key: ValueKey(gifPath),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        // Cinematic contrast layer keeps foreground text readable while
        // preserving the scenic image and its animated highlights.
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0x24040A20),
                  const Color(0x08040A20),
                  const Color(0x46040A20),
                ],
                stops: const [0, .48, 1],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _DaypartPainter extends CustomPainter {
  const _DaypartPainter(this.period, this.weather, this.phase);
  final ScenicDayPeriod period;
  final ScenicWeather weather;
  final double phase;

  int get _index => ScenicDayPeriod.values.indexOf(period);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const palettes = <List<Color>>[
      [Color(0xFFFFC28C), Color(0xFF9DC9E8), Color(0xFF245C83)],
      [Color(0xFF65B9E9), Color(0xFFB7E1ED), Color(0xFF17658A)],
      [Color(0xFF263F69), Color(0xFF477D9A), Color(0xFF092B49)],
      [Color(0xFFFF9B78), Color(0xFF8067A4), Color(0xFF193B66)],
      [Color(0xFF07132F), Color(0xFF172B55), Color(0xFF061B35)],
      [Color(0xFF030817), Color(0xFF101B3A), Color(0xFF020611)],
    ];
    final colors = palettes[_index.clamp(0, 5)];
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF263F69), Color(0xFF092B49)],
    ).createShader(rect));
    canvas.drawRect(rect, Paint()..shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors,
    ).createShader(rect));

    final sunColor = period == ScenicDayPeriod.night
        ? const Color(0xFFE7EDFF) : const Color(0xFFFFE4B1);
    final sunCenter = Offset(size.width * .72, size.height * .25);
    canvas.drawCircle(sunCenter, size.width * .105,
      Paint()..color = sunColor.withOpacity(.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28));
    canvas.drawCircle(sunCenter, size.width * .047,
      Paint()..color = sunColor.withOpacity(.88));

    if (period == ScenicDayPeriod.night) {
      final stars = Paint()..color = Colors.white.withOpacity(.75);
      for (var i = 0; i < 58; i++) {
        final x = ((i * 79 + 23) % 997) / 997 * size.width;
        final y = ((i * 131 + 17) % 503) / 503 * size.height * .58;
        canvas.drawCircle(Offset(x, y), (i % 3 + 1) * .55, stars);
      }
    }

    final seaTop = size.height * .59;
    final seaRect = Rect.fromLTWH(0, seaTop, size.width, size.height - seaTop);
    canvas.drawRect(seaRect, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF1D6685), Color(0xFF061D39)],
    ).createShader(seaRect));
    final wavePaint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2
      ..color = Colors.white.withOpacity(period == ScenicDayPeriod.night ? .12 : .24);
    for (var row = 0; row < 18; row++) {
      final y = seaTop + row * size.height * .023 + math.sin(phase * math.pi * 2 + row * .38) * (1.5 + row * .08);
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 12) {
        path.lineTo(x, y + math.sin(x / 38 + row * .7 + phase * math.pi * 2) * (2 + row * .12));
      }
      canvas.drawPath(path, wavePaint);
    }
    // Weather layers are procedural and deterministic, so the backdrop
    // remains smooth and offline-safe even when no licensed GIF is bundled.
    if (weather == ScenicWeather.rain ||
        weather == ScenicWeather.heavyRain ||
        weather == ScenicWeather.thunderstorm) {
      final rain = Paint()
        ..strokeWidth = weather == ScenicWeather.heavyRain ||
                weather == ScenicWeather.thunderstorm ? 1.5 : .9
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x99D8ECFF);
      final count = weather == ScenicWeather.rain ? 72 : 128;
      for (var i = 0; i < count; i++) {
        final x = ((i * 83 + 17) % 997) / 997 * size.width;
        final drift = (phase * size.height * 1.8 + i * 31) % size.height;
        final y = (i * 137.0 + drift) % size.height;
        canvas.drawLine(Offset(x, y), Offset(x - 5, y + 15), rain);
      }
      if (weather == ScenicWeather.thunderstorm) {
        final flash = math.pow(math.max(0.0, math.sin(phase * math.pi * 2 * 3)), 18).toDouble() * .16;
        canvas.drawRect(rect, Paint()..color = Colors.lightBlueAccent.withOpacity(flash));
      }
    } else if (weather == ScenicWeather.snow ||
        weather == ScenicWeather.cold) {
      final snow = Paint()..color = Colors.white.withOpacity(.72);
      for (var i = 0; i < 64; i++) {
        final x = ((i * 79 + 13) % 997) / 997 * size.width;
        final y = (i * 61.0 + phase * size.height * (weather == ScenicWeather.snow ? .22 : .10)) % size.height;
        final radius = 1.0 + (i % 4) * .55;
        canvas.drawCircle(Offset(x, y), radius, snow);
      }
    } else if (weather == ScenicWeather.fog ||
        weather == ScenicWeather.cloudy) {
      for (var layer = 0; layer < 4; layer++) {
        final y = size.height * (.22 + layer * .14) +
            math.sin(phase * math.pi * 2 + layer) * 12;
        final fog = Rect.fromLTWH(
          -size.width * .2 + phase * size.width * .25,
          y,
          size.width * 1.4,
          size.height * .12,
        );
        canvas.drawOval(fog, Paint()
          ..color = Colors.white.withOpacity(weather == ScenicWeather.fog ? .075 : .035)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22));
      }
    } else if (weather == ScenicWeather.heatwave) {
      final shimmer = Paint()
        ..color = const Color(0x22FFD59A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      for (var i = 0; i < 5; i++) {
        final y = size.height * (.42 + i * .09) +
            math.sin(phase * math.pi * 2 + i) * 5;
        canvas.drawOval(Rect.fromLTWH(0, y, size.width, 16), shimmer);
      }
    }

    final glass = Paint()..strokeWidth = 1.4..strokeCap = StrokeCap.round
      ..color = Colors.white.withOpacity(.16);
    for (var i = 0; i < 19; i++) {
      final x = ((i * 83 + 11) % 997) / 997 * size.width;
      final y = ((i * 59 + 7) % 431) / 431 * size.height * .82;
      canvas.drawLine(Offset(x, y), Offset(x - 2, y + size.height * .045), glass);
    }
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      begin: Alignment.centerLeft, end: Alignment.centerRight,
      colors: [Color(0x18FFFFFF), Color(0x00FFFFFF), Color(0x14FFFFFF)],
      stops: [0, .5, 1],
    ).createShader(rect));
  }

  @override
  bool shouldRepaint(covariant _DaypartPainter old) =>
      old.period != period || old.weather != weather || old.phase != phase;
}
